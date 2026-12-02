import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/booking.dart';
import '../../models/review.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../providers/finance_provider.dart';
import '../../providers/pass_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../customer/explore_screen.dart';
import 'booking_actions_sheet.dart';
import 'owner_shell.dart';

/// Cafe Owner Home UI: summary cards for today's bookings, active coffee
/// passes and branch profile status, plus today's schedule & ratings.
class OwnerDashboardScreen extends StatelessWidget {
  const OwnerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser!;
    final cafe = ownerCafe(context)!;
    final bp = context.watch<BookingProvider>();
    final pp = context.watch<PassProvider>();
    final fp = context.watch<FinanceProvider>();
    final cp = context.watch<CafeProvider>();

    final today = DateTime.now();
    final todays = bp.onDay(cafe.id, today, includeCancelled: false);
    final remaining = todays.where((b) => b.isActive).length;
    final activePasses = pp.subsForCafe(cafe.id);
    final month = fp.thisMonth(cafe.id);
    final last = fp.lastMonth(cafe.id);
    final trend = last.income == 0 ? 0 : ((month.income - last.income) / last.income * 100);
    final rating = cp.ratingFor(cafe.id);
    final reviews = cp.reviewsFor(cafe.id);
    final completeness = cafe.profileCompleteness;

    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 30), children: [
        // ------------------------------------------------------------ header
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Hi ${user.name.split(' ').first}', style: const TextStyle(color: AppColors.textMuted, fontSize: 15)),
              Text(cafe.name, style: Theme.of(context).textTheme.headlineMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          IconButton.filledTonal(
            tooltip: 'Search cafes',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const ExploreScreen(standalone: true))),
            icon: const Icon(Icons.search_rounded),
          ),
        ]),
        const SizedBox(height: 4),
        Text(Fmt.weekdayDate(today), style: const TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 16),
        // ------------------------------------------------------------ stat cards
        GridView(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: MediaQuery.of(context).size.width > 700 ? 4 : 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 172,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            FadeSlideIn(
              index: 0,
              child: StatCard(
                label: "Today's bookings",
                value: todays.length,
                icon: Icons.event_seat_rounded,
                color: AppColors.sky,
                caption: '$remaining still to serve',
                onTap: () => OwnerShell.goToTab(context, 1),
              ),
            ),
            FadeSlideIn(
              index: 1,
              child: StatCard(
                label: 'Active coffee passes',
                value: activePasses.length,
                icon: Icons.card_membership_rounded,
                color: AppColors.caramel,
                caption: '${pp.cupsToday(cafe.id)} cups redeemed today',
                onTap: () => OwnerShell.goToTab(context, 2),
              ),
            ),
            FadeSlideIn(
              index: 2,
              child: StatCard(
                label: 'Revenue this month',
                value: month.income,
                format: (v) => Fmt.bhdShort(v.toDouble()),
                icon: Icons.payments_rounded,
                color: AppColors.mint,
                caption: '${trend >= 0 ? '+' : '-'}${trend.abs().toStringAsFixed(0)}% vs last month',
                onTap: () => OwnerShell.goToTab(context, 3),
              ),
            ),
            FadeSlideIn(
              index: 3,
              child: StatCard(
                label: 'Completed sessions',
                value: cafe.completedSessions,
                icon: Icons.verified_rounded,
                color: AppColors.coffee,
                caption: rating.count == 0 ? 'No ratings yet' : 'Rated ${rating.overall.toStringAsFixed(1)} / 5',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // ------------------------------------------------------------ branch status
        FadeSlideIn(
          index: 4,
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).pushNamed(AppRoutes.editBranch),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  ProgressRing(
                    progress: completeness,
                    size: 70,
                    color: completeness >= 1 ? AppColors.mint : AppColors.caramel,
                    center: Text('${(completeness * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Branch profile status', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(
                        completeness >= 1
                            ? 'Complete – your cafe looks great in search & comparisons.'
                            : _missingHint(cafe.photos.length, cafe.description.length, cafe.tags.isEmpty),
                        style: const TextStyle(color: AppColors.textMuted, height: 1.35),
                      ),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        Pill(cafe.isOpenNow ? 'Open now' : 'Closed now',
                            color: cafe.isOpenNow ? AppColors.mint : AppColors.berry),
                        Pill('${cafe.blockedSlots.length} blocked slots', color: AppColors.mocha),
                      ]),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
                ]),
              ),
            ),
          ),
        ),
        // ------------------------------------------------------------ quick actions
        const SectionHeader('Quick actions', padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
        Row(children: [
          _Action(Icons.person_add_alt_1_rounded, 'Walk-in\nbooking',
              () => Navigator.of(context).pushNamed(AppRoutes.bookingForm, arguments: BookingArgs(cafe.id))),
          _Action(Icons.block_rounded, 'Block\nslot', () => Navigator.of(context).pushNamed(AppRoutes.availability)),
          _Action(Icons.add_box_rounded, 'Menu &\npasses', () => OwnerShell.goToTab(context, 2)),
          _Action(Icons.receipt_long_rounded, 'Log\nexpense', () => OwnerShell.goToTab(context, 3)),
        ]),
        // ------------------------------------------------------------ today's schedule
        SectionHeader("Today's schedule",
            padding: const EdgeInsets.fromLTRB(0, 22, 0, 6),
            action: 'Calendar',
            onAction: () => OwnerShell.goToTab(context, 1)),
        if (todays.isEmpty)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('No bookings today.', style: TextStyle(color: AppColors.textMuted)),
          ),
        for (var i = 0; i < todays.length; i++)
          FadeSlideIn(index: i, child: _TimelineTile(booking: todays[i], last: i == todays.length - 1)),
        // ------------------------------------------------------------ revenue mini
        const SectionHeader('Revenue trend (6 months)', padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(Fmt.bhd(month.income), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              Text('Net this month: ${Fmt.bhd(month.net)}', style: const TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 12),
              Sparkline(values: fp.monthly(cafe.id).map((m) => m.income).toList(), height: 54),
            ]),
          ),
        ),
        // ------------------------------------------------------------ ratings
        SectionHeader('Customer ratings',
            padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
            action: 'All reviews',
            onAction: () => Navigator.of(context).pushNamed(AppRoutes.ownerReviews)),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: rating.count == 0
                ? const Text('No reviews yet.', style: TextStyle(color: AppColors.textMuted))
                : Column(children: [
                    for (var i = 0; i < 4; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(children: [
                          SizedBox(
                            width: 120,
                            child: Text(Review.attributes[i],
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                          ),
                          Expanded(child: ScoreBar(value: rating.values[i] / 5, color: AppColors.caramel)),
                          const SizedBox(width: 10),
                          Text(rating.values[i].toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w900)),
                        ]),
                      ),
                    if (reviews.isNotEmpty) ...[
                      const Divider(height: 24),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.format_quote_rounded, color: AppColors.caramel),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('${reviews.first.comment}\n— ${reviews.first.customerName}',
                              style: const TextStyle(fontStyle: FontStyle.italic, height: 1.4)),
                        ),
                      ]),
                    ],
                  ]),
          ),
        ),
      ]),
    );
  }

  static String _missingHint(int photos, int descLen, bool noTags) {
    final missing = <String>[
      if (photos < 3) 'add ${3 - photos} more photo${3 - photos == 1 ? '' : 's'}',
      if (descLen < 20) 'write a description',
      if (noTags) 'add category tags',
    ];
    return missing.isEmpty ? 'Almost there – review your details.' : 'Tip: ${missing.join(', ')}.';
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Action(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(color: AppColors.latte, shape: BoxShape.circle),
                  child: Icon(icon, color: AppColors.coffee),
                ),
                const SizedBox(height: 8),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.2)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  final Booking booking;
  final bool last;
  const _TimelineTile({required this.booking, required this.last});

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final color = BookingStatus.color(b.status);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 64,
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(Fmt.hour(b.startHour),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: AppColors.textMuted)),
          ),
        ),
        Column(children: [
          const SizedBox(height: 14),
          Container(width: 14, height: 14, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          if (!last) Expanded(child: Container(width: 2, color: AppColors.divider)),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                onTap: () => showBookingActions(context, b),
                title: Text(b.customerName, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${b.partySize} guests · ${b.duration.toStringAsFixed(0)}h${b.note.isEmpty ? '' : ' · ${b.note}'}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Pill(b.status, color: color),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
