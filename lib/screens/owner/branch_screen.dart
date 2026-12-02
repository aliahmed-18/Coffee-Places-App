import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cafe_widgets.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_widgets.dart';
import '../shared/account_actions.dart';
import 'owner_shell.dart';

/// Branch profile overview for the owner + personal account section.
class BranchScreen extends StatelessWidget {
  const BranchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cafe = ownerCafe(context)!;
    final user = context.watch<AuthProvider>().currentUser!;
    final rating = context.watch<CafeProvider>().ratingFor(cafe.id);

    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 40), children: [
        Row(children: [
          Expanded(child: Text('My branch', style: Theme.of(context).textTheme.headlineMedium)),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.editBranch),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: const Text('Edit'),
          ),
        ]),
        const SizedBox(height: 14),
        FadeSlideIn(
          child: Stack(children: [
            Hero(tag: 'cafe-cover-${cafe.id}', child: CafeCover(cafe: cafe, height: 180)),
            Positioned(
              left: 16,
              bottom: 16,
              right: 16,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(cafe.name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            shadows: [Shadow(blurRadius: 8, color: Colors.black54)])),
                    Text('${cafe.area} · ${cafe.capacity} seats',
                        style: const TextStyle(color: Colors.white, shadows: [Shadow(blurRadius: 8, color: Colors.black54)])),
                  ]),
                ),
                Pill(rating.count == 0 ? 'New' : rating.overall.toStringAsFixed(1), icon: Icons.star_rounded,
                    color: AppColors.textDark, background: Colors.white),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.cafeDetails, arguments: cafe.id),
          icon: const Icon(Icons.visibility_rounded),
          label: const Text('Preview as customer'),
        ),
        const SectionHeader('Interior & menu photos', padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
        PhotoStrip(
          photos: cafe.photos,
          heroPrefix: 'branch-${cafe.id}',
          size: 110,
          onAdd: () async {
            final b = await pickPhoto(context);
            if (b == null || !context.mounted) return;
            cafe.photos.add(b);
            await context.read<CafeProvider>().saveCafe(cafe);
          },
          onRemove: (i) async {
            cafe.photos.removeAt(i);
            await context.read<CafeProvider>().saveCafe(cafe);
          },
        ),
        const SectionHeader('Specs & amenities', padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
        Card(
          child: Column(children: [
            _row(Icons.wifi_rounded, 'Wi-Fi', '${cafe.wifiMbps} Mbps · ${cafe.wifiTier}'),
            _row(Icons.power_rounded, 'Power outlets', cafe.outlets),
            _row(Icons.volume_down_rounded, 'Noise level', cafe.noise),
            _row(Icons.chair_rounded, 'Seating comfort', '${cafe.seatingComfort}/5'),
            _row(Icons.table_restaurant_rounded, 'Tables / capacity', '${cafe.tables} / ${cafe.capacity}'),
            _row(Icons.local_parking_rounded, 'Parking', cafe.parking ? 'Yes' : 'No'),
            _row(Icons.deck_rounded, 'Outdoor seating', cafe.outdoorSeating ? 'Yes' : 'No'),
            _row(Icons.payments_rounded, 'Average drink price', Fmt.bhd(cafe.avgPrice)),
            _row(Icons.schedule_rounded, 'Today',
                cafe.todayHours.closed ? 'Closed' : Fmt.hoursRange(cafe.todayHours.open, cafe.todayHours.close)),
            _row(Icons.menu_book_rounded, 'Study score', '${cafe.studyScore}/100', last: true),
          ]),
        ),
        const SectionHeader('Account', padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: Hero(tag: 'profile-photo', child: UserAvatar(photo: user.photo, initials: user.initials, radius: 26)),
            title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.w900)),
            subtitle: Text('Cafe Owner / Barista\n${user.email} · ${user.phone}'),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(Icons.edit_rounded),
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.editProfile),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const AccountActions(),
      ]),
    );
  }

  Widget _row(IconData i, String l, String v, {bool last = false}) => Column(children: [
        ListTile(
          dense: true,
          leading: Icon(i, color: AppColors.caramel),
          title: Text(l, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: Text(v, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        if (!last) const Divider(indent: 16, endIndent: 16),
      ]);
}
