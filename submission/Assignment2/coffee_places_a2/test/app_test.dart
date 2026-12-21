import 'package:coffee_places_a2/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

void main() {
  testWidgets('Login, role routing and editable profiles', (t) async {
    t.view.physicalSize = const Size(390 * 3, 844 * 3);
    t.view.devicePixelRatio = 3;
    await t.pumpWidget(const CoffeePlacesApp());
    await settle(t);

    // empty login -> validation
    await t.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(t);
    expect(find.text('Please enter your email'), findsOneWidget);

    // wrong password
    await t.enterText(field('Email'), 'sara@brew.bh');
    await t.enterText(field('Password'), 'bad123');
    await t.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(t);
    expect(find.text('Incorrect email or password'), findsOneWidget);

    // customer login -> customer dashboard
    await t.tap(find.text('Customer'));
    await t.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(t);
    expect(find.text('Featured local cafes'), findsOneWidget);
    await t.tap(find.text('Open Late'));
    await settle(t);
    expect(find.text('Night Owl Juffair'), findsOneWidget);
    expect(find.text('Adliya Roastery'), findsNothing);
    await t.tap(find.text('Seef Study House'));
    await settle(t);
    expect(find.text('Seating capacity'), findsOneWidget);
    await t.pageBack();
    await settle(t);

    // customer profile edit
    await t.tap(find.text('Profile'));
    await settle(t);
    expect(find.text('Coffee Explorer'), findsOneWidget);
    await t.tap(find.text('Edit profile'));
    await settle(t);
    await t.enterText(field('Full name'), 'Sara Al-Khalifa');
    await t.scrollUntilVisible(find.text('Save profile'), 200, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
    await t.tap(find.text('Save profile'));
    await settle(t);
    expect(find.text('Sara Al-Khalifa'), findsOneWidget);

    // sign out
    await t.scrollUntilVisible(find.text('Sign out'), 200, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
    await t.tap(find.text('Sign out'));
    await settle(t);
    expect(find.text('Welcome back'), findsOneWidget);

    // owner login -> owner dashboard
    await t.tap(find.text('Cafe Owner'));
    await t.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
    await settle(t);
    expect(find.text("Today's bookings"), findsOneWidget);
    expect(find.text('Branch profile status'), findsOneWidget);

    // edit cafe -> validation + save
    await t.tap(find.text('My Cafe'));
    await settle(t);
    await t.tap(find.text('Edit'));
    await settle(t);
    await t.enterText(field('Seating capacity'), '0');
    await t.scrollUntilVisible(find.text('Save cafe profile'), 200, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
    await t.tap(find.text('Save cafe profile'));
    await settle(t);
    expect(find.text('Enter 1 - 500'), findsOneWidget);
    await t.enterText(field('Seating capacity'), '75');
    await t.drag(find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last, const Offset(0, 3000));
    await settle(t);
    await t.enterText(field('Cafe name'), 'Seef Study Lounge');
    await t.scrollUntilVisible(find.text('Save cafe profile'), 200, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
    await t.tap(find.text('Save cafe profile'));
    await settle(t);
    expect(find.text('Seef Study Lounge'), findsWidgets);
    expect(find.text('75 seats'), findsOneWidget);

    // sign up as a new owner
    await t.tap(find.text('Profile'));
    await settle(t);
    await t.scrollUntilVisible(find.text('Sign out'), 200, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
    await t.tap(find.text('Sign out'));
    await settle(t);
    await t.tap(find.text('New here? Create an account'));
    await settle(t);
    await t.tap(find.text('Cafe Owner'));
    await settle(t);
    await t.enterText(field('Full name'), 'Hasan Yousif');
    await t.enterText(field('Email'), 'hasan@brewlab.bh');
    await t.enterText(field('Phone'), '+973 3344 1122');
    await t.enterText(field('Cafe name'), 'Brew Lab');
    await t.enterText(field('Password'), 'Brew2026');
    await t.enterText(field('Confirm password'), 'Brew2026');
    await t.scrollUntilVisible(find.text('Create owner account'), 200, scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last);
    await t.tap(find.text('Create owner account'));
    await settle(t);
    expect(find.text('Brew Lab'), findsOneWidget);
    expect(find.text("Today's bookings"), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    expect(t.takeException(), isNull);
  });
}
