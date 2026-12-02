import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/booking.dart';
import '../../models/coffee_pass.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../providers/pass_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common.dart';
import '../shared/cafe_details_screen.dart';

/// Explorer activity: bookings (reschedule / cancel), coffee passes with
/// the monthly cup counter, and review history.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('My activity', style: Theme.of(context).textTheme.headlineMedium),
            ),
          ),
          const TabBar(
            labelStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            indicatorSize: TabBarIndicatorSize.label,
            tabs: [
              Tab(icon: Icon(Icons.event_seat_rounded), text: 'Bookings'),
              Tab(icon: Icon(Icons.card_membership_rounded), text: 'Passes'),
              Tab(icon: Icon(Icons.rate_review_rounded), text: 'Reviews'),
            ],
          ),
          const Expanded(
            child: TabBarView(children: [_BookingsTab(), _PassesTab(), _ReviewsTab()]),
          ),
        ]),
      ),
    );
  }
}

class _BookingsTab extends StatefulWidget {
  const _BookingsTab();

  @override
  State<_BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<_BookingsTab> {
  bool _upcoming = true;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser!;
    final bp = context.watch<BookingProvider>();
    final now = DateTime.now();
    final all = bp.forCustomer(user.id);
    final upcoming = all
        .where((b) => b.isActive && b.startDateTime.add(Duration(minutes: (b.duration * 60).round())).isAfter(now))
        .toList();
    final past = all.where((b) => !upcoming.contains(b)).toList().reversed.toList();
    final list = _upcoming ? upcoming : past;

    return ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 110), children: [
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: true, label: Text('Upcoming (${upcoming.length})')),
          ButtonSegment(value: false, label: Text('History (${past.length})')),
        ],
        selected: {_upcoming},
        showSelectedIcon: false,
        onSelectionChanged: (s) => setState(() => _upcoming = s.first),
      ),
      const SizedBox(height: 14),
      if (list.isEmpty)
        EmptyState(
          icon: Icons.event_busy_rounded,
          title: _upcoming ? 'No upcoming bookings' : 'No history yet',
          message: 'Find a cafe and reserve a table for your next study session.',
        ),
      for (var i = 0; i < list.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FadeSlideIn(
            key: ValueKey(list[i].id),
            index: i,
            child: BookingCard(
              booking: list[i],
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.cafeDetails, arguments: list[i].cafeId),
              actions: [
                if (list[i].status == BookingStatus.scheduled) ...[
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).pushNamed(AppRoutes.bookingForm,
                        arguments: BookingArgs(list[i].cafeId, rescheduleBookingId: list[i].id)),
                    icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                    label: const Text('Reschedule'),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: AppColors.berry),
                    onPressed: () async {
                      final ok = await confirmDialog(context,
                          title: 'Cancel booking?',
                          message: '${list[i].cafeName} on ${Fmt.weekdayDate(list[i].date)} will be cancelled.',
                          confirm: 'Cancel booking',
                          danger: true);
                      if (ok && context.mounted) {
                        await context.read<BookingProvider>().cancel(list[i]);
                        if (context.mounted) showSnack(context, 'Booking cancelled');
                      }
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Cancel'),
                  ),
                ],
                if (list[i].status == BookingStatus.completed)
                  TextButton.icon(
                    onPressed: () => Navigator.of(context).pushNamed(AppRoutes.writeReview, arguments: list[i].cafeId),
                    icon: const Icon(Icons.star_rounded, size: 18),
                    label: const Text('Rate visit'),
                  ),
              ],
            ),
          ),
        ),
    ]);
  }
}

class _PassesTab extends StatelessWidget {
  const _PassesTab();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser!;
    final passes = context.watch<PassProvider>();
    final cafes = context.watch<CafeProvider>();
    final subs = passes.subsForCustomer(user.id);

    if (subs.isEmpty) {
      return const EmptyState(
        icon: Icons.card_membership_rounded,
        title: 'No coffee passes',
        message: 'Open any cafe and join a monthly Coffee Pass to save on your daily cup.',
      );
    }
    return ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 110), children: [
      for (var i = 0; i < subs.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: FadeSlideIn(index: i, child: _PassCard(sub: subs[i], cafeName: cafes.byId(subs[i].cafeId)?.name ?? '')),
        ),
    ]);
  }
}

class _PassCard extends StatelessWidget {
  final PassSubscription sub;
  final String cafeName;
  const _PassCard({required this.sub, required this.cafeName});

  @override
  Widget build(BuildContext context) {
    final s = sub;
    final active = s.isActive;
    final colors = active ? [AppColors.espresso, AppColors.mocha] : [Colors.grey.shade600, Colors.grey.shade400];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ProgressRing(
            progress: s.progress,
            size: 96,
            stroke: 10,
            color: AppColors.caramel,
            center: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('${s.cupsLeft}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
              const Text('cups left', style: TextStyle(color: AppColors.latte, fontSize: 11)),
            ]),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.planName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
              Text(cafeName, style: const TextStyle(color: AppColors.latte)),
              const SizedBox(height: 8),
              Text('${s.cupsUsed}/${s.cupsPerMonth} used this month',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              Text(active ? 'Renews ${Fmt.date(s.periodEnd)} · ${Fmt.bhd(s.price)}' : 'Cancelled',
                  style: const TextStyle(color: AppColors.latte, fontSize: 12.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        // cup dots – one per cup in the month
        Wrap(spacing: 5, runSpacing: 5, children: [
          for (var i = 0; i < s.cupsPerMonth; i++)
            AnimatedContainer(
              duration: Duration(milliseconds: 300 + i * 20),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: i < s.cupsUsed ? AppColors.caramel : Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
            ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              Pill('${s.totalRedeemed} cups all-time',
                  icon: Icons.local_cafe_rounded, color: Colors.white, background: Colors.white24),
              Pill('${s.renewals} renewals', icon: Icons.autorenew_rounded, color: Colors.white, background: Colors.white24),
            ]),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () async {
              final pp = context.read<PassProvider>();
              if (active) {
                final ok = await confirmDialog(context,
                    title: 'Cancel pass?',
                    message: 'Your ${s.planName} will stop renewing.',
                    confirm: 'Cancel pass',
                    danger: true);
                if (ok) await pp.cancelSub(s);
              } else {
                await pp.reactivate(s);
                if (context.mounted) showSnack(context, 'Pass reactivated – fresh month started!');
              }
            },
            child: Text(active ? 'Cancel' : 'Reactivate'),
          ),
        ]),
        if (s.redemptions.isNotEmpty) ...[
          const Divider(color: Colors.white24, height: 20),
          Text('Last redeemed ${Fmt.relative(s.redemptions.last)}',
              style: const TextStyle(color: AppColors.latte, fontSize: 12)),
        ],
      ]),
    );
  }
}

class _ReviewsTab extends StatelessWidget {
  const _ReviewsTab();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser!;
    final cafes = context.watch<CafeProvider>();
    final reviews = cafes.reviewsBy(user.id);
    if (reviews.isEmpty) {
      return const EmptyState(
        icon: Icons.rate_review_outlined,
        title: 'No reviews yet',
        message: 'After your visit, rate the coffee, Wi-Fi, study vibe and value.',
      );
    }
    return ListView(padding: const EdgeInsets.fromLTRB(20, 14, 20, 110), children: [
      for (var i = 0; i < reviews.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FadeSlideIn(
            index: i,
            child: ReviewTile(
              review: reviews[i],
              cafeName: cafes.byId(reviews[i].cafeId)?.name,
              trailing: PopupMenuButton<String>(
                onSelected: (v) async {
                  if (v == 'edit') {
                    Navigator.of(context).pushNamed(AppRoutes.writeReview, arguments: reviews[i].cafeId);
                  } else {
                    final ok = await confirmDialog(context,
                        title: 'Delete review?', message: 'This cannot be undone.', confirm: 'Delete', danger: true);
                    if (ok && context.mounted) await context.read<CafeProvider>().deleteReview(reviews[i].id);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          ),
        ),
    ]);
  }
}
