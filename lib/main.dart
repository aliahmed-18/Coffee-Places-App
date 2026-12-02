import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/booking_provider.dart';
import 'providers/cafe_provider.dart';
import 'providers/compare_provider.dart';
import 'providers/finance_provider.dart';
import 'providers/pass_provider.dart';
import 'routes.dart';
import 'services/db.dart';
import 'services/seed.dart';
import 'theme/app_theme.dart';

/// Coffee Places – ITCS444 course project
/// "Development of a Mobile App for Comparing Coffee Places &
///  Managing Cafe Experiences".
///
/// Architecture (as taught in the course):
///  • Hive local NoSQL database for persistence  (Slide 09)
///  • Provider / ChangeNotifier state management (Slide 11)
///  • Named routes with onGenerateRoute          (Slide 05)
///  • Form validation with TextFormField         (Slide 06)
///  • Implicit & explicit animations, Hero, PageRouteBuilder (Slide 12)
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Db.init();
  await Seed.runIfEmpty();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CafeProvider()),
        ChangeNotifierProvider(create: (_) => CompareProvider()),
        ChangeNotifierProvider(create: (_) => BookingProvider()),
        ChangeNotifierProvider(create: (_) => PassProvider()),
        ChangeNotifierProvider(create: (_) => FinanceProvider()),
      ],
      child: const CoffeePlacesApp(),
    ),
  );
}

class CoffeePlacesApp extends StatelessWidget {
  const CoffeePlacesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Coffee Places',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
