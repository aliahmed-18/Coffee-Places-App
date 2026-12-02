import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../providers/pass_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_widgets.dart';
import '../shared/account_actions.dart';

/// Customer profile: picture, contact info, coffee preferences,
/// favourite drink photos and activity stats.
class CustomerProfileScreen extends StatelessWidget {
  const CustomerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    if (user == null) return const SizedBox();
    final reviews = context.watch<CafeProvider>().reviewsBy(user.id).length;
    final passes = context.watch<PassProvider>().subsForCustomer(user.id).where((s) => s.isActive).length;
    final bookings = context.watch<BookingProvider>().forCustomer(user.id).length;

    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 110), children: [
        Row(children: [
          Expanded(child: Text('Profile', style: Theme.of(context).textTheme.headlineMedium)),
          IconButton.filledTonal(
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.editProfile),
            icon: const Icon(Icons.edit_rounded),
          ),
        ]),
        const SizedBox(height: 16),
        FadeSlideIn(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [AppColors.espresso, AppColors.coffee]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(children: [
              Hero(
                tag: 'profile-photo',
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(color: AppColors.caramel, shape: BoxShape.circle),
                  child: UserAvatar(photo: user.photo, initials: user.initials, radius: 38),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(user.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  const Pill('Coffee Explorer', icon: Icons.explore_rounded, color: AppColors.espresso, background: AppColors.caramel),
                  const SizedBox(height: 8),
                  Text(user.email, style: const TextStyle(color: AppColors.latte)),
                  Text(user.phone, style: const TextStyle(color: AppColors.latte)),
                ]),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _MiniStat('Sessions', user.completedSessions, Icons.check_circle_rounded)),
          const SizedBox(width: 8),
          Expanded(child: _MiniStat('Bookings', bookings, Icons.event_seat_rounded)),
          const SizedBox(width: 8),
          Expanded(child: _MiniStat('Passes', passes, Icons.card_membership_rounded)),
          const SizedBox(width: 8),
          Expanded(child: _MiniStat('Reviews', reviews, Icons.star_rounded)),
        ]),
        const SectionHeader('Coffee preferences', padding: EdgeInsets.fromLTRB(0, 24, 0, 10)),
        Card(
          child: Column(children: [
            ListTile(
              leading: const Icon(Icons.local_fire_department_rounded, color: AppColors.caramel),
              title: const Text('Preferred roast'),
              trailing: Text(user.preferredRoast, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.coffee_maker_rounded, color: AppColors.caramel),
              title: const Text('Brew style'),
              trailing: Text(user.brewStyle, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.favorite_rounded, color: AppColors.caramel),
              title: const Text('Favourite drink'),
              trailing: Text(user.favoriteDrink, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
        const SectionHeader('Favourite drink photos', padding: EdgeInsets.fromLTRB(0, 24, 0, 10)),
        PhotoStrip(
          photos: user.favoriteDrinkPhotos,
          heroPrefix: 'fav-drink',
          size: 110,
          addLabel: 'Add drink',
          onAdd: () async {
            final b = await pickPhoto(context);
            if (b == null || !context.mounted) return;
            user.favoriteDrinkPhotos.add(b);
            await context.read<AuthProvider>().saveUser(user);
          },
          onRemove: (i) async {
            user.favoriteDrinkPhotos.removeAt(i);
            await context.read<AuthProvider>().saveUser(user);
          },
        ),
        const SizedBox(height: 24),
        const AccountActions(),
      ]),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  const _MiniStat(this.label, this.value, this.icon);

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(children: [
          Icon(icon, color: AppColors.caramel, size: 22),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 800),
            builder: (_, v, _) => Text('${v.round()}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          ),
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ]),
      ),
    );
  }
}
