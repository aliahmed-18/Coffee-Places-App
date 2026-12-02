import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../providers/auth_provider.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_widgets.dart';

/// Edit personal details (both roles). Explorers also edit coffee
/// preferences.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _drink;
  late String _roast;
  late String _brew;
  Uint8List? _photo;

  @override
  void initState() {
    super.initState();
    final u = context.read<AuthProvider>().currentUser!;
    _name = TextEditingController(text: u.name);
    _phone = TextEditingController(text: u.phone);
    _email = TextEditingController(text: u.email);
    _drink = TextEditingController(text: u.favoriteDrink);
    _roast = CafeOptions.roasts.contains(u.preferredRoast) ? u.preferredRoast : CafeOptions.roasts[1];
    _brew = CafeOptions.brewStyles.contains(u.brewStyle) ? u.brewStyle : CafeOptions.brewStyles.first;
    _photo = u.photo;
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _drink]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final u = auth.currentUser!;
    u
      ..name = _name.text.trim()
      ..phone = _phone.text.trim()
      ..photo = _photo
      ..favoriteDrink = _drink.text.trim()
      ..preferredRoast = _roast
      ..brewStyle = _brew;
    await auth.saveUser(u);
    if (!mounted) return;
    showSnack(context, 'Profile updated');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = context.watch<AuthProvider>().isOwner;
    final initials = _name.text.isEmpty ? '?' : _name.text.trim().split(' ').map((e) => e.isEmpty ? '' : e[0]).take(2).join();
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 30), children: [
          Center(
            child: Stack(children: [
              Hero(tag: 'profile-photo', child: UserAvatar(photo: _photo, initials: initials.toUpperCase(), radius: 56)),
              Positioned(
                right: 0,
                bottom: 0,
                child: Material(
                  color: AppColors.coffee,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () async {
                      final b = await pickPhoto(context);
                      if (b != null) setState(() => _photo = b);
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          if (_photo != null)
            Center(
              child: TextButton(onPressed: () => setState(() => _photo = null), child: const Text('Remove photo')),
            ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _name,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_rounded)),
            validator: AuthService.validateName,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _email,
            readOnly: true,
            decoration: const InputDecoration(
                labelText: 'Email (login)', prefixIcon: Icon(Icons.alternate_email_rounded), suffixIcon: Icon(Icons.lock_rounded, size: 18)),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.phone_rounded)),
            validator: AuthService.validatePhone,
          ),
          if (!isOwner) ...[
            const SizedBox(height: 24),
            const Text('Coffee preferences', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 10),
            const Text('Preferred roast', style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final r in CafeOptions.roasts)
                ChoiceChip(
                  label: Text(r),
                  selected: _roast == r,
                  labelStyle: TextStyle(color: _roast == r ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
                  onSelected: (_) => setState(() => _roast = r),
                ),
            ]),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _brew,
              decoration: const InputDecoration(labelText: 'Brew style', prefixIcon: Icon(Icons.coffee_maker_rounded)),
              items: CafeOptions.brewStyles.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
              onChanged: (v) => setState(() => _brew = v ?? _brew),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _drink,
              decoration: const InputDecoration(labelText: 'Favourite drink', prefixIcon: Icon(Icons.favorite_rounded)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Tell us your favourite drink' : null,
            ),
          ],
          const SizedBox(height: 28),
          ElevatedButton(onPressed: _save, child: const Text('Save changes')),
        ]),
      ),
    );
  }
}
