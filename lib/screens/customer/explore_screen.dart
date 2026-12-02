import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../providers/cafe_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cafe_widgets.dart';
import '../../widgets/common.dart';

/// Smart search & multi-parameter filtering (area, price range, Wi-Fi,
/// study-friendliness, outlets, noise, open now/late, parking, outdoor).
/// Used by explorers (tab) and by owners/baristas (standalone route).
class ExploreScreen extends StatefulWidget {
  final bool standalone;
  const ExploreScreen({super.key, this.standalone = false});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = context.read<CafeProvider>().filter.query;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _update(void Function(CafeFilter f) change) {
    final p = context.read<CafeProvider>();
    final f = p.filter.copy();
    change(f);
    p.updateFilter(f);
  }

  Future<void> _openFilters() async {
    final p = context.read<CafeProvider>();
    final result = await showModalBottomSheet<CafeFilter>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(initial: p.filter.copy()),
    );
    if (result != null) p.updateFilter(result);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CafeProvider>();
    final f = provider.filter;
    final results = provider.search();

    final body = SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(children: [
            if (widget.standalone)
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
            Expanded(child: Text('Explore cafes', style: Theme.of(context).textTheme.headlineMedium)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (v) => _update((f) => f.query = v),
                decoration: InputDecoration(
                  hintText: 'Name, area or vibe…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _search.clear();
                            _update((f) => f.query = '');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Badge(
              isLabelVisible: f.activeCount > 0,
              label: Text('${f.activeCount}'),
              backgroundColor: AppColors.caramel,
              child: Material(
                color: AppColors.coffee,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _openFilters,
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Icon(Icons.tune_rounded, color: Colors.white),
                  ),
                ),
              ),
            ),
          ]),
        ),
        // Quick toggles
        SizedBox(
          height: 56,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            scrollDirection: Axis.horizontal,
            children: [
              _quick('Study-friendly', Icons.menu_book_rounded, f.studyFriendly, (v) => _update((f) => f.studyFriendly = v)),
              _quick('Open now', Icons.schedule_rounded, f.openNow, (v) => _update((f) => f.openNow = v)),
              _quick('Fast Wi-Fi', Icons.wifi_rounded, f.minWifi >= 75, (v) => _update((f) => f.minWifi = v ? 75 : 0)),
              _quick('Plenty of outlets', Icons.power_rounded, f.outletsOnly, (v) => _update((f) => f.outletsOnly = v)),
              _quick('Under BHD 2', Icons.savings_rounded, f.priceRange.end <= 2,
                  (v) => _update((f) => f.priceRange = RangeValues(0, v ? 2 : CafeFilter.maxPrice))),
              _quick('Quiet', Icons.volume_off_rounded, f.quietOnly, (v) => _update((f) => f.quietOnly = v)),
              _quick('Open late', Icons.nightlight_round, f.openLate, (v) => _update((f) => f.openLate = v)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
          child: Row(children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text('${results.length} cafes found',
                  key: ValueKey(results.length), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            if (f.activeCount > 0)
              TextButton(
                onPressed: () => context.read<CafeProvider>().resetFilter(),
                child: const Text('Clear filters'),
              ),
            const Spacer(),
            Flexible(
              child: PopupMenuButton<String>(
                initialValue: f.sort,
                onSelected: (v) => _update((f) => f.sort = v),
                itemBuilder: (_) => CafeFilter.sorts.map((s) => PopupMenuItem(value: s, child: Text(s))).toList(),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.sort_rounded, size: 18, color: AppColors.coffee),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(f.sort,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.coffee)),
                  ),
                ]),
              ),
            ),
          ]),
        ),
        Expanded(
          child: results.isEmpty
              ? EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No cafes match',
                  message: 'Try removing a filter or searching another area.',
                  action: OutlinedButton(
                    onPressed: () => context.read<CafeProvider>().resetFilter(),
                    child: const Text('Reset filters'),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => FadeSlideIn(
                    key: ValueKey(results[i].id),
                    index: i,
                    child: CafeCard(
                      cafe: results[i],
                      showCompare: !widget.standalone,
                      onTap: () => Navigator.of(context).pushNamed(AppRoutes.cafeDetails, arguments: results[i].id),
                    ),
                  ),
                ),
        ),
      ]),
    );
    return widget.standalone ? Scaffold(body: body) : body;
  }

  Widget _quick(String label, IconData icon, bool selected, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: selected,
        showCheckmark: false,
        avatar: Icon(icon, size: 16, color: selected ? Colors.white : AppColors.coffee),
        label: Text(label),
        labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
        onSelected: onChanged,
      ),
    );
  }
}

/// Full filter panel in a bottom sheet.
class _FilterSheet extends StatefulWidget {
  final CafeFilter initial;
  const _FilterSheet({required this.initial});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late CafeFilter f = widget.initial;

  @override
  Widget build(BuildContext context) {
    final preview = context.read<CafeProvider>().search(f).length;
    Widget title(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 8),
          child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        );
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (_, controller) => Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            const Expanded(child: Text('Filters', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900))),
            TextButton(
              onPressed: () => setState(() => f = CafeFilter(query: f.query, sort: f.sort)),
              child: const Text('Reset'),
            ),
          ]),
        ),
        Expanded(
          child: ListView(controller: controller, padding: const EdgeInsets.symmetric(horizontal: 20), children: [
            title('Area'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final a in CafeOptions.areas)
                FilterChip(
                  label: Text(a),
                  selected: f.areas.contains(a),
                  labelStyle: TextStyle(
                      color: f.areas.contains(a) ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
                  onSelected: (v) => setState(() => v ? f.areas.add(a) : f.areas.remove(a)),
                ),
            ]),
            title('Average drink price'),
            Row(children: [
              Text(Fmt.bhd(f.priceRange.start), style: const TextStyle(fontWeight: FontWeight.w700)),
              const Spacer(),
              Text(Fmt.bhd(f.priceRange.end), style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
            RangeSlider(
              values: f.priceRange,
              min: 0,
              max: CafeFilter.maxPrice,
              divisions: 14,
              labels: RangeLabels(f.priceRange.start.toStringAsFixed(2), f.priceRange.end.toStringAsFixed(2)),
              onChanged: (v) => setState(() => f.priceRange = v),
            ),
            title('Minimum Wi-Fi speed: ${f.minWifi == 0 ? 'Any' : '${f.minWifi} Mbps'}'),
            Slider(
              value: f.minWifi.toDouble(),
              min: 0,
              max: 150,
              divisions: 6,
              label: '${f.minWifi} Mbps',
              onChanged: (v) => setState(() => f.minWifi = v.round()),
            ),
            title('Study & comfort'),
            _switch('Study-friendly (score ≥ 65)', Icons.menu_book_rounded, f.studyFriendly,
                (v) => setState(() => f.studyFriendly = v)),
            _switch('Plenty of power outlets', Icons.power_rounded, f.outletsOnly,
                (v) => setState(() => f.outletsOnly = v)),
            _switch('Quiet atmosphere', Icons.volume_off_rounded, f.quietOnly, (v) => setState(() => f.quietOnly = v)),
            title('Convenience'),
            _switch('Open now', Icons.schedule_rounded, f.openNow, (v) => setState(() => f.openNow = v)),
            _switch('Open late (after midnight)', Icons.nightlight_round, f.openLate,
                (v) => setState(() => f.openLate = v)),
            _switch('Parking available', Icons.local_parking_rounded, f.parking, (v) => setState(() => f.parking = v)),
            _switch('Outdoor seating', Icons.deck_rounded, f.outdoor, (v) => setState(() => f.outdoor = v)),
            title('Category'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final t in CafeOptions.tags)
                ChoiceChip(
                  label: Text(t),
                  selected: f.tag == t,
                  labelStyle: TextStyle(color: f.tag == t ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
                  onSelected: (v) => setState(() => f.tag = v ? t : null),
                ),
            ]),
            const SizedBox(height: 24),
          ]),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, f),
                child: Text('Show $preview cafes'),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _switch(String label, IconData icon, bool value, ValueChanged<bool> onChanged) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: Icon(icon, color: AppColors.mocha),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        value: value,
        onChanged: onChanged,
      );
}
