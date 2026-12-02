import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/review.dart';
import '../../providers/cafe_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../shared/cafe_details_screen.dart';
import 'owner_shell.dart';

/// All reviews of the owner's cafe, with attribute averages and replies.
class OwnerReviewsScreen extends StatefulWidget {
  const OwnerReviewsScreen({super.key});

  @override
  State<OwnerReviewsScreen> createState() => _OwnerReviewsScreenState();
}

class _OwnerReviewsScreenState extends State<OwnerReviewsScreen> {
  int _minStars = 0;

  Future<void> _reply(Review r) async {
    final c = TextEditingController(text: r.ownerReply ?? '');
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reply to ${r.customerName}'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Thank you for visiting…'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Post reply')),
        ],
      ),
    );
    if (text == null || !mounted) return;
    r.ownerReply = text.isEmpty ? null : text;
    await context.read<CafeProvider>().saveReview(r);
    if (mounted) showSnack(context, 'Reply posted');
  }

  @override
  Widget build(BuildContext context) {
    final cafe = ownerCafe(context)!;
    final cp = context.watch<CafeProvider>();
    final rating = cp.ratingFor(cafe.id);
    final reviews = cp.reviewsFor(cafe.id).where((r) => r.overall >= _minStars).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Customer reviews')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 30), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Column(children: [
                Text(rating.count == 0 ? '–' : rating.overall.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: AppColors.coffee)),
                RatingStars(rating.overall),
                Text('${rating.count} reviews', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ]),
              const SizedBox(width: 18),
              Expanded(
                child: Column(children: [
                  for (var i = 0; i < 4; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [
                        SizedBox(
                          width: 100,
                          child: Text(Review.attributes[i],
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
                        ),
                        Expanded(child: ScoreBar(value: rating.values[i] / 5, color: AppColors.caramel)),
                        const SizedBox(width: 6),
                        Text(rating.values[i].toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w800)),
                      ]),
                    ),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(spacing: 8, children: [
          for (final s in [0, 3, 4])
            ChoiceChip(
              label: Text(s == 0 ? 'All' : '$s stars & up'),
              selected: _minStars == s,
              showCheckmark: false,
              labelStyle: TextStyle(color: _minStars == s ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
              onSelected: (_) => setState(() => _minStars = s),
            ),
        ]),
        const SizedBox(height: 12),
        if (reviews.isEmpty)
          const EmptyState(icon: Icons.rate_review_outlined, title: 'No reviews', message: 'Reviews from explorers appear here.'),
        for (var i = 0; i < reviews.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: FadeSlideIn(
              index: i,
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                ReviewTile(review: reviews[i]),
                TextButton.icon(
                  onPressed: () => _reply(reviews[i]),
                  icon: const Icon(Icons.reply_rounded, size: 18),
                  label: Text(reviews[i].ownerReply == null ? 'Reply' : 'Edit reply'),
                ),
              ]),
            ),
          ),
      ]),
    );
  }
}
