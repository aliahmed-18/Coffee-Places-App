import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/cafe.dart';
import '../../providers/auth_provider.dart';
import '../../routes.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _cafeName = TextEditingController();
  UserRole _role = UserRole.customer;
  String _area = CafeOptions.areas.first;
  bool _obscure = true;
  bool _agree = false;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _confirm, _cafeName]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agree) {
      showSnack(context, 'Please accept the terms to continue', icon: Icons.info_rounded);
      return;
    }
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final err = await auth.signUp(
      name: _name.text,
      email: _email.text,
      phone: _phone.text,
      password: _password.text,
      role: _role,
      cafeName: _cafeName.text,
      area: _area,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      showSnack(context, err, icon: Icons.error_rounded, color: AppColors.berry);
      return;
    }
    showSnack(context, 'Welcome to Coffee Places, ${_name.text.split(' ').first}!');
    Navigator.of(context).pushNamedAndRemoveUntil(
      _role == UserRole.owner ? AppRoutes.ownerHome : AppRoutes.customerHome,
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strength = AuthService.strength(_password.text);
    const strengthLabels = ['Too weak', 'Weak', 'Okay', 'Good', 'Strong'];
    const strengthColors = [AppColors.berry, AppColors.berry, AppColors.amber, AppColors.mint, AppColors.mint];

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Stack(children: [
            ListView(padding: EdgeInsets.zero, children: [
              const AuthHeader(
                title: 'Create account',
                subtitle: 'Join as a Coffee Explorer or manage\nyour cafe as an Owner / Barista.',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Text('I am a…', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                        child: _RoleCard(
                          icon: Icons.explore_rounded,
                          title: 'Coffee Explorer',
                          subtitle: 'Compare, book & rate cafes',
                          selected: _role == UserRole.customer,
                          onTap: () => setState(() => _role = UserRole.customer),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _RoleCard(
                          icon: Icons.storefront_rounded,
                          title: 'Cafe Owner',
                          subtitle: 'Manage passes, bookings & earnings',
                          selected: _role == UserRole.owner,
                          onTap: () => setState(() => _role = UserRole.owner),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_rounded)),
                      validator: AuthService.validateName,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.alternate_email_rounded)),
                      validator: AuthService.validateEmail,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                          labelText: 'Phone', hintText: '+973 3xxx xxxx', prefixIcon: Icon(Icons.phone_rounded)),
                      validator: AuthService.validatePhone,
                    ),
                    // Owner-only fields animate in/out
                    AnimatedSize(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      child: _role != UserRole.owner
                          ? const SizedBox(width: double.infinity)
                          : Column(children: [
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _cafeName,
                                decoration: const InputDecoration(
                                    labelText: 'Cafe / branch name', prefixIcon: Icon(Icons.local_cafe_rounded)),
                                validator: (v) => _role == UserRole.owner && (v == null || v.trim().length < 3)
                                    ? 'Enter your cafe name'
                                    : null,
                              ),
                              const SizedBox(height: 14),
                              DropdownButtonFormField<String>(
                                initialValue: _area,
                                decoration: const InputDecoration(
                                    labelText: 'Neighbourhood / area', prefixIcon: Icon(Icons.place_rounded)),
                                items: CafeOptions.areas
                                    .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                                    .toList(),
                                onChanged: (v) => setState(() => _area = v ?? _area),
                              ),
                            ]),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      validator: AuthService.validatePassword,
                    ),
                    if (_password.text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(child: ScoreBar(value: (strength + 1) / 5, color: strengthColors[strength], height: 6)),
                        const SizedBox(width: 10),
                        Text(strengthLabels[strength],
                            style: TextStyle(
                                color: strengthColors[strength], fontWeight: FontWeight.w700, fontSize: 12)),
                      ]),
                    ],
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _confirm,
                      obscureText: _obscure,
                      decoration: const InputDecoration(
                          labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_outline_rounded)),
                      validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      value: _agree,
                      onChanged: (v) => setState(() => _agree = v ?? false),
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('I agree to the terms & privacy policy', style: TextStyle(fontSize: 14)),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : Text(_role == UserRole.owner ? 'Create owner account' : 'Create explorer account'),
                    ),
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      const Text('Already have an account?', style: TextStyle(color: AppColors.textMuted)),
                      TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Sign in', style: TextStyle(fontWeight: FontWeight.w800))),
                    ]),
                  ]),
                ),
              ),
            ]),
            Positioned(
              top: 12,
              left: 8,
              child: SafeArea(
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  const _RoleCard(
      {required this.icon, required this.title, required this.subtitle, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.coffee : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.coffee : AppColors.divider, width: 1.5),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.coffee.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 6))]
              : [],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: selected ? Colors.white : AppColors.coffee, size: 26),
            const Spacer(),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: selected ? 1 : 0,
              child: const Icon(Icons.check_circle_rounded, color: AppColors.caramel, size: 20),
            ),
          ]),
          const SizedBox(height: 10),
          Text(title,
              style: TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 15, color: selected ? Colors.white : AppColors.textDark)),
          const SizedBox(height: 4),
          Text(subtitle,
              style: TextStyle(fontSize: 12, color: selected ? AppColors.latte : AppColors.textMuted, height: 1.3)),
        ]),
      ),
    );
  }
}
