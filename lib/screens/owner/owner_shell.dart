import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cafe_provider.dart';
import 'branch_screen.dart';
import 'earnings_screen.dart';
import 'offerings_screen.dart';
import 'owner_calendar_screen.dart';
import 'owner_dashboard_screen.dart';

/// The cafe managed by the signed-in owner/barista.
Cafe? ownerCafe(BuildContext context, {bool listen = true}) {
  final auth = listen ? context.watch<AuthProvider>() : context.read<AuthProvider>();
  final cafes = listen ? context.watch<CafeProvider>() : context.read<CafeProvider>();
  return cafes.byId(auth.currentUser?.cafeId);
}

/// Cafe Owner / Barista navigation.
class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});

  static void goToTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_OwnerShellState>()?._set(index);

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _index = 0;
  void _set(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final cafe = ownerCafe(context);
    if (cafe == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      body: IndexedStack(index: _index, children: [
        for (final (i, page) in const [
          OwnerDashboardScreen(),
          OwnerCalendarScreen(),
          OfferingsScreen(),
          EarningsScreen(),
          BranchScreen(),
        ].indexed)
          HeroMode(enabled: i == _index, child: page),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _set,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month_rounded), label: 'Bookings'),
          NavigationDestination(
              icon: Icon(Icons.local_cafe_outlined), selectedIcon: Icon(Icons.local_cafe_rounded), label: 'Offerings'),
          NavigationDestination(
              icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights_rounded), label: 'Earnings'),
          NavigationDestination(
              icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront_rounded), label: 'Branch'),
        ],
      ),
    );
  }
}
