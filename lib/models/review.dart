import 'dart:typed_data';

import 'map_utils.dart';

/// Attribute-based review with optional drink / cafe photos.
class Review {
  static const attributes = [
    'Coffee Quality', 'Wi-Fi Reliability', 'Study Vibe', 'Value for Money'
  ];

  final String id;
  String cafeId;
  String customerId;
  String customerName;
  int coffeeQuality;
  int wifiReliability;
  int studyVibe;
  int valueForMoney;
  String comment;
  List<Uint8List> photos;
  String? ownerReply;
  DateTime createdAt;

  Review({
    required this.id,
    required this.cafeId,
    required this.customerId,
    required this.customerName,
    required this.coffeeQuality,
    required this.wifiReliability,
    required this.studyVibe,
    required this.valueForMoney,
    this.comment = '',
    List<Uint8List>? photos,
    this.ownerReply,
    DateTime? createdAt,
  })  : photos = photos ?? [],
        createdAt = createdAt ?? DateTime.now();

  List<int> get scores => [coffeeQuality, wifiReliability, studyVibe, valueForMoney];
  double get overall => scores.reduce((a, b) => a + b) / scores.length;

  Map<String, dynamic> toMap() => {
        'id': id,
        'cafeId': cafeId,
        'customerId': customerId,
        'customerName': customerName,
        'coffeeQuality': coffeeQuality,
        'wifiReliability': wifiReliability,
        'studyVibe': studyVibe,
        'valueForMoney': valueForMoney,
        'comment': comment,
        'photos': photos,
        'ownerReply': ownerReply,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory Review.fromMap(Map<String, dynamic> m) => Review(
        id: m['id'],
        cafeId: m['cafeId'],
        customerId: m['customerId'] ?? '',
        customerName: m['customerName'] ?? '',
        coffeeQuality: asInt(m['coffeeQuality'], 4),
        wifiReliability: asInt(m['wifiReliability'], 4),
        studyVibe: asInt(m['studyVibe'], 4),
        valueForMoney: asInt(m['valueForMoney'], 4),
        comment: m['comment'] ?? '',
        photos: asBytesList(m['photos']),
        ownerReply: m['ownerReply'],
        createdAt: asDate(m['createdAt']),
      );
}

/// Aggregated ratings for a cafe (dynamic rating sync).
class RatingSummary {
  final int count;
  final double coffeeQuality;
  final double wifiReliability;
  final double studyVibe;
  final double valueForMoney;

  const RatingSummary({
    this.count = 0,
    this.coffeeQuality = 0,
    this.wifiReliability = 0,
    this.studyVibe = 0,
    this.valueForMoney = 0,
  });

  double get overall => count == 0
      ? 0
      : (coffeeQuality + wifiReliability + studyVibe + valueForMoney) / 4;

  List<double> get values => [coffeeQuality, wifiReliability, studyVibe, valueForMoney];

  factory RatingSummary.from(List<Review> reviews) {
    if (reviews.isEmpty) return const RatingSummary();
    double avg(int Function(Review) f) =>
        reviews.map(f).reduce((a, b) => a + b) / reviews.length;
    return RatingSummary(
      count: reviews.length,
      coffeeQuality: avg((r) => r.coffeeQuality),
      wifiReliability: avg((r) => r.wifiReliability),
      studyVibe: avg((r) => r.studyVibe),
      valueForMoney: avg((r) => r.valueForMoney),
    );
  }
}
