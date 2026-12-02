import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'map_utils.dart';

/// Booking lifecycle: Scheduled → In Progress → Completed (or Cancelled).
class BookingStatus {
  static const scheduled = 'Scheduled';
  static const inProgress = 'In Progress';
  static const completed = 'Completed';
  static const cancelled = 'Cancelled';
  static const flow = [scheduled, inProgress, completed];

  static Color color(String s) {
    switch (s) {
      case inProgress:
        return AppColors.amber;
      case completed:
        return AppColors.mint;
      case cancelled:
        return AppColors.berry;
      default:
        return AppColors.sky;
    }
  }

  static IconData icon(String s) {
    switch (s) {
      case inProgress:
        return Icons.local_cafe_rounded;
      case completed:
        return Icons.check_circle_rounded;
      case cancelled:
        return Icons.cancel_rounded;
      default:
        return Icons.event_available_rounded;
    }
  }
}

/// A table reservation at a cafe.
class Booking {
  final String id;
  String cafeId;
  String cafeName;
  String customerId;
  String customerName;
  DateTime date; // date only
  double startHour; // e.g. 15.5 = 3:30 PM
  double duration; // hours
  int partySize;
  String note;
  String status;
  Uint8List? proofPhoto;
  String createdBy; // customer / owner
  String? recurringGroupId;
  int rescheduleCount;
  DateTime createdAt;
  DateTime? completedAt;

  Booking({
    required this.id,
    required this.cafeId,
    required this.cafeName,
    required this.customerId,
    required this.customerName,
    required this.date,
    required this.startHour,
    this.duration = 2,
    this.partySize = 2,
    this.note = '',
    this.status = BookingStatus.scheduled,
    this.proofPhoto,
    this.createdBy = 'customer',
    this.recurringGroupId,
    this.rescheduleCount = 0,
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get endHour => startHour + duration;
  bool get isActive =>
      status == BookingStatus.scheduled || status == BookingStatus.inProgress;
  bool get isRecurring => recurringGroupId != null;

  DateTime get startDateTime => DateTime(date.year, date.month, date.day)
      .add(Duration(minutes: (startHour * 60).round()));

  bool overlaps(DateTime day, double start, double end) =>
      date.year == day.year &&
      date.month == day.month &&
      date.day == day.day &&
      start < endHour &&
      end > startHour;

  Map<String, dynamic> toMap() => {
        'id': id,
        'cafeId': cafeId,
        'cafeName': cafeName,
        'customerId': customerId,
        'customerName': customerName,
        'date': date.millisecondsSinceEpoch,
        'startHour': startHour,
        'duration': duration,
        'partySize': partySize,
        'note': note,
        'status': status,
        'proofPhoto': proofPhoto,
        'createdBy': createdBy,
        'recurringGroupId': recurringGroupId,
        'rescheduleCount': rescheduleCount,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'completedAt': completedAt?.millisecondsSinceEpoch,
      };

  factory Booking.fromMap(Map<String, dynamic> m) => Booking(
        id: m['id'],
        cafeId: m['cafeId'],
        cafeName: m['cafeName'] ?? '',
        customerId: m['customerId'] ?? '',
        customerName: m['customerName'] ?? '',
        date: asDate(m['date']),
        startHour: asDouble(m['startHour'], 9),
        duration: asDouble(m['duration'], 2),
        partySize: asInt(m['partySize'], 2),
        note: m['note'] ?? '',
        status: m['status'] ?? BookingStatus.scheduled,
        proofPhoto: asBytes(m['proofPhoto']),
        createdBy: m['createdBy'] ?? 'customer',
        recurringGroupId: m['recurringGroupId'],
        rescheduleCount: asInt(m['rescheduleCount']),
        createdAt: asDate(m['createdAt']),
        completedAt: asDateOrNull(m['completedAt']),
      );
}
