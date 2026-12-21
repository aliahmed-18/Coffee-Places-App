import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../routes.dart';
import '../../services/auth_service.dart';
import '../../services/seed.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final err = await auth.login(_email.text, _password.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = err;
    });
    if (err == null) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        auth.isOwner ? AppRoutes.ownerHome : AppRoutes.customerHome,
        (_) => false,
      );
    }
  }

  void _fillDemo(String email) {
    setState(() {
      _email.text = email;
      _password.text = Seed.demoPassword;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const AuthHeader(
                title: 'Welcome back',
                subtitle: 'Sign in to discover, compare and book\nthe best coffee spots in Bahrain.',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    FadeSlideIn(
                      index: 1,
                      child: TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.alternate_email_rounded),
                        ),
                        validator: AuthService.validateEmail,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeSlideIn(
                      index: 2,
                      child: TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_rounded),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'Please enter your password' : null,
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      child: _error == null
                          ? const SizedBox(height: 0)
                          : Padding(
                              padding: const EdgeInsets.only(top: 14),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.berry.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(children: [
                                  const Icon(Icons.error_outline_rounded, color: AppColors.berry),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(_error!,
                                          style: const TextStyle(color: AppColors.berry, fontWeight: FontWeight.w600))),
                                ]),
                              ),
                            ),
                    ),
                    const SizedBox(height: 22),
                    FadeSlideIn(
                      index: 3,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _submit,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: _loading
                              ? const SizedBox(
                                  key: ValueKey('l'),
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                              : const Text('Sign in', key: ValueKey('t')),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeSlideIn(
                      index: 4,
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Text('New here?', style: TextStyle(color: AppColors.textMuted)),
                        TextButton(
                          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.signup),
                          child: const Text('Create an account', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    FadeSlideIn(
                      index: 5,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.latte.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Row(children: [
                            Icon(Icons.bolt_rounded, color: AppColors.coffee, size: 18),
                            SizedBox(width: 6),
                            Text('Quick demo login', style: TextStyle(fontWeight: FontWeight.w800)),
                          ]),
                          const SizedBox(height: 10),
                          Row(children: [
                            Expanded(
                              child: _DemoButton(
                                icon: Icons.explore_rounded,
                                label: 'Coffee Explorer',
                                onTap: () => _fillDemo(Seed.customerEmail),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _DemoButton(
                                icon: Icons.storefront_rounded,
                                label: 'Cafe Owner',
                                onTap: () => _fillDemo(Seed.ownerEmail),
                              ),
                            ),
                          ]),
                        ]),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _DemoButton({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 18, color: AppColors.coffee),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.coffee)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Curved gradient header shared by login & sign-up.
class AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const AuthHeader({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 70, 28, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.espresso, AppColors.coffee],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Hero(
          tag: 'app-logo',
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(20)),
            child: const Icon(Icons.coffee_rounded, color: AppColors.coffee, size: 36),
          ),
        ),
        const SizedBox(height: 22),
        FadeSlideIn(
          child: Text(title,
              style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(height: 6),
        FadeSlideIn(
          index: 1,
          child: Text(subtitle, style: const TextStyle(color: AppColors.latte, fontSize: 15, height: 1.4)),
        ),
      ]),
    );
  }
}

