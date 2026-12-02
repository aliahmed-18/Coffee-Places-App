import 'dart:typed_data';

import '../utils/formatters.dart';
import 'map_utils.dart';

/// Constant option lists shared by forms, filters and the comparison matrix.
class CafeOptions {
  static const areas = [
    'Seef', 'Adliya', 'Saar', 'Zallaq', 'Juffair', 'Manama',
    'Riffa', 'Muharraq', 'Amwaj', 'Budaiya', 'Hidd', 'Isa Town',
  ];
  static const outlets = ['None', 'Limited', 'Plenty'];
  static const noise = ['Quiet', 'Moderate', 'Lively'];
  static const tags = [
    'Best for Study', 'Specialty V60', 'Open Late', 'Family Friendly',
    'Desserts', 'Pet Friendly', 'Roastery', 'Quiet Zone',
  ];
  static const roasts = ['Light', 'Medium', 'Medium-Dark', 'Dark'];
  static const brewStyles = [
    'V60 Pour-over', 'Espresso', 'Chemex', 'AeroPress',
    'Cold Brew', 'French Press', 'Turkish', 'Arabic Coffee',
  ];
}

/// Daily working hours used by the booking availability engine.
class WorkingDay {
  double open;
  double close; // may be > 24 (e.g. 25 = 1:00 AM next day)
  bool closed;
  WorkingDay({required this.open, required this.close, this.closed = false});

  Map<String, dynamic> toMap() => {'open': open, 'close': close, 'closed': closed};
  factory WorkingDay.fromMap(Map<String, dynamic> m) => WorkingDay(
        open: asDouble(m['open'], 7),
        close: asDouble(m['close'], 23),
        closed: m['closed'] == true,
      );
  WorkingDay copy() => WorkingDay(open: open, close: close, closed: closed);
}

/// A slot the barista blocks (private event, maintenance ...).
class BlockedSlot {
  final String id;
  DateTime date;
  double startHour;
  double endHour;
  String reason;
  BlockedSlot({
    required this.id,
    required this.date,
    required this.startHour,
    required this.endHour,
    required this.reason,
  });

  bool overlaps(DateTime day, double start, double end) =>
      sameDay(day, date) && start < endHour && end > startHour;

  Map<String, dynamic> toMap() => {
        'id': id,
        'date': date.millisecondsSinceEpoch,
        'startHour': startHour,
        'endHour': endHour,
        'reason': reason,
      };
  factory BlockedSlot.fromMap(Map<String, dynamic> m) => BlockedSlot(
        id: m['id'],
        date: asDate(m['date']),
        startHour: asDouble(m['startHour']),
        endHour: asDouble(m['endHour']),
        reason: m['reason'] ?? '',
      );
}

class Cafe {
  final String id;
  String ownerId;
  String name;
  String area;
  String description;
  int capacity;
  int tables;
  List<WorkingDay> workingHours; // index 0 = Monday
  int wifiMbps;
  String outlets;
  String noise;
  int seatingComfort; // 1-5
  bool parking;
  bool outdoorSeating;
  double priceSpanishLatte;
  double priceEspresso;
  double priceV60;
  List<String> tags;
  List<Uint8List> photos; // interior / menu photos
  int coverIndex;
  bool featured;
  int completedSessions;
  List<BlockedSlot> blockedSlots;
  DateTime createdAt;

  Cafe({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.area,
    this.description = '',
    this.capacity = 30,
    this.tables = 8,
    List<WorkingDay>? workingHours,
    this.wifiMbps = 50,
    this.outlets = 'Limited',
    this.noise = 'Moderate',
    this.seatingComfort = 3,
    this.parking = false,
    this.outdoorSeating = false,
    this.priceSpanishLatte = 1.800,
    this.priceEspresso = 1.200,
    this.priceV60 = 2.200,
    List<String>? tags,
    List<Uint8List>? photos,
    this.coverIndex = 0,
    this.featured = false,
    this.completedSessions = 0,
    List<BlockedSlot>? blockedSlots,
    DateTime? createdAt,
  })  : workingHours = workingHours ?? defaultHours(),
        tags = tags ?? [],
        photos = photos ?? [],
        blockedSlots = blockedSlots ?? [],
        createdAt = createdAt ?? DateTime.now();

  static List<WorkingDay> defaultHours([double open = 7, double close = 23]) =>
      List.generate(7, (_) => WorkingDay(open: open, close: close));

  // ---------- Derived values used by comparison & filters ----------

  double get avgPrice => (priceSpanishLatte + priceEspresso + priceV60) / 3;

  String get wifiTier {
    if (wifiMbps <= 0) return 'No Wi-Fi';
    if (wifiMbps < 25) return 'Basic';
    if (wifiMbps < 75) return 'Fast';
    return 'Ultra';
  }

  /// Wi-Fi rating out of 5 derived from the measured speed.
  double get wifiRating {
    if (wifiMbps <= 0) return 0;
    if (wifiMbps >= 150) return 5;
    return (wifiMbps / 30).clamp(1, 5).toDouble();
  }

  WorkingDay hoursFor(DateTime d) => workingHours[d.weekday - 1];

  WorkingDay get todayHours => hoursFor(DateTime.now());

  bool get isOpenLate =>
      workingHours.any((d) => !d.closed && d.close >= 24) ||
      tags.contains('Open Late');

  bool get isOpenNow {
    final now = DateTime.now();
    final h = now.hour + now.minute / 60;
    final today = hoursFor(now);
    if (!today.closed && h >= today.open && h < today.close) return true;
    // after-midnight hours carried from yesterday
    final y = hoursFor(now.subtract(const Duration(days: 1)));
    return !y.closed && y.close > 24 && h < y.close - 24;
  }

  int get outletScore => CafeOptions.outlets.indexOf(outlets).clamp(0, 2);
  int get noiseScore => 2 - CafeOptions.noise.indexOf(noise).clamp(0, 2);

  /// Study-friendliness score 0..100 (Wi-Fi, outlets, quiet, comfort).
  int get studyScore {
    final w = (wifiRating / 5) * 35;
    final o = (outletScore / 2) * 25;
    final n = (noiseScore / 2) * 25;
    final c = (seatingComfort / 5) * 15;
    return (w + o + n + c).round();
  }

  bool get isStudyFriendly => studyScore >= 65;

  /// How complete the branch profile is (for the owner dashboard).
  double get profileCompleteness {
    var done = 0;
    const total = 8;
    if (name.isNotEmpty) done++;
    if (description.length >= 20) done++;
    if (photos.isNotEmpty) done++;
    if (photos.length >= 3) done++;
    if (tags.isNotEmpty) done++;
    if (wifiMbps > 0) done++;
    if (capacity > 0) done++;
    if (priceSpanishLatte > 0 && priceEspresso > 0 && priceV60 > 0) done++;
    return done / total;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'ownerId': ownerId,
        'name': name,
        'area': area,
        'description': description,
        'capacity': capacity,
        'tables': tables,
        'workingHours': workingHours.map((e) => e.toMap()).toList(),
        'wifiMbps': wifiMbps,
        'outlets': outlets,
        'noise': noise,
        'seatingComfort': seatingComfort,
        'parking': parking,
        'outdoorSeating': outdoorSeating,
        'priceSpanishLatte': priceSpanishLatte,
        'priceEspresso': priceEspresso,
        'priceV60': priceV60,
        'tags': tags,
        'photos': photos,
        'coverIndex': coverIndex,
        'featured': featured,
        'completedSessions': completedSessions,
        'blockedSlots': blockedSlots.map((e) => e.toMap()).toList(),
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Cafe.fromMap(Map<String, dynamic> m) {
    final hoursRaw = m['workingHours'] as List?;
    return Cafe(
      id: m['id'],
      ownerId: m['ownerId'] ?? '',
      name: m['name'] ?? '',
      area: m['area'] ?? 'Seef',
      description: m['description'] ?? '',
      capacity: asInt(m['capacity'], 30),
      tables: asInt(m['tables'], 8),
      workingHours: hoursRaw == null || hoursRaw.length != 7
          ? null
          : hoursRaw.map((e) => WorkingDay.fromMap(asMap(e))).toList(),
      wifiMbps: asInt(m['wifiMbps'], 50),
      outlets: m['outlets'] ?? 'Limited',
      noise: m['noise'] ?? 'Moderate',
      seatingComfort: asInt(m['seatingComfort'], 3),
      parking: m['parking'] == true,
      outdoorSeating: m['outdoorSeating'] == true,
      priceSpanishLatte: asDouble(m['priceSpanishLatte']),
      priceEspresso: asDouble(m['priceEspresso']),
      priceV60: asDouble(m['priceV60']),
      tags: asStringList(m['tags']),
      photos: asBytesList(m['photos']),
      coverIndex: asInt(m['coverIndex']),
      featured: m['featured'] == true,
      completedSessions: asInt(m['completedSessions']),
      blockedSlots: ((m['blockedSlots'] as List?) ?? [])
          .map((e) => BlockedSlot.fromMap(asMap(e)))
          .toList(),
      createdAt: asDate(m['createdAt']),
    );
  }
}
