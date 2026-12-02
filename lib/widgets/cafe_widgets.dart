import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/cafe.dart';
import '../providers/auth_provider.dart';
import '../providers/cafe_provider.dart';
import '../providers/compare_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'common.dart';

/// Cafe cover: first uploaded interior photo, or a branded gradient.
class CafeCover extends StatelessWidget {
  final Cafe cafe;
  final double height;
  final BorderRadius borderRadius;
  final bool showIcon;
  const CafeCover({
    super.key,
    required this.cafe,
    this.height = 160,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.gradientFor(cafe.coverIndex);
    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: cafe.photos.isNotEmpty
            ? Image.memory(cafe.photos.first, fit: BoxFit.cover)
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(children: [
                  Positioned(
                    right: -18,
                    bottom: -26,
                    child: Icon(Icons.coffee_rounded,
                        size: height * 0.9, color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  Positioned(
                    left: -30,
                    top: -30,
                    child: Container(
                      width: height * 0.7,
                      height: height * 0.7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.07),
                      ),
                    ),
                  ),
                  if (showIcon)
                    Center(
                      child: Text(
                        cafe.name.isEmpty ? 'C' : cafe.name[0].toUpperCase(),
                        style: TextStyle(
                          fontSize: height * 0.34,
                          fontWeight: FontWeight.w900,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                ]),
              ),
      ),
    );
  }
}

/// Wi-Fi / outlets / noise row shown on cafe cards.
class CafeQuickStats extends StatelessWidget {
  final Cafe cafe;
  const CafeQuickStats({super.key, required this.cafe});

  @override
  Widget build(BuildContext context) {
    Widget stat(IconData i, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 15, color: AppColors.mocha),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
        ]);
    return Wrap(spacing: 12, runSpacing: 4, children: [
      stat(Icons.wifi_rounded, '${cafe.wifiMbps} Mbps'),
      stat(Icons.power_rounded, cafe.outlets),
      stat(Icons.volume_down_rounded, cafe.noise),
    ]);
  }
}

/// Big list card used in Explore / search results.
class CafeCard extends StatelessWidget {
  final Cafe cafe;
  final VoidCallback onTap;
  final bool showCompare;
  const CafeCard({super.key, required this.cafe, required this.onTap, this.showCompare = true});

  @override
  Widget build(BuildContext context) {
    final rating = context.watch<CafeProvider>().ratingFor(cafe.id);
    final compare = context.watch<CompareProvider>();
    final auth = context.watch<AuthProvider>();
    final selected = compare.contains(cafe.id);
    final fav = auth.isFavorite(cafe.id);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: selected ? AppColors.coffee : Colors.transparent, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.espresso.withValues(alpha: selected ? 0.16 : 0.06),
            blurRadius: selected ? 18 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: InkWell(
          onTap: onTap,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Hero(
                tag: 'cafe-cover-${cafe.id}',
                child: CafeCover(cafe: cafe, height: 150, borderRadius: BorderRadius.zero),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: Pill(cafe.isOpenNow ? 'Open now' : 'Closed',
                    icon: Icons.schedule_rounded,
                    color: cafe.isOpenNow ? AppColors.mint : AppColors.berry,
                    background: Colors.white),
              ),
              if (!auth.isOwner)
                Positioned(
                  right: 8,
                  top: 8,
                  child: _RoundIcon(
                    icon: fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: fav ? AppColors.berry : AppColors.textDark,
                    onTap: () => context.read<AuthProvider>().toggleFavorite(cafe.id),
                  ),
                ),
              Positioned(
                right: 12,
                bottom: 12,
                child: Pill(Fmt.bhd(cafe.avgPrice), icon: Icons.payments_rounded, solid: true, color: AppColors.espresso),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(cafe.name,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Row(children: [
                      const Icon(Icons.place_rounded, size: 15, color: AppColors.caramel),
                      const SizedBox(width: 3),
                      Text(cafe.area, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 10),
                      const Icon(Icons.star_rounded, size: 16, color: AppColors.amber),
                      const SizedBox(width: 2),
                      Text(
                        rating.count == 0 ? 'New' : '${rating.overall.toStringAsFixed(1)} (${rating.count})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    CafeQuickStats(cafe: cafe),
                  ]),
                ),
                if (showCompare && !auth.isOwner)
                  _CompareToggle(
                    selected: selected,
                    onTap: () {
                      final ok = context.read<CompareProvider>().toggle(cafe.id);
                      if (!ok) {
                        showSnack(context, 'You can compare up to 3 cafes',
                            icon: Icons.info_rounded);
                      }
                    },
                  ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _RoundIcon({required this.icon, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: Icon(icon, key: ValueKey(icon), color: color, size: 20),
          ),
        ),
      ),
    );
  }
}

class _CompareToggle extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  const _CompareToggle({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.coffee : AppColors.cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? AppColors.coffee : AppColors.latte),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(selected ? Icons.check_rounded : Icons.compare_arrows_rounded,
              size: 20, color: selected ? Colors.white : AppColors.coffee),
          const SizedBox(height: 2),
          Text(selected ? 'Added' : 'Compare',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.coffee)),
        ]),
      ),
    );
  }
}

/// Compact horizontal card for "Featured" carousels.
class CafeMiniCard extends StatelessWidget {
  final Cafe cafe;
  final VoidCallback onTap;
  final double width;
  const CafeMiniCard({super.key, required this.cafe, required this.onTap, this.width = 230});

  @override
  Widget build(BuildContext context) {
    final rating = context.watch<CafeProvider>().ratingFor(cafe.id);
    return SizedBox(
      width: width,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(children: [
          Hero(
            tag: 'cafe-cover-mini-${cafe.id}',
            child: CafeCover(cafe: cafe, height: 230, showIcon: false, borderRadius: BorderRadius.circular(24)),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withValues(alpha: 0.65)],
                  stops: const [0.35, 1],
                ),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Pill(rating.count == 0 ? 'New' : rating.overall.toStringAsFixed(1), icon: Icons.star_rounded,
                color: AppColors.textDark, background: Colors.white),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(cafe.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, height: 1.15)),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.place_rounded, size: 14, color: AppColors.latte),
                const SizedBox(width: 3),
                Text(cafe.area, style: const TextStyle(color: AppColors.latte, fontWeight: FontWeight.w600)),
                const Spacer(),
                const Icon(Icons.wifi_rounded, size: 14, color: AppColors.latte),
                const SizedBox(width: 3),
                Text('${cafe.wifiMbps}', style: const TextStyle(color: AppColors.latte, fontWeight: FontWeight.w600)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
