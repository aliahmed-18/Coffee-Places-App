import 'dart:io';

import 'package:coffee_places_app/main.dart';
import 'package:coffee_places_app/providers/auth_provider.dart';
import 'package:coffee_places_app/providers/booking_provider.dart';
import 'package:coffee_places_app/providers/cafe_provider.dart';
import 'package:coffee_places_app/providers/compare_provider.dart';
import 'package:coffee_places_app/providers/finance_provider.dart';
import 'package:coffee_places_app/providers/pass_provider.dart';
import 'package:coffee_places_app/routes.dart';
import 'package:coffee_places_app/services/db.dart';
import 'package:coffee_places_app/services/seed.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

/// Opens every main screen of both roles with the demo data and fails on
/// any exception or layout overflow.
void main() {
  setUpAll(() async {
    Hive.init(Directory.systemTemp.createTempSync('brew_test').path);
    for (final b in Db.all) {
      await Hive.openBox(b);
    }
    await Seed.run();
  });

  Widget app() => MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => CafeProvider()),
          ChangeNotifierProvider(create: (_) => CompareProvider()),
          ChangeNotifierProvider(create: (_) => BookingProvider()),
          ChangeNotifierProvider(create: (_) => PassProvider()),
          ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ],
        child: const CoffeePlacesApp(),
      );

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  /// Push a route, let it render, then pop back.
  Future<void> push(WidgetTester t, String route, [Object? args]) async {
    final nav = Navigator.of(t.element(find.byType(NavigationBar)));
    nav.pushNamed(route, arguments: args);
    await settle(t);
    final ex = t.takeException();
    if (ex is FlutterError) debugPrint(ex.toStringDeep());
    expect(ex, isNull, reason: route);
    nav.pop();
    await settle(t);
  }

  Future<void> openTab(WidgetTester t, String label) async {
    await t.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
    await settle(t);
  }

  testWidgets('Owner screens render', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    await t.runAsync(() => Db.box(Db.session).put('userId', 'u_owner'));
    await t.pumpWidget(app());
    await settle(t);
    await settle(t);
    expect(find.text('Seef Study House'), findsWidgets);
    for (final tab in ['Bookings', 'Offerings', 'Earnings', 'Branch', 'Dashboard']) {
      await openTab(t, tab);
    }
    // calendar views
    await openTab(t, 'Bookings');
    await t.tap(find.text('Day'));
    await settle(t);
    await t.tap(find.text('Month'));
    await settle(t);
    // offerings tabs
    await openTab(t, 'Offerings');
    await t.tap(find.text('Pass plans'));
    await settle(t);
    await t.tap(find.text('Members'));
    await settle(t);
    for (final r in [AppRoutes.availability, AppRoutes.editBranch, AppRoutes.ownerReviews]) {
      await push(t, r);
    }
    await push(t, AppRoutes.bookingForm, const BookingArgs('cafe_seef'));
    expect(t.takeException(), isNull);
  });

  testWidgets('Customer screens render', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    await t.runAsync(() => Db.box(Db.session).put('userId', 'u_sara'));
    await t.pumpWidget(app());
    await settle(t);
    await settle(t);
    for (final tab in ['Explore', 'Saved', 'Activity', 'Profile', 'Home']) {
      await openTab(t, tab);
    }
    await openTab(t, 'Activity');
    await t.tap(find.text('Passes'));
    await settle(t);
    await t.tap(find.text('Reviews'));
    await settle(t);
    await push(t, AppRoutes.cafeDetails, 'cafe_seef');
    await push(t, AppRoutes.bookingForm, const BookingArgs('cafe_saar'));
    await push(t, AppRoutes.writeReview, 'cafe_adliya');
    await push(t, AppRoutes.editProfile);
    await push(t, AppRoutes.savedLists);
    t.element(find.byType(NavigationBar)).read<CompareProvider>().setAll(['cafe_seef', 'cafe_saar', 'cafe_zallaq']);
    await push(t, AppRoutes.compare);
    expect(t.takeException(), isNull);
  });
}
