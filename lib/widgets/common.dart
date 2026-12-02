import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Fades + slides a child in when it first appears.
/// Pass an increasing [index] to stagger items in a list (Slide 12 –
/// TweenAnimationBuilder / implicit animations).
class FadeSlideIn extends StatelessWidget {
  final Widget child;
  final int index;
  final double offsetY;
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.offsetY = 24});

  @override
  Widget build(BuildContext context) {
    final delay = (index.clamp(0, 10)) * 0.06;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + (delay * 1000).round()),
      curve: Interval(delay / (0.45 + delay), 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, (1 - t) * offsetY), child: child),
      ),
      child: child,
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final EdgeInsets padding;
  const SectionHeader(this.title,
      {super.key, this.action, this.onAction, this.padding = const EdgeInsets.fromLTRB(20, 24, 12, 10)});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 18),
              ]),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: FadeSlideIn(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(color: AppColors.latte, shape: BoxShape.circle),
              child: Icon(icon, size: 40, color: AppColors.coffee),
            ),
            const SizedBox(height: 18),
            Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ]),
        ),
      ),
    );
  }
}

/// Small rounded label, e.g. "Quiet", "Open now".
class Pill extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color color;
  final Color? background;
  final bool solid;
  const Pill(this.text,
      {super.key, this.icon, this.color = AppColors.coffee, this.background, this.solid = false});

  @override
  Widget build(BuildContext context) {
    final bg = solid ? color : (background ?? color.withValues(alpha: 0.12));
    final fg = solid ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: fg), const SizedBox(width: 4)],
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class RatingStars extends StatelessWidget {
  final double value;
  final double size;
  final Color color;
  const RatingStars(this.value, {super.key, this.size = 16, this.color = AppColors.amber});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final fill = (value - i).clamp(0.0, 1.0);
        return Icon(
          fill >= 0.75
              ? Icons.star_rounded
              : fill >= 0.25
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
          size: size,
          color: color,
        );
      }),
    );
  }
}

/// Tappable 1-5 star input with a little bounce animation.
class StarInput extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final double size;
  const StarInput({super.key, required this.value, required this.onChanged, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final on = i < value;
        return GestureDetector(
          onTap: () => onChanged(i + 1),
          child: AnimatedScale(
            scale: on ? 1.0 : 0.85,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(on ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: size, color: on ? AppColors.amber : AppColors.latte),
            ),
          ),
        );
      }),
    );
  }
}

class UserAvatar extends StatelessWidget {
  final Uint8List? photo;
  final String initials;
  final double radius;
  const UserAvatar({super.key, this.photo, required this.initials, this.radius = 24});

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.latte,
      backgroundImage: photo == null ? null : MemoryImage(photo!),
      child: photo == null
          ? Text(initials,
              style: TextStyle(
                  color: AppColors.coffee, fontWeight: FontWeight.w800, fontSize: radius * 0.7))
          : null,
    );
  }
}

/// Summary tile used on dashboards. The number counts up when shown.
class StatCard extends StatelessWidget {
  final String label;
  final num value;
  final String Function(num v)? format;
  final IconData icon;
  final Color color;
  final String? caption;
  final VoidCallback? onTap;
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color = AppColors.coffee,
    this.format,
    this.caption,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value.toDouble()),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Text(
                format != null ? format!(v) : v.round().toString(),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            if (caption != null) ...[
              const SizedBox(height: 4),
              Text(caption!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// Animated ring used for the monthly cup counter and profile status.
class ProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double stroke;
  final Color color;
  final Widget? center;
  const ProgressRing(
      {super.key,
      required this.progress,
      this.size = 72,
      this.stroke = 8,
      this.color = AppColors.coffee,
      this.center});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: progress.clamp(0, 1)),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: v,
              strokeWidth: stroke,
              backgroundColor: color.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation(color),
              strokeCap: StrokeCap.round,
            ),
          ),
          ?center,
        ]),
      ),
    );
  }
}

/// Horizontal score bar (used in comparison & rating breakdowns).
class ScoreBar extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  final double height;
  const ScoreBar({super.key, required this.value, this.color = AppColors.coffee, this.height = 8});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Stack(children: [
        Container(height: height, color: color.withValues(alpha: 0.12)),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1)),
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => FractionallySizedBox(
            widthFactor: v,
            child: Container(height: height, color: color),
          ),
        ),
      ]),
    );
  }
}

void showSnack(BuildContext context, String msg, {IconData icon = Icons.check_circle_rounded, Color? color}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(icon, color: color ?? AppColors.caramel, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(msg)),
      ]),
      duration: const Duration(seconds: 2),
    ));
}

Future<bool> confirmDialog(BuildContext context,
    {required String title, required String message, String confirm = 'Confirm', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: AppColors.berry) : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return r ?? false;
}
