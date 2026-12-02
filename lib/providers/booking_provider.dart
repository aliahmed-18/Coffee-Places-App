import 'dart:typed_data';

import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/cafe.dart';
import '../models/finance.dart';
import '../models/map_utils.dart';
import '../services/db.dart';
import '../utils/formatters.dart';
import 'box_notifier.dart';

/// One bookable time slot and whether it can be booked.
class SlotInfo {
  final double hour;
  final bool available;
  final String? reason; // "Fully booked", "Blocked: private event", "Past"
  final int tablesLeft;
  const SlotInfo(this.hour, this.available, {this.reason, this.tablesLeft = 0});
}

/// Table bookings, availability, rescheduling and the status workflow.
class BookingProvider extends BoxNotifier {
  BookingProvider() : super([Db.bookings, Db.cafes]);

  static const depositPerGuest = 0.500; // BHD, logged as booking income

  List<Booking> _bookings = [];
  List<Booking> get all => _bookings;

  @override
  void load() {
    _bookings = readAll(Db.bookings, Booking.fromMap)
      ..sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
  }

  Booking? byId(String id) => _bookings.where((b) => b.id == id).firstOrNull;

  List<Booking> forCafe(String cafeId) => _bookings.where((b) => b.cafeId == cafeId).toList();
  List<Booking> forCustomer(String userId) =>
      _bookings.where((b) => b.customerId == userId).toList();

  List<Booking> onDay(String cafeId, DateTime day, {bool includeCancelled = true}) =>
      _bookings
          .where((b) =>
              b.cafeId == cafeId &&
              sameDay(b.date, day) &&
              (includeCancelled || b.status != BookingStatus.cancelled))
          .toList();

  List<Booking> upcomingFor(String userId) {
    final now = DateTime.now();
    return forCustomer(userId)
        .where((b) => b.isActive && b.startDateTime.add(Duration(minutes: (b.duration * 60).round())).isAfter(now))
        .toList();
  }

  // ------------------------------------------------------- availability
  /// Generates hourly slots inside the cafe's working hours and marks each
  /// one available / unavailable (past, blocked by barista, or no tables).
  List<SlotInfo> slotsFor(Cafe cafe, DateTime day, double duration, {String? ignoreBookingId}) {
    final hours = cafe.hoursFor(day);
    if (hours.closed) return [];
    final now = DateTime.now();
    final nowHour = now.hour + now.minute / 60;
    final slots = <SlotInfo>[];
    for (var h = hours.open.ceilToDouble(); h + duration <= hours.close; h += 1) {
      if (sameDay(day, now) && h < nowHour) {
        slots.add(SlotInfo(h, false, reason: 'Past'));
        continue;
      }
      if (dateOnly(day).isBefore(dateOnly(now))) {
        slots.add(SlotInfo(h, false, reason: 'Past'));
        continue;
      }
      final block = cafe.blockedSlots.where((s) => s.overlaps(day, h, h + duration)).firstOrNull;
      if (block != null) {
        slots.add(SlotInfo(h, false, reason: 'Blocked · ${block.reason}'));
        continue;
      }
      final used = _bookings
          .where((b) =>
              b.cafeId == cafe.id &&
              b.id != ignoreBookingId &&
              b.status != BookingStatus.cancelled &&
              b.status != BookingStatus.completed &&
              b.overlaps(day, h, h + duration))
          .length;
      final left = cafe.tables - used;
      slots.add(left > 0
          ? SlotInfo(h, true, tablesLeft: left)
          : SlotInfo(h, false, reason: 'Fully booked'));
    }
    return slots;
  }

  bool isAvailable(Cafe cafe, DateTime day, double hour, double duration, {String? ignoreBookingId}) =>
      slotsFor(cafe, day, duration, ignoreBookingId: ignoreBookingId)
          .any((s) => s.hour == hour && s.available);

  // ------------------------------------------------------- create
  /// Creates a booking. With [repeatWeeks] > 0 it also creates recurring
  /// weekly bookings. Returns how many were created and skipped dates.
  Future<({int created, List<DateTime> skipped})> create({
    required Cafe cafe,
    required AppUser customer,
    required DateTime day,
    required double hour,
    required double duration,
    required int partySize,
    String note = '',
    String createdBy = 'customer',
    int repeatWeeks = 0,
  }) async {
    final groupId = repeatWeeks > 0 ? newId('grp') : null;
    var created = 0;
    final skipped = <DateTime>[];
    for (var w = 0; w <= repeatWeeks; w++) {
      final d = dateOnly(day).add(Duration(days: 7 * w));
      if (!isAvailable(cafe, d, hour, duration)) {
        skipped.add(d);
        continue;
      }
      final b = Booking(
        id: newId('bk'),
        cafeId: cafe.id,
        cafeName: cafe.name,
        customerId: customer.id,
        customerName: customer.name,
        date: d,
        startHour: hour,
        duration: duration,
        partySize: partySize,
        note: note,
        createdBy: createdBy,
        recurringGroupId: groupId,
      );
      await Db.box(Db.bookings).put(b.id, b.toMap());
      _bookings.add(b); // so the next week's availability check sees it
      created++;
    }
    return (created: created, skipped: skipped);
  }

  // ------------------------------------------------------- reschedule / cancel
  Future<String?> reschedule(Booking b, Cafe cafe, DateTime newDay, double newHour) async {
    if (!isAvailable(cafe, newDay, newHour, b.duration, ignoreBookingId: b.id)) {
      return 'That slot is no longer available';
    }
    b.date = dateOnly(newDay);
    b.startHour = newHour;
    b.rescheduleCount++;
    b.status = BookingStatus.scheduled;
    await Db.box(Db.bookings).put(b.id, b.toMap());
    return null;
  }

  Future<void> cancel(Booking b) async {
    b.status = BookingStatus.cancelled;
    await Db.box(Db.bookings).put(b.id, b.toMap());
  }

  Future<void> delete(Booking b) => Db.box(Db.bookings).delete(b.id);

  // ------------------------------------------------------- status workflow
  static String? nextStatus(String s) {
    final i = BookingStatus.flow.indexOf(s);
    if (i < 0 || i >= BookingStatus.flow.length - 1) return null;
    return BookingStatus.flow[i + 1];
  }

  /// Scheduled → In Progress → Completed. On completion the session
  /// counters of the cafe and the customer are incremented, the proof
  /// photo is stored and the table deposit is logged as income.
  Future<void> advanceStatus(Booking b, {Uint8List? proofPhoto}) async {
    final next = nextStatus(b.status);
    if (next == null) return;
    b.status = next;
    if (proofPhoto != null) b.proofPhoto = proofPhoto;
    if (next == BookingStatus.completed) {
      b.completedAt = DateTime.now();
      final cafeMap = Db.box(Db.cafes).get(b.cafeId);
      if (cafeMap != null) {
        final c = Cafe.fromMap(asMap(cafeMap))..completedSessions += 1;
        await Db.box(Db.cafes).put(c.id, c.toMap());
      }
      final userMap = Db.box(Db.users).get(b.customerId);
      if (userMap != null) {
        final u = AppUser.fromMap(asMap(userMap))..completedSessions += 1;
        await Db.box(Db.users).put(u.id, u.toMap());
      }
      final t = CafeTransaction(
        id: newId('tx'),
        cafeId: b.cafeId,
        isIncome: true,
        category: 'Table Bookings',
        title: 'Table deposit – ${b.customerName} (${b.partySize} guests)',
        amount: depositPerGuest * b.partySize,
        date: DateTime.now(),
      );
      await Db.box(Db.transactions).put(t.id, t.toMap());
    }
    await Db.box(Db.bookings).put(b.id, b.toMap());
  }

  Future<void> setProofPhoto(Booking b, Uint8List photo) async {
    b.proofPhoto = photo;
    await Db.box(Db.bookings).put(b.id, b.toMap());
  }
}
