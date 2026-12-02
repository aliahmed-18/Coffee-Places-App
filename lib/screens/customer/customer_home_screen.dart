import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/booking.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../providers/pass_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cafe_widgets.dart';
import '../../widgets/common.dart';
import 'customer_shell.dart';

/// Customer Home UI: featured cafes, quick category chips
/// ('Best for Study', 'Specialty V60', 'Open Late') and a shortcut to the
/// Comparison Tool.
class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  static const categories = [
    ('Best for Study', Icons.menu_book_rounded),
    ('Specialty V60', Icons.coffee_maker_rounded),
    ('Open Late', Icons.nightlight_round),
    ('Quiet Zone', Icons.volume_off_rounded),
    ('Family Friendly', Icons.family_restroom_rounded),
    ('Desserts', Icons.cake_rounded),
  ];
  String _category = categories.first.$1;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final cafes = context.watch<CafeProvider>();
    final bookings = context.watch<BookingProvider>();
    final passes = context.watch<PassProvider>();
    if (user == null) return const SizedBox();

    final upcoming = bookings.upcomingFor(user.id);
    final mySubs = passes.subsForCustomer(user.id).where((s) => s.isActive).toList();
    final categoryCafes = cafes.byCategory(_category);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.only(bottom: 110),
        children: [
          // ---------------------------------------------------------- header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${_greeting()},', style: const TextStyle(color: AppColors.textMuted, fontSize: 15)),
                  Text(user.name.split(' ').first,
                      style: Theme.of(context).textTheme.headlineMedium),
                ]),
              ),
              GestureDetector(
                onTap: () => CustomerShell.goToTab(context, 4),
                child: UserAvatar(photo: user.photo, initials: user.initials, radius: 26),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          // ---------------------------------------------------------- search
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GestureDetector(
              onTap: () => CustomerShell.goToTab(context, 1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.divider),
                ),
                child: const Row(children: [
                  Icon(Icons.search_rounded, color: AppColors.mocha),
                  SizedBox(width: 10),
                  Expanded(
                      child: Text('Search cafes, areas, vibes…', style: TextStyle(color: AppColors.textMuted))),
                  Icon(Icons.tune_rounded, color: AppColors.mocha),
                ]),
              ),
            ),
          ),
          // ---------------------------------------------------------- compare banner
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: FadeSlideIn(
              child: _CompareBanner(onTap: () => CustomerShell.goToTab(context, 1)),
            ),
          ),
          // ---------------------------------------------------------- upcoming booking
          if (upcoming.isNotEmpty) ...[
            const SectionHeader('Your next visit'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: FadeSlideIn(index: 1, child: _UpcomingCard(booking: upcoming.first)),
            ),
          ],
          // ---------------------------------------------------------- featured
          SectionHeader('Featured in Bahrain',
              action: 'See all', onAction: () => CustomerShell.goToTab(context, 1)),
          SizedBox(
            height: 230,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: cafes.featured.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (_, i) {
                final c = cafes.featured[i];
                return FadeSlideIn(
                  index: i,
                  child: CafeMiniCard(
                    cafe: c,
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.cafeDetails, arguments: c.id),
                  ),
                );
              },
            ),
          ),
          // ---------------------------------------------------------- categories
          const SectionHeader('Browse by vibe'),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final (label, icon) = categories[i];
                final sel = label == _category;
                return ChoiceChip(
                  selected: sel,
                  showCheckmark: false,
                  avatar: Icon(icon, size: 18, color: sel ? Colors.white : AppColors.coffee),
                  label: Text(label),
                  labelStyle: TextStyle(color: sel ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
                  onSelected: (_) => setState(() => _category = label),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0.05, 0), end: Offset.zero).animate(a),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey(_category),
              children: categoryCafes.isEmpty
                  ? [
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('No cafes in this category yet', style: TextStyle(color: AppColors.textMuted)),
                      )
                    ]
                  : [
                      for (var i = 0; i < categoryCafes.length && i < 4; i++)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                          child: FadeSlideIn(
                            index: i,
                            child: CafeCard(
                              cafe: categoryCafes[i],
                              onTap: () => Navigator.of(context)
                                  .pushNamed(AppRoutes.cafeDetails, arguments: categoryCafes[i].id),
                            ),
                          ),
                        ),
                    ],
            ),
          ),
          // ---------------------------------------------------------- passes
          if (mySubs.isNotEmpty) ...[
            SectionHeader('My Coffee Passes', action: 'Details', onAction: () => CustomerShell.goToTab(context, 3)),
            SizedBox(
              height: 112,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                scrollDirection: Axis.horizontal,
                itemCount: mySubs.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (_, i) {
                  final s = mySubs[i];
                  final cafe = cafes.byId(s.cafeId);
                  return Container(
                    width: 260,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: AppColors.gradientFor(cafe?.coverIndex ?? i)),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(children: [
                      ProgressRing(
                        progress: s.progress,
                        size: 70,
                        color: Colors.white,
                        center: Text('${s.cupsLeft}',
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(s.planName,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                              Text(cafe?.name ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.latte, fontSize: 12.5)),
                              const SizedBox(height: 6),
                              Text('cups left · ${s.daysLeft} days to renew',
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                            ]),
                      ),
                    ]),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompareBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _CompareBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.espresso, AppColors.mocha],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(color: AppColors.espresso.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8)),
          ],
        ),
        child: Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Side-by-Side Compare',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
              SizedBox(height: 6),
              Text('Pick 2–3 cafes and compare prices, Wi-Fi, vibe & amenities in one matrix.',
                  style: TextStyle(color: AppColors.latte, height: 1.35)),
              SizedBox(height: 12),
              Pill('Start comparing', icon: Icons.arrow_forward_rounded, color: AppColors.espresso, background: AppColors.caramel),
            ]),
          ),
          const SizedBox(width: 10),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.compare_arrows_rounded, color: AppColors.caramel, size: 40),
          ),
        ]),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  final Booking booking;
  const _UpcomingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).pushNamed(AppRoutes.cafeDetails, arguments: b.cafeId),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            Container(
              width: 62,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(color: AppColors.latte, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                Text(Fmt.months[b.date.month - 1].toUpperCase(),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.mocha)),
                Text('${b.date.day}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              ]),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.cafeName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 4),
                Text('${Fmt.weekdays[b.date.weekday - 1]} · ${Fmt.hoursRange(b.startHour, b.endHour)}',
                    style: const TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  Pill(b.status, icon: BookingStatus.icon(b.status), color: BookingStatus.color(b.status)),
                  Pill('${b.partySize} guests', icon: Icons.group_rounded, color: AppColors.mocha),
                ]),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
          ]),
        ),
      ),
    );
  }
}
