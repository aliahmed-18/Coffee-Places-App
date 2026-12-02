import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/compare_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import 'activity_screen.dart';
import 'customer_home_screen.dart';
import 'customer_profile_screen.dart';
import 'explore_screen.dart';
import 'saved_lists_screen.dart';

/// Coffee Explorer navigation: Home · Explore · Saved · Activity · Profile,
/// plus a floating "compare tray" that appears when cafes are selected.
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  /// Lets child screens switch tabs (e.g. "See all" → Explore).
  static void goToTab(BuildContext context, int index) =>
      context.findAncestorStateOfType<_CustomerShellState>()?._setIndex(index);

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;

  void _setIndex(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = const [
      CustomerHomeScreen(),
      ExploreScreen(),
      SavedListsScreen(embedded: true),
      ActivityScreen(),
      CustomerProfileScreen(),
    ];
    return Scaffold(
      body: Stack(children: [
        // HeroMode: only the visible tab takes part in Hero animations,
        // so the same cafe card on two tabs never clashes.
        IndexedStack(index: _index, children: [
          for (var i = 0; i < pages.length; i++) HeroMode(enabled: i == _index, child: pages[i]),
        ]),
        const Positioned(left: 16, right: 16, bottom: 12, child: _CompareTray()),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _setIndex,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.search_rounded), selectedIcon: Icon(Icons.manage_search_rounded), label: 'Explore'),
          NavigationDestination(
              icon: Icon(Icons.bookmarks_outlined), selectedIcon: Icon(Icons.bookmarks_rounded), label: 'Saved'),
          NavigationDestination(
              icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note_rounded), label: 'Activity'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}

/// Slides up from the bottom when 1–3 cafes are picked for comparison.
class _CompareTray extends StatelessWidget {
  const _CompareTray();

  @override
  Widget build(BuildContext context) {
    final compare = context.watch<CompareProvider>();
    final visible = compare.count > 0;
    return AnimatedSlide(
      offset: visible ? Offset.zero : const Offset(0, 2),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 250),
        opacity: visible ? 1 : 0,
        child: Material(
          color: AppColors.espresso,
          elevation: 10,
          shadowColor: Colors.black45,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
            child: Row(children: [
              const Icon(Icons.compare_arrows_rounded, color: AppColors.caramel),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text('${compare.count} of 3 cafes selected',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                  Text(compare.canCompare ? 'Ready to compare side-by-side' : 'Pick at least one more cafe',
                      style: const TextStyle(color: AppColors.latte, fontSize: 12)),
                ]),
              ),
              IconButton(
                tooltip: 'Clear',
                onPressed: compare.clear,
                icon: const Icon(Icons.close_rounded, color: AppColors.latte),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.caramel,
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                onPressed: compare.canCompare ? () => Navigator.of(context).pushNamed(AppRoutes.compare) : null,
                child: const Text('Compare'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
