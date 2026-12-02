import 'package:hive_flutter/hive_flutter.dart';

/// Central place for all Hive boxes (local NoSQL database – Slide 09).
///
/// Every record is stored as a plain `Map` under its id, using the
/// `toMap()` / `fromMap()` methods on each model class.
class Db {
  static const users = 'users';
  static const cafes = 'cafes';
  static const menu = 'menu';
  static const passPlans = 'pass_plans';
  static const subscriptions = 'subscriptions';
  static const bookings = 'bookings';
  static const reviews = 'reviews';
  static const transactions = 'transactions';
  static const savedLists = 'saved_lists';
  static const session = 'session';

  static const all = [
    users, cafes, menu, passPlans, subscriptions,
    bookings, reviews, transactions, savedLists, session,
  ];

  /// Initialise Hive and open every box before `runApp`.
  static Future<void> init() async {
    await Hive.initFlutter();
    for (final name in all) {
      await Hive.openBox(name);
    }
  }

  static Box box(String name) => Hive.box(name);

  /// Wipes everything (used by "Reset demo data" in settings).
  static Future<void> clearAll() async {
    for (final name in all) {
      await Hive.box(name).clear();
    }
  }
}
