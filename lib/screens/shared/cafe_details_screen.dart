import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../models/coffee_pass.dart';
import '../../models/menu_item.dart';
import '../../models/review.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../providers/compare_provider.dart';
import '../../providers/pass_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cafe_widgets.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_widgets.dart';

class CafeDetailsScreen extends StatelessWidget {
  final String cafeId;
  const CafeDetailsScreen({super.key, required this.cafeId});

  @override
  Widget build(BuildContext context) {
    final cafes = context.watch<CafeProvider>();
    final auth = context.watch<AuthProvider>();
    final cafe = cafes.byId(cafeId);
    if (cafe == null) {
      return const Scaffold(body: EmptyState(icon: Icons.store_rounded, title: 'Cafe not found', message: ''));
    }
    final rating = cafes.ratingFor(cafe.id);
    final reviews = cafes.reviewsFor(cafe.id);
    final menu = cafes.menuFor(cafe.id).where((m) => m.available).toList();
    final isCustomer = !auth.isOwner;

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 280,
          pinned: true,
          stretch: true,
          backgroundColor: AppColors.espresso,
          foregroundColor: Colors.white,
          leading: Padding(
            padding: const EdgeInsets.all(8),
            child: CircleAvatar(
              backgroundColor: Colors.black38,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
          actions: [
            if (isCustomer)
              Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  backgroundColor: Colors.black38,
                  child: IconButton(
                    icon: Icon(auth.isFavorite(cafe.id) ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        color: auth.isFavorite(cafe.id) ? AppColors.berry : Colors.white, size: 20),
                    onPressed: () => context.read<AuthProvider>().toggleFavorite(cafe.id),
                  ),
                ),
              ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            stretchModes: const [StretchMode.zoomBackground],
            background: Hero(
              tag: 'cafe-cover-${cafe.id}',
              child: CafeCover(cafe: cafe, height: 330, borderRadius: BorderRadius.zero),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ---------------------------------------------------- title
              FadeSlideIn(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(cafe.name, style: Theme.of(context).textTheme.headlineMedium),
                      const SizedBox(height: 6),
                      Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                        Pill(cafe.area, icon: Icons.place_rounded, color: AppColors.mocha),
                        Pill(cafe.isOpenNow ? 'Open now' : 'Closed',
                            icon: Icons.schedule_rounded, color: cafe.isOpenNow ? AppColors.mint : AppColors.berry),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          RatingStars(rating.overall, size: 16),
                          const SizedBox(width: 4),
                          Flexible(child: Text(rating.count == 0 ? 'No reviews' : '${rating.overall.toStringAsFixed(1)} · ${rating.count}',
                              style: const TextStyle(fontWeight: FontWeight.w700))),
                        ]),
                      ]),
                    ]),
                  ),
                  if (isCustomer) _CompareButton(cafeId: cafe.id),
                ]),
              ),
              const SizedBox(height: 18),
              // ---------------------------------------------------- prices
              FadeSlideIn(
                index: 1,
                child: Row(children: [
                  _PriceTile('Spanish Latte', cafe.priceSpanishLatte, Icons.local_cafe_rounded),
                  const SizedBox(width: 10),
                  _PriceTile('Espresso', cafe.priceEspresso, Icons.coffee_rounded),
                  const SizedBox(width: 10),
                  _PriceTile('V60', cafe.priceV60, Icons.coffee_maker_rounded),
                ]),
              ),
              const SizedBox(height: 18),
              // ---------------------------------------------------- specs grid
              FadeSlideIn(index: 2, child: _SpecsGrid(cafe: cafe)),
              if (cafe.description.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(cafe.description, style: const TextStyle(fontSize: 15, height: 1.5)),
              ],
              if (cafe.tags.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final t in cafe.tags) Pill(t, icon: Icons.local_offer_rounded, color: AppColors.coffee),
                ]),
              ],
              if (cafe.photos.isNotEmpty) ...[
                const SectionHeader('Interior & menu photos', padding: EdgeInsets.fromLTRB(0, 24, 0, 10)),
                PhotoStrip(photos: cafe.photos, heroPrefix: 'cafe-${cafe.id}', size: 120),
              ],
              // ---------------------------------------------------- hours
              const SectionHeader('Opening hours', padding: EdgeInsets.fromLTRB(0, 24, 0, 6)),
              _HoursCard(cafe: cafe),
              // ---------------------------------------------------- passes
              _PassesSection(cafe: cafe, isCustomer: isCustomer),
              // ---------------------------------------------------- menu
              if (menu.isNotEmpty) ...[
                const SectionHeader('Menu', padding: EdgeInsets.fromLTRB(0, 24, 0, 6)),
                _MenuList(items: menu),
              ],
              // ---------------------------------------------------- reviews
              SectionHeader('Reviews',
                  padding: const EdgeInsets.fromLTRB(0, 24, 0, 6),
                  action: isCustomer ? 'Write review' : null,
                  onAction: () => Navigator.of(context).pushNamed(AppRoutes.writeReview, arguments: cafe.id)),
              if (rating.count > 0) _RatingBreakdown(rating: rating),
              const SizedBox(height: 12),
              if (reviews.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('No reviews yet – be the first!', style: TextStyle(color: AppColors.textMuted)),
                ),
              for (var i = 0; i < reviews.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: FadeSlideIn(index: i, child: ReviewTile(review: reviews[i])),
                ),
            ]),
          ),
        ),
      ]),
      bottomNavigationBar: isCustomer
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(children: [
                  Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Avg. drink', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    Text(Fmt.bhd(cafe.avgPrice), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  ]),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          Navigator.of(context).pushNamed(AppRoutes.bookingForm, arguments: BookingArgs(cafe.id)),
                      icon: const Icon(Icons.event_seat_rounded),
                      label: const Text('Book a table'),
                    ),
                  ),
                ]),
              ),
            )
          : null,
    );
  }
}

class _CompareButton extends StatelessWidget {
  final String cafeId;
  const _CompareButton({required this.cafeId});

  @override
  Widget build(BuildContext context) {
    final compare = context.watch<CompareProvider>();
    final selected = compare.contains(cafeId);
    return FilledButton.tonalIcon(
      style: FilledButton.styleFrom(
        backgroundColor: selected ? AppColors.coffee : AppColors.latte,
        foregroundColor: selected ? Colors.white : AppColors.coffee,
        minimumSize: const Size(0, 42),
      ),
      onPressed: () {
        if (!compare.toggle(cafeId)) {
          showSnack(context, 'You can compare up to 3 cafes', icon: Icons.info_rounded);
        } else if (compare.canCompare && compare.contains(cafeId)) {
          showSnack(context, 'Added – ${compare.count} cafes ready to compare');
        }
      },
      icon: Icon(selected ? Icons.check_rounded : Icons.compare_arrows_rounded, size: 18),
      label: Text(selected ? 'Added' : 'Compare'),
    );
  }
}

class _PriceTile extends StatelessWidget {
  final String label;
  final double price;
  final IconData icon;
  const _PriceTile(this.label, this.price, this.icon);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.divider)),
        child: Column(children: [
          Icon(icon, color: AppColors.caramel),
          const SizedBox(height: 6),
          Text(price.toStringAsFixed(3), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12), textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}

class _SpecsGrid extends StatelessWidget {
  final Cafe cafe;
  const _SpecsGrid({required this.cafe});

  @override
  Widget build(BuildContext context) {
    final specs = [
      (Icons.wifi_rounded, 'Wi-Fi', '${cafe.wifiMbps} Mbps · ${cafe.wifiTier}'),
      (Icons.power_rounded, 'Outlets', cafe.outlets),
      (Icons.volume_down_rounded, 'Noise', cafe.noise),
      (Icons.chair_rounded, 'Comfort', '${cafe.seatingComfort}/5'),
      (Icons.groups_rounded, 'Capacity', '${cafe.capacity} seats'),
      (Icons.local_parking_rounded, 'Parking', cafe.parking ? 'Available' : 'No'),
      (Icons.deck_rounded, 'Outdoor', cafe.outdoorSeating ? 'Yes' : 'No'),
      (Icons.menu_book_rounded, 'Study score', '${cafe.studyScore}/100'),
    ];
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth > 520 ? 4 : 2;
      return GridView.count(
        crossAxisCount: cols,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: cols == 4 ? 2.1 : 2.7,
        children: [
          for (final (icon, label, value) in specs)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: AppColors.latte.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Icon(icon, color: AppColors.coffee, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                    Text(value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                  ]),
                ),
              ]),
            ),
        ],
      );
    });
  }
}

class _HoursCard extends StatelessWidget {
  final Cafe cafe;
  const _HoursCard({required this.cafe});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday - 1;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(children: [
          for (var i = 0; i < 7; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(children: [
                SizedBox(
                  width: 110,
                  child: Text(Fmt.weekdaysLong[i],
                      style: TextStyle(fontWeight: i == today ? FontWeight.w900 : FontWeight.w500,
                          color: i == today ? AppColors.coffee : AppColors.textDark)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cafe.workingHours[i].closed
                        ? 'Closed'
                        : Fmt.hoursRange(cafe.workingHours[i].open, cafe.workingHours[i].close),
                    textAlign: TextAlign.right,
                    style: TextStyle(fontWeight: i == today ? FontWeight.w900 : FontWeight.w600,
                        color: cafe.workingHours[i].closed ? AppColors.berry : null),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

class _PassesSection extends StatelessWidget {
  final Cafe cafe;
  final bool isCustomer;
  const _PassesSection({required this.cafe, required this.isCustomer});

  Future<void> _subscribe(BuildContext context, PassPlan p) async {
    final ok = await confirmDialog(context,
        title: 'Subscribe to ${p.name}?',
        message: '${p.cupsPerMonth} cups every month for ${Fmt.bhd(p.price)}.\n'
            'Renews automatically every 30 days. You can cancel anytime.',
        confirm: 'Subscribe');
    if (!ok || !context.mounted) return;
    final user = context.read<AuthProvider>().currentUser!;
    final err = await context.read<PassProvider>().subscribe(p, user);
    if (context.mounted) {
      showSnack(context, err ?? 'Welcome to ${p.name}!',
          icon: err == null ? Icons.check_circle_rounded : Icons.error_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final passes = context.watch<PassProvider>();
    final user = context.watch<AuthProvider>().currentUser;
    final plans = passes.plansFor(cafe.id, activeOnly: true);
    if (plans.isEmpty) return const SizedBox();
    final mySub = user == null ? null : passes.activeSub(user.id, cafe.id);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHeader('Monthly Coffee Passes', padding: EdgeInsets.fromLTRB(0, 24, 0, 6)),
      if (mySub != null)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.mintSoft, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            ProgressRing(
              progress: mySub.progress,
              color: AppColors.mint,
              size: 64,
              center: Text('${mySub.cupsLeft}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Your ${mySub.planName}', style: const TextStyle(fontWeight: FontWeight.w900)),
                Text('${mySub.cupsLeft} of ${mySub.cupsPerMonth} cups left · renews in ${mySub.daysLeft} days',
                    style: const TextStyle(color: AppColors.textMuted)),
              ]),
            ),
          ]),
        ),
      SizedBox(
        height: 170,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: plans.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) {
            final p = plans[i];
            final colors = AppColors.gradientFor(p.colorIndex + 1);
            return Container(
              width: 230,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.card_membership_rounded, color: Colors.white),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(p.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(p.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                const Spacer(),
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(Fmt.bhd(p.price),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                      Text('${p.cupsPerMonth} cups · ${p.pricePerCup.toStringAsFixed(3)}/cup',
                          style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                    ]),
                  ),
                  if (isCustomer && mySub == null)
                    FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: colors.first,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 12)),
                      onPressed: () => _subscribe(context, p),
                      child: const Text('Join'),
                    ),
                ]),
              ]),
            );
          },
        ),
      ),
    ]);
  }
}

class _MenuList extends StatelessWidget {
  final List<MenuItem> items;
  const _MenuList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(indent: 16, endIndent: 16),
          ListTile(
            leading: items[i].photo != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.memory(items[i].photo!, width: 44, height: 44, fit: BoxFit.cover))
                : Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: AppColors.latte, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.local_cafe_rounded, color: AppColors.coffee),
                  ),
            title: Row(children: [
              Flexible(child: Text(items[i].name, style: const TextStyle(fontWeight: FontWeight.w800))),
              if (items[i].signature) ...[
                const SizedBox(width: 6),
                const Icon(Icons.verified_rounded, size: 16, color: AppColors.caramel),
              ],
            ]),
            subtitle: Text('${items[i].category} · ${items[i].description}',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Text(items[i].price.toStringAsFixed(3), style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ]),
    );
  }
}

class _RatingBreakdown extends StatelessWidget {
  final RatingSummary rating;
  const _RatingBreakdown({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Column(children: [
            Text(rating.overall.toStringAsFixed(1),
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: AppColors.coffee)),
            RatingStars(rating.overall),
            const SizedBox(height: 4),
            Text('${rating.count} reviews', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ]),
          const SizedBox(width: 20),
          Expanded(
            child: Column(children: [
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    SizedBox(
                      width: 108,
                      child: Text(Review.attributes[i],
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
                    ),
                    Expanded(child: ScoreBar(value: rating.values[i] / 5, color: AppColors.caramel)),
                    const SizedBox(width: 8),
                    Text(rating.values[i].toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w800)),
                  ]),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// A review card with attribute scores, photos and owner reply.
class ReviewTile extends StatelessWidget {
  final Review review;
  final Widget? trailing;
  final String? cafeName;
  const ReviewTile({super.key, required this.review, this.trailing, this.cafeName});

  @override
  Widget build(BuildContext context) {
    final r = review;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            UserAvatar(
                initials: r.customerName.isEmpty ? '?' : r.customerName.split(' ').map((e) => e[0]).take(2).join(),
                radius: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cafeName ?? r.customerName, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(Fmt.relative(r.createdAt), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
            ),
            Pill(r.overall.toStringAsFixed(1), icon: Icons.star_rounded, color: AppColors.amber),
            ?trailing,
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < 4; i++)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(8)),
                child: Text('${Review.attributes[i]} ${r.scores[i]}/5',
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
              ),
          ]),
          if (r.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(r.comment, style: const TextStyle(height: 1.45)),
          ],
          if (r.photos.isNotEmpty) ...[
            const SizedBox(height: 10),
            PhotoStrip(photos: r.photos, heroPrefix: 'review-${r.id}', size: 80),
          ],
          if (r.ownerReply != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.latte.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.storefront_rounded, size: 14, color: AppColors.coffee),
                  SizedBox(width: 4),
                  Text('Reply from the cafe',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: AppColors.coffee)),
                ]),
                const SizedBox(height: 4),
                Text(r.ownerReply!),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}
