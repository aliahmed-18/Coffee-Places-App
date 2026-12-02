import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';

/// Animated splash (explicit animation with AnimationController – Slide 12).
/// Routes the user to the right dashboard based on the saved session & role.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  late final Animation<Offset> _textSlide;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
    _scale = Tween(begin: 0.4, end: 1.0)
        .animate(CurvedAnimation(parent: _c, curve: const Interval(0, 0.6, curve: Curves.elasticOut)));
    _fade = CurvedAnimation(parent: _c, curve: const Interval(0.35, 0.8, curve: Curves.easeOut));
    _textSlide = Tween(begin: const Offset(0, 0.6), end: Offset.zero)
        .animate(CurvedAnimation(parent: _c, curve: const Interval(0.35, 0.85, curve: Curves.easeOutCubic)));
    _c.forward().whenComplete(_go);
  }

  void _go() {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final route = !auth.isLoggedIn
        ? AppRoutes.login
        : auth.isOwner
            ? AppRoutes.ownerHome
            : AppRoutes.customerHome;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.espresso, AppColors.coffee],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          ScaleTransition(
            scale: _scale,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(36),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 12)),
                ],
              ),
              child: const Icon(Icons.coffee_rounded, size: 64, color: AppColors.coffee),
            ),
          ),
          const SizedBox(height: 28),
          SlideTransition(
            position: _textSlide,
            child: FadeTransition(
              opacity: _fade,
              child: const Column(children: [
                Text('Coffee Places',
                    style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                SizedBox(height: 6),
                Text('Compare Coffee Places · Manage Cafes',
                    style: TextStyle(color: AppColors.latte, fontSize: 13, letterSpacing: 1, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
