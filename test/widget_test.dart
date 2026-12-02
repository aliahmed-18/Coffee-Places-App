import 'package:coffee_places_app/models/booking.dart';
import 'package:coffee_places_app/models/cafe.dart';
import 'package:coffee_places_app/models/coffee_pass.dart';
import 'package:coffee_places_app/models/finance.dart';
import 'package:coffee_places_app/models/review.dart';
import 'package:coffee_places_app/services/auth_service.dart';
import 'package:coffee_places_app/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthService', () {
    test('hash is salted and verifiable', () {
      final salt = AuthService.newSalt();
      final h = AuthService.hash('Coffee123', salt);
      expect(h, isNot('Coffee123'));
      expect(AuthService.verify('Coffee123', salt, h), isTrue);
      expect(AuthService.verify('wrong', salt, h), isFalse);
      expect(AuthService.hash('Coffee123', AuthService.newSalt()), isNot(h));
    });

    test('validators', () {
      expect(AuthService.validateEmail('sara@brew.bh'), isNull);
      expect(AuthService.validateEmail('not-an-email'), isNotNull);
      expect(AuthService.validatePassword('abc'), isNotNull);
      expect(AuthService.validatePassword('abcdef'), isNotNull); // no digit
      expect(AuthService.validatePassword('abc123'), isNull);
      expect(AuthService.validatePhone('+973 3344 5566'), isNull);
      expect(AuthService.validatePhone('12'), isNotNull);
    });
  });

  group('Cafe', () {
    final study = Cafe(
      id: 'a', ownerId: 'o', name: 'Study', area: 'Seef',
      wifiMbps: 180, outlets: 'Plenty', noise: 'Quiet', seatingComfort: 5,
      priceSpanishLatte: 1.8, priceEspresso: 1.2, priceV60: 2.4,
    );
    final beach = Cafe(
      id: 'b', ownerId: 'o', name: 'Beach', area: 'Zallaq',
      wifiMbps: 10, outlets: 'None', noise: 'Lively', seatingComfort: 3,
    );

    test('derived comparison metrics', () {
      expect(study.avgPrice, closeTo(1.8, 0.0001));
      expect(study.wifiTier, 'Ultra');
      expect(beach.wifiTier, 'Basic');
      expect(study.studyScore, greaterThan(beach.studyScore));
      expect(study.isStudyFriendly, isTrue);
      expect(beach.isStudyFriendly, isFalse);
    });

    test('toMap / fromMap round-trip', () {
      study.blockedSlots.add(BlockedSlot(
          id: 'x', date: DateTime(2026, 12, 5), startHour: 18, endHour: 21, reason: 'Event'));
      final copy = Cafe.fromMap(study.toMap());
      expect(copy.name, study.name);
      expect(copy.workingHours.length, 7);
      expect(copy.blockedSlots.single.reason, 'Event');
      expect(copy.blockedSlots.single.overlaps(DateTime(2026, 12, 5), 20, 22), isTrue);
      expect(copy.blockedSlots.single.overlaps(DateTime(2026, 12, 5), 21, 22), isFalse);
    });
  });

  test('RatingSummary averages attributes', () {
    Review r(int a, int b, int c, int d) => Review(
        id: 'r', cafeId: 'c', customerId: 'u', customerName: 'U',
        coffeeQuality: a, wifiReliability: b, studyVibe: c, valueForMoney: d);
    final s = RatingSummary.from([r(5, 4, 3, 2), r(3, 4, 5, 4)]);
    expect(s.count, 2);
    expect(s.coffeeQuality, 4);
    expect(s.overall, closeTo(3.75, 0.001));
  });

  test('Pending expense becomes Overdue after its due date', () {
    final t = CafeTransaction(
      id: 't', cafeId: 'c', isIncome: false, category: 'Milk', title: 'Milk',
      amount: 10, date: DateTime.now().subtract(const Duration(days: 20)),
      dueDate: DateTime.now().subtract(const Duration(days: 2)), status: TxnStatus.pending,
    );
    expect(t.effectiveStatus, TxnStatus.overdue);
    t.status = TxnStatus.paid;
    expect(t.effectiveStatus, TxnStatus.paid);
  });

  test('Coffee pass cup counter', () {
    final s = PassSubscription(
      id: 's', planId: 'p', cafeId: 'c', customerId: 'u', customerName: 'U',
      planName: 'Starter', cupsPerMonth: 10, price: 15,
      startDate: dateOnly(DateTime.now()), periodStart: dateOnly(DateTime.now()), cupsUsed: 4,
    );
    expect(s.cupsLeft, 6);
    expect(s.progress, 0.4);
    expect(s.daysLeft, inInclusiveRange(29, 30));
  });

  test('Booking overlap & status flow', () {
    final b = Booking(
      id: 'b', cafeId: 'c', cafeName: 'C', customerId: 'u', customerName: 'U',
      date: DateTime(2026, 12, 3), startHour: 15, duration: 2,
    );
    expect(b.endHour, 17);
    expect(b.overlaps(DateTime(2026, 12, 3), 16, 17), isTrue);
    expect(b.overlaps(DateTime(2026, 12, 3), 17, 18), isFalse);
    expect(BookingStatus.flow, [BookingStatus.scheduled, BookingStatus.inProgress, BookingStatus.completed]);
  });

  test('Formatters', () {
    expect(Fmt.bhd(1.8), 'BHD 1.800');
    expect(Fmt.hour(15.5), '3:30 PM');
    expect(Fmt.hour(25), '1:00 AM');
  });
}
