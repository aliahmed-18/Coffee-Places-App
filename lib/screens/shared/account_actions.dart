import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/compare_provider.dart';
import '../../routes.dart';
import '../../services/auth_service.dart';
import '../../services/db.dart';
import '../../services/seed.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

/// Change password · reset demo data · sign out (both roles).
class AccountActions extends StatelessWidget {
  const AccountActions({super.key});

  Future<void> _changePassword(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final oldPw = TextEditingController();
    final newPw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change password'),
        content: Form(
          key: formKey,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
              controller: oldPw,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
              validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: newPw,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New password'),
              validator: AuthService.validatePassword,
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final err = await context.read<AuthProvider>().changePassword(oldPw.text, newPw.text);
    if (context.mounted) {
      showSnack(context, err ?? 'Password updated',
          icon: err == null ? Icons.check_circle_rounded : Icons.error_rounded,
          color: err == null ? null : AppColors.berry);
    }
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await confirmDialog(context, title: 'Sign out?', message: 'You can sign back in anytime.', confirm: 'Sign out');
    if (!ok || !context.mounted) return;
    context.read<CompareProvider>().clear();
    await context.read<AuthProvider>().logout();
    if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  Future<void> _reset(BuildContext context) async {
    final ok = await confirmDialog(context,
        title: 'Reset demo data?',
        message: 'All local data (accounts, bookings, reviews, photos) will be replaced with the original demo data.',
        confirm: 'Reset',
        danger: true);
    if (!ok || !context.mounted) return;
    context.read<CompareProvider>().clear();
    await context.read<AuthProvider>().logout();
    await Db.clearAll();
    await Seed.run();
    if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(children: [
        ListTile(
          leading: const Icon(Icons.lock_reset_rounded, color: AppColors.coffee),
          title: const Text('Change password', style: TextStyle(fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _changePassword(context),
        ),
        const Divider(indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.restart_alt_rounded, color: AppColors.coffee),
          title: const Text('Reset demo data', style: TextStyle(fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => _reset(context),
        ),
        const Divider(indent: 16, endIndent: 16),
        ListTile(
          leading: const Icon(Icons.logout_rounded, color: AppColors.berry),
          title: const Text('Sign out', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.berry)),
          onTap: () => _logout(context),
        ),
      ]),
    );
  }
}
