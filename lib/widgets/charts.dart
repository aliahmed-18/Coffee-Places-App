import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class BarGroup {
  final String label;
  final List<double> values;
  const BarGroup(this.label, this.values);
}

/// Grouped bar chart built only from Flutter widgets (no chart package).
/// Bars grow from zero using TweenAnimationBuilder; tapping a group
/// highlights it and shows its values.
class AnimatedBarChart extends StatefulWidget {
  final List<BarGroup> groups;
  final List<Color> colors;
  final List<String> legend;
  final double height;
  final String Function(double) format;

  const AnimatedBarChart({
    super.key,
    required this.groups,
    required this.colors,
    required this.legend,
    this.height = 200,
    this.format = Fmt.bhdShort,
  });

  @override
  State<AnimatedBarChart> createState() => _AnimatedBarChartState();
}

class _AnimatedBarChartState extends State<AnimatedBarChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final maxV = widget.groups
        .expand((g) => g.values)
        .fold<double>(0, (m, v) => v > m ? v : m);
    final top = maxV <= 0 ? 1.0 : maxV * 1.15;
    final sel = _selected ?? widget.groups.length - 1;
    final selGroup = widget.groups.isEmpty ? null : widget.groups[sel];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Legend + selected values
      Wrap(spacing: 14, runSpacing: 6, children: [
        for (var i = 0; i < widget.legend.length; i++)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: widget.colors[i], borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 6),
            Text(
              selGroup == null
                  ? widget.legend[i]
                  : '${widget.legend[i]}: ${widget.format(selGroup.values[i])}',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.textMuted),
            ),
          ]),
      ]),
      const SizedBox(height: 14),
      SizedBox(
        height: widget.height,
        child: Stack(children: [
          // grid lines
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              4,
              (i) => Row(children: [
                SizedBox(
                  width: 44,
                  child: Text(widget.format(top * (3 - i) / 3),
                      style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                ),
                Expanded(child: Container(height: 1, color: AppColors.divider)),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 48, top: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var g = 0; g < widget.groups.length; g++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selected = g),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: g == sel ? 1 : 0.55,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (var v = 0; v < widget.groups[g].values.length; v++)
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: widget.groups[g].values[v] / top),
                                duration: Duration(milliseconds: 700 + g * 80),
                                curve: Curves.easeOutCubic,
                                builder: (_, t, _) => Container(
                                  width: 12,
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  height: (widget.height - 6) * t.clamp(0, 1),
                                  decoration: BoxDecoration(
                                    color: widget.colors[v],
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ]),
      ),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.only(left: 48),
        child: Row(children: [
          for (var g = 0; g < widget.groups.length; g++)
            Expanded(
              child: Text(
                widget.groups[g].label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: g == sel ? FontWeight.w800 : FontWeight.w600,
                  color: g == sel ? AppColors.coffee : AppColors.textMuted,
                ),
              ),
            ),
        ]),
      ),
    ]);
  }
}

/// Simple line of mini bars, e.g. revenue trend inside a card.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double height;
  const Sparkline({super.key, required this.values, this.color = AppColors.mint, this.height = 36});

  @override
  Widget build(BuildContext context) {
    final maxV = values.fold<double>(0, (m, v) => v > m ? v : m);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: maxV == 0 ? 0 : values[i] / maxV),
                duration: Duration(milliseconds: 600 + i * 60),
                curve: Curves.easeOutCubic,
                builder: (_, t, _) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  height: height * t,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: i == values.length - 1 ? 1 : 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
