import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../models/finance.dart';
import '../../models/review.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../providers/compare_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cafe_widgets.dart';
import '../../widgets/common.dart';

/// One row of the comparison matrix.
class _Metric {
  final String label;
  final IconData icon;
  final String Function(Cafe c, RatingSummary r) display;
  /// numeric value used to find the winner (null = not ranked)
  final double? Function(Cafe c, RatingSummary r)? score;
  final bool higherIsBetter;
  const _Metric(this.label, this.icon, this.display, {this.score, this.higherIsBetter = true});
}

class _Section {
  final String title;
  final IconData icon;
  final List<_Metric> metrics;
  const _Section(this.title, this.icon, this.metrics);
}

String _yesNo(bool v) => v ? 'Yes' : 'No';

final _sections = <_Section>[
  _Section('Drink Pricing (BHD)', Icons.payments_rounded, [
    _Metric('Spanish Latte', Icons.local_cafe_rounded, (c, _) => c.priceSpanishLatte.toStringAsFixed(3),
        score: (c, _) => c.priceSpanishLatte, higherIsBetter: false),
    _Metric('Espresso', Icons.coffee_rounded, (c, _) => c.priceEspresso.toStringAsFixed(3),
        score: (c, _) => c.priceEspresso, higherIsBetter: false),
    _Metric('V60 Pour-over', Icons.coffee_maker_rounded, (c, _) => c.priceV60.toStringAsFixed(3),
        score: (c, _) => c.priceV60, higherIsBetter: false),
    _Metric('Average price', Icons.functions_rounded, (c, _) => c.avgPrice.toStringAsFixed(3),
        score: (c, _) => c.avgPrice, higherIsBetter: false),
  ]),
  _Section('Work & Study', Icons.laptop_mac_rounded, [
    _Metric('Wi-Fi speed', Icons.wifi_rounded, (c, _) => '${c.wifiMbps} Mbps\n${c.wifiTier}',
        score: (c, _) => c.wifiMbps.toDouble()),
    _Metric('Wi-Fi rating', Icons.network_check_rounded, (c, _) => '${c.wifiRating.toStringAsFixed(1)} / 5',
        score: (c, _) => c.wifiRating),
    _Metric('Power outlets', Icons.power_rounded, (c, _) => c.outlets, score: (c, _) => c.outletScore.toDouble()),
    _Metric('Noise level', Icons.volume_down_rounded, (c, _) => c.noise, score: (c, _) => c.noiseScore.toDouble()),
    _Metric('Seating comfort', Icons.chair_rounded, (c, _) => '${c.seatingComfort} / 5',
        score: (c, _) => c.seatingComfort.toDouble()),
    _Metric('Study score', Icons.menu_book_rounded, (c, _) => '${c.studyScore}/100',
        score: (c, _) => c.studyScore.toDouble()),
  ]),
  _Section('Convenience', Icons.storefront_rounded, [
    _Metric('Parking', Icons.local_parking_rounded, (c, _) => _yesNo(c.parking), score: (c, _) => c.parking ? 1 : 0),
    _Metric('Outdoor seating', Icons.deck_rounded, (c, _) => _yesNo(c.outdoorSeating),
        score: (c, _) => c.outdoorSeating ? 1 : 0),
    _Metric('Hours today', Icons.schedule_rounded,
        (c, _) => c.todayHours.closed ? 'Closed' : Fmt.hoursRange(c.todayHours.open, c.todayHours.close),
        score: (c, _) => c.todayHours.closed ? 0 : c.todayHours.close - c.todayHours.open),
    _Metric('Open now', Icons.door_front_door_rounded, (c, _) => _yesNo(c.isOpenNow),
        score: (c, _) => c.isOpenNow ? 1 : 0),
    _Metric('Capacity', Icons.groups_rounded, (c, _) => '${c.capacity} seats', score: (c, _) => c.capacity.toDouble()),
  ]),
  _Section('Customer Ratings', Icons.star_rounded, [
    _Metric('Overall', Icons.star_rounded,
        (c, r) => r.count == 0 ? '–' : '${r.overall.toStringAsFixed(1)} (${r.count})',
        score: (c, r) => r.count == 0 ? null : r.overall),
    _Metric('Coffee quality', Icons.emoji_food_beverage_rounded,
        (c, r) => r.count == 0 ? '–' : r.coffeeQuality.toStringAsFixed(1),
        score: (c, r) => r.count == 0 ? null : r.coffeeQuality),
    _Metric('Wi-Fi reliability', Icons.wifi_tethering_rounded,
        (c, r) => r.count == 0 ? '–' : r.wifiReliability.toStringAsFixed(1),
        score: (c, r) => r.count == 0 ? null : r.wifiReliability),
    _Metric('Study vibe', Icons.self_improvement_rounded, (c, r) => r.count == 0 ? '–' : r.studyVibe.toStringAsFixed(1),
        score: (c, r) => r.count == 0 ? null : r.studyVibe),
    _Metric('Value for money', Icons.savings_rounded,
        (c, r) => r.count == 0 ? '–' : r.valueForMoney.toStringAsFixed(1),
        score: (c, r) => r.count == 0 ? null : r.valueForMoney),
  ]),
];

/// Side-by-side comparison matrix for 2–3 cafes.
class CompareScreen extends StatelessWidget {
  const CompareScreen({super.key});

  /// Indexes of the winning cafe(s) for a metric.
  static Set<int> _winners(_Metric m, List<Cafe> cafes, List<RatingSummary> ratings) {
    if (m.score == null) return {};
    final scores = [for (var i = 0; i < cafes.length; i++) m.score!(cafes[i], ratings[i])];
    final valid = scores.whereType<double>().toList();
    if (valid.length < 2) return {};
    final best = m.higherIsBetter
        ? valid.reduce((a, b) => a > b ? a : b)
        : valid.reduce((a, b) => a < b ? a : b);
    final worst = m.higherIsBetter
        ? valid.reduce((a, b) => a < b ? a : b)
        : valid.reduce((a, b) => a > b ? a : b);
    if (best == worst) return {}; // all equal – no winner
    return {for (var i = 0; i < scores.length; i++) if (scores[i] == best) i};
  }

  Future<void> _addCafe(BuildContext context) async {
    final compare = context.read<CompareProvider>();
    final all = context.read<CafeProvider>().cafes.where((c) => !compare.contains(c.id)).toList();
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (_, sc) => ListView(controller: sc, padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), children: [
          const Text('Add a cafe to compare', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          for (final c in all)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                tileColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                leading: SizedBox(
                    width: 48, child: CafeCover(cafe: c, height: 48, borderRadius: BorderRadius.circular(12))),
                title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${c.area} · ${Fmt.bhd(c.avgPrice)} · ${c.wifiMbps} Mbps'),
                trailing: const Icon(Icons.add_circle_rounded, color: AppColors.coffee),
                onTap: () => Navigator.pop(context, c.id),
              ),
            ),
        ]),
      ),
    );
    if (picked != null) compare.toggle(picked);
  }

  Future<void> _saveList(BuildContext context, List<String> ids) async {
    final controller = TextEditingController(text: 'Exam Study Spots');
    var icon = 0;
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Save comparison list'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'List name', hintText: 'e.g. Exam Study Spots'),
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 8, children: [
              for (var i = 0; i < SavedList.icons.length; i++)
                ChoiceChip(
                  label: Icon(SavedList.icons[i], size: 18, color: icon == i ? Colors.white : AppColors.coffee),
                  selected: icon == i,
                  showCheckmark: false,
                  onSelected: (_) => setS(() => icon = i),
                ),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (name == null || name.isEmpty || !context.mounted) return;
    final user = context.read<AuthProvider>().currentUser!;
    await context.read<CafeProvider>().saveList(SavedList(
          id: newId('sl'),
          customerId: user.id,
          name: name,
          cafeIds: ids,
          iconIndex: icon,
        ));
    if (context.mounted) showSnack(context, 'Saved "$name" to your lists');
  }

  @override
  Widget build(BuildContext context) {
    final compare = context.watch<CompareProvider>();
    final cafesP = context.watch<CafeProvider>();
    final cafes = compare.ids.map(cafesP.byId).whereType<Cafe>().toList();
    final ratings = cafes.map((c) => cafesP.ratingFor(c.id)).toList();

    // Winner tally across every ranked metric
    final wins = List<int>.filled(cafes.length, 0);
    for (final s in _sections) {
      for (final m in s.metrics) {
        for (final i in _winners(m, cafes, ratings)) {
          wins[i]++;
        }
      }
    }
    final maxWins = wins.isEmpty ? 0 : wins.reduce((a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare cafes'),
        actions: [
          IconButton(
            tooltip: 'Saved lists',
            icon: const Icon(Icons.bookmarks_rounded),
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.savedLists),
          ),
          if (cafes.length >= 2)
            IconButton(
              tooltip: 'Save as list',
              icon: const Icon(Icons.bookmark_add_rounded),
              onPressed: () => _saveList(context, compare.ids),
            ),
        ],
      ),
      body: cafes.isEmpty
          ? EmptyState(
              icon: Icons.compare_arrows_rounded,
              title: 'Nothing to compare yet',
              message: 'Add 2–3 cafes to see them side-by-side.',
              action: FilledButton.icon(
                onPressed: () => _addCafe(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add cafe'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
              children: [
                // ---------------------------------------------------- headers
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (var i = 0; i < cafes.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FadeSlideIn(
                          index: i,
                          child: _CafeHeader(
                            cafe: cafes[i],
                            wins: wins[i],
                            isWinner: cafes.length > 1 && wins[i] == maxWins && maxWins > 0,
                            onRemove: () => compare.toggle(cafes[i].id),
                          ),
                        ),
                      ),
                    ),
                  if (cafes.length < CompareProvider.maxCafes)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: GestureDetector(
                          onTap: () => _addCafe(context),
                          child: Container(
                            height: 168,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.caramel, width: 1.5),
                              color: AppColors.latte.withValues(alpha: 0.3),
                            ),
                            child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.add_circle_outline_rounded, color: AppColors.coffee, size: 32),
                              SizedBox(height: 6),
                              Text('Add cafe', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.coffee)),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ]),
                if (cafes.length < 2)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Text('Add at least one more cafe to highlight the winners.',
                        textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
                  ),
                const SizedBox(height: 8),
                // ---------------------------------------------------- sections
                for (var s = 0; s < _sections.length; s++)
                  FadeSlideIn(
                    index: s + 2,
                    child: _SectionCard(
                      section: _sections[s],
                      cafes: cafes,
                      ratings: ratings,
                      slots: cafes.length < CompareProvider.maxCafes ? cafes.length + 1 : cafes.length,
                    ),
                  ),
                const SizedBox(height: 8),
                Row(children: [
                  for (final c in cafes)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context)
                              .pushNamed(AppRoutes.bookingForm, arguments: BookingArgs(c.id)),
                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
                          child: const Text('Book', overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ),
                  if (cafes.length < CompareProvider.maxCafes) const Expanded(child: SizedBox()),
                ]),
              ],
            ),
    );
  }
}

class _CafeHeader extends StatelessWidget {
  final Cafe cafe;
  final int wins;
  final bool isWinner;
  final VoidCallback onRemove;
  const _CafeHeader({required this.cafe, required this.wins, required this.isWinner, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 168,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isWinner ? AppColors.mintSoft : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isWinner ? AppColors.mint : AppColors.divider, width: isWinner ? 2 : 1),
      ),
      child: Column(children: [
        Stack(children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pushNamed(AppRoutes.cafeDetails, arguments: cafe.id),
            child: CafeCover(cafe: cafe, height: 64, borderRadius: BorderRadius.circular(12)),
          ),
          Positioned(
            right: 2,
            top: 2,
            child: InkWell(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
              ),
            ),
          ),
          if (isWinner)
            const Positioned(left: 4, top: 4, child: Icon(Icons.emoji_events_rounded, color: AppColors.amber, size: 22)),
        ]),
        const SizedBox(height: 6),
        Text(cafe.name,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, height: 1.15)),
        const SizedBox(height: 2),
        Text(cafe.area, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        const Spacer(),
        Text('$wins wins',
            style: TextStyle(
                fontWeight: FontWeight.w900, fontSize: 12, color: isWinner ? AppColors.mint : AppColors.mocha)),
      ]),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final _Section section;
  final List<Cafe> cafes;
  final List<RatingSummary> ratings;
  final int slots;
  const _SectionCard({required this.section, required this.cafes, required this.ratings, required this.slots});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(section.icon, color: AppColors.coffee, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(section.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
            ]),
            const SizedBox(height: 6),
            for (final m in section.metrics) _row(m),
          ]),
        ),
      ),
    );
  }

  Widget _row(_Metric m) {
    final winners = CompareScreen._winners(m, cafes, ratings);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(m.icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 5),
          Expanded(
            child: Text(m.label,
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 5),
        Row(children: [
          for (var i = 0; i < slots; i++)
            Expanded(
              child: i >= cafes.length
                  ? const SizedBox()
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                        decoration: BoxDecoration(
                          color: winners.contains(i) ? AppColors.mintSoft : AppColors.cream,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: winners.contains(i) ? AppColors.mint : Colors.transparent),
                        ),
                        child: Column(children: [
                          Text(
                            m.display(cafes[i], ratings[i]),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: winners.contains(i) ? FontWeight.w900 : FontWeight.w600,
                              color: winners.contains(i) ? AppColors.mint : AppColors.textDark,
                              fontSize: 13,
                              height: 1.2,
                            ),
                          ),
                          if (winners.contains(i))
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Text('BEST',
                                  style: TextStyle(
                                      fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w900, color: AppColors.mint)),
                            ),
                        ]),
                      ),
                    ),
            ),
        ]),
      ]),
    );
  }
}
