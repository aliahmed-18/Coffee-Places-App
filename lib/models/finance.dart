import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'map_utils.dart';

class TxnStatus {
  static const paid = 'Paid';
  static const pending = 'Pending';
  static const overdue = 'Overdue';
  static const all = [paid, pending, overdue];

  static Color color(String s) => s == paid
      ? AppColors.mint
      : s == overdue
          ? AppColors.berry
          : AppColors.amber;
}

/// An income or expense entry for the cafe's financial dashboard.
class CafeTransaction {
  static const incomeCategories = [
    'Coffee Pass', 'Table Bookings', 'Menu Sales', 'Catering', 'Other Income'
  ];
  static const expenseCategories = [
    'Coffee Beans', 'Milk', 'Packaging', 'Rent', 'Utilities', 'Staff', 'Equipment', 'Other'
  ];

  static IconData iconFor(String category) {
    switch (category) {
      case 'Coffee Pass':
        return Icons.card_membership_rounded;
      case 'Table Bookings':
        return Icons.table_restaurant_rounded;
      case 'Menu Sales':
        return Icons.local_cafe_rounded;
      case 'Catering':
        return Icons.celebration_rounded;
      case 'Coffee Beans':
        return Icons.grain_rounded;
      case 'Milk':
        return Icons.water_drop_rounded;
      case 'Packaging':
        return Icons.inventory_2_rounded;
      case 'Rent':
        return Icons.store_rounded;
      case 'Utilities':
        return Icons.bolt_rounded;
      case 'Staff':
        return Icons.groups_rounded;
      case 'Equipment':
        return Icons.coffee_maker_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  final String id;
  String cafeId;
  bool isIncome;
  String category;
  String title;
  double amount;
  DateTime date;
  DateTime? dueDate;
  String status;

  CafeTransaction({
    required this.id,
    required this.cafeId,
    required this.isIncome,
    required this.category,
    required this.title,
    required this.amount,
    required this.date,
    this.dueDate,
    this.status = TxnStatus.paid,
  });

  /// A pending bill becomes Overdue automatically once its due date passes.
  String get effectiveStatus {
    if (status == TxnStatus.pending &&
        dueDate != null &&
        dateOnly(dueDate!).isBefore(dateOnly(DateTime.now()))) {
      return TxnStatus.overdue;
    }
    return status;
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'cafeId': cafeId,
        'isIncome': isIncome,
        'category': category,
        'title': title,
        'amount': amount,
        'date': date.millisecondsSinceEpoch,
        'dueDate': dueDate?.millisecondsSinceEpoch,
        'status': status,
      };

  factory CafeTransaction.fromMap(Map<String, dynamic> m) => CafeTransaction(
        id: m['id'],
        cafeId: m['cafeId'],
        isIncome: m['isIncome'] == true,
        category: m['category'] ?? 'Other',
        title: m['title'] ?? '',
        amount: asDouble(m['amount']),
        date: asDate(m['date']),
        dueDate: asDateOrNull(m['dueDate']),
        status: m['status'] ?? TxnStatus.paid,
      );
}

/// "Saved Comparison List" e.g. 'Exam Study Spots'.
class SavedList {
  final String id;
  String customerId;
  String name;
  List<String> cafeIds;
  int iconIndex;
  DateTime createdAt;

  static const icons = [
    Icons.menu_book_rounded,
    Icons.favorite_rounded,
    Icons.nightlight_round,
    Icons.work_rounded,
    Icons.groups_rounded,
    Icons.star_rounded,
  ];

  SavedList({
    required this.id,
    required this.customerId,
    required this.name,
    required this.cafeIds,
    this.iconIndex = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'customerId': customerId,
        'name': name,
        'cafeIds': cafeIds,
        'iconIndex': iconIndex,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory SavedList.fromMap(Map<String, dynamic> m) => SavedList(
        id: m['id'],
        customerId: m['customerId'],
        name: m['name'] ?? '',
        cafeIds: asStringList(m['cafeIds']),
        iconIndex: asInt(m['iconIndex']),
        createdAt: asDate(m['createdAt']),
      );
}
