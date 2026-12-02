import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/review.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cafe_widgets.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_widgets.dart';

/// Attribute-based rating (Coffee Quality, Wi-Fi Reliability, Study Vibe,
/// Value for Money) with a comment and drink / cafe photos.
/// If the user already reviewed this cafe, the review is edited.
class WriteReviewScreen extends StatefulWidget {
  final String cafeId;
  const WriteReviewScreen({super.key, required this.cafeId});

  @override
  State<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends State<WriteReviewScreen> {
  final _formKey = GlobalKey<FormState>();
  final _comment = TextEditingController();
  final List<int> _scores = [0, 0, 0, 0];
  final List<Uint8List> _photos = [];
  Review? _existing;

  static const _icons = [
    Icons.emoji_food_beverage_rounded,
    Icons.wifi_rounded,
    Icons.self_improvement_rounded,
    Icons.savings_rounded,
  ];
  static const _hints = ['Taste, freshness, latte art', 'Speed & stability', 'Quiet, comfy, focused?', 'Worth the price?'];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().currentUser!;
    _existing = context
        .read<CafeProvider>()
        .reviewsFor(widget.cafeId)
        .where((r) => r.customerId == user.id)
        .firstOrNull;
    if (_existing != null) {
      final e = _existing!;
      _scores.setAll(0, e.scores);
      _comment.text = e.comment;
      _photos.addAll(e.photos);
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_scores.contains(0)) {
      showSnack(context, 'Please rate all four attributes', icon: Icons.info_rounded);
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().currentUser!;
    final r = Review(
      id: _existing?.id ?? newId('rv'),
      cafeId: widget.cafeId,
      customerId: user.id,
      customerName: user.name,
      coffeeQuality: _scores[0],
      wifiReliability: _scores[1],
      studyVibe: _scores[2],
      valueForMoney: _scores[3],
      comment: _comment.text.trim(),
      photos: _photos,
      ownerReply: _existing?.ownerReply,
      createdAt: _existing?.createdAt,
    );
    await context.read<CafeProvider>().saveReview(r);
    if (!mounted) return;
    showSnack(context, 'Thanks! Your review is live and ratings updated.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cafe = context.watch<CafeProvider>().byId(widget.cafeId);
    if (cafe == null) return const Scaffold();
    final avg = _scores.contains(0) ? 0.0 : _scores.reduce((a, b) => a + b) / 4;

    return Scaffold(
      appBar: AppBar(title: Text(_existing == null ? 'Write a review' : 'Edit your review')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 30), children: [
          Row(children: [
            SizedBox(width: 56, child: CafeCover(cafe: cafe, height: 56, borderRadius: BorderRadius.circular(14))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cafe.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                Text(cafe.area, style: const TextStyle(color: AppColors.textMuted)),
              ]),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Pill(avg == 0 ? '–' : avg.toStringAsFixed(1), icon: Icons.star_rounded,
                  key: ValueKey(avg), color: AppColors.amber),
            ),
          ]),
          const SizedBox(height: 18),
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FadeSlideIn(
                index: i,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(color: AppColors.latte, borderRadius: BorderRadius.circular(12)),
                        child: Icon(_icons[i], color: AppColors.coffee),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(Review.attributes[i], style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(_hints[i], style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                        ]),
                      ),
                      StarInput(value: _scores[i], size: 28, onChanged: (v) => setState(() => _scores[i] = v)),
                    ]),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _comment,
            maxLines: 4,
            maxLength: 400,
            decoration: const InputDecoration(
              labelText: 'Your experience',
              hintText: 'What did you order? How was the vibe for studying?',
              alignLabelWithHint: true,
            ),
            validator: (v) => (v == null || v.trim().length < 10) ? 'Write at least 10 characters' : null,
          ),
          const SizedBox(height: 8),
          const Text('Drink & cafe photos', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          PhotoStrip(
            photos: _photos,
            heroPrefix: 'new-review',
            onAdd: _photos.length >= 6
                ? null
                : () async {
                    final b = await pickPhoto(context);
                    if (b != null) setState(() => _photos.add(b));
                  },
            onRemove: (i) => setState(() => _photos.removeAt(i)),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.send_rounded),
            label: Text(_existing == null ? 'Post review' : 'Update review'),
          ),
        ]),
      ),
    );
  }
}
