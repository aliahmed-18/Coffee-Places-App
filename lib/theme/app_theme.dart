import 'package:flutter/material.dart';

/// Coffee Places colour palette & typography.
/// A warm "coffee house" palette: espresso browns, caramel accents
/// and a soft cream background, with a mint accent for "best value" highlights.
class AppColors {
  static const espresso = Color(0xFF2B1A12);
  static const coffee = Color(0xFF6F4E37);
  static const mocha = Color(0xFF8B5E3C);
  static const caramel = Color(0xFFC8925A);
  static const latte = Color(0xFFE8D5C0);
  static const cream = Color(0xFFFAF6F1);
  static const foam = Color(0xFFFFFFFF);
  static const mint = Color(0xFF2E9E78);
  static const mintSoft = Color(0xFFDDF3EA);
  static const berry = Color(0xFFC0392B);
  static const amber = Color(0xFFE0A100);
  static const sky = Color(0xFF3D7DCA);
  static const textDark = Color(0xFF241812);
  static const textMuted = Color(0xFF8A7B70);
  static const divider = Color(0xFFEDE3D8);

  /// Gradients used as cafe "cover" art when no photo is uploaded.
  static const List<List<Color>> coverGradients = [
    [Color(0xFF6F4E37), Color(0xFFC8925A)],
    [Color(0xFF2B1A12), Color(0xFF8B5E3C)],
    [Color(0xFF355C4B), Color(0xFF8CC0A2)],
    [Color(0xFF7A3E2E), Color(0xFFE2A46B)],
    [Color(0xFF3B3B58), Color(0xFFA78BBA)],
    [Color(0xFF1F4E5F), Color(0xFF6FB3B8)],
    [Color(0xFF5C3D2E), Color(0xFFD9B08C)],
    [Color(0xFF4A2C2A), Color(0xFFB86F52)],
  ];

  static List<Color> gradientFor(int index) =>
      coverGradients[index.abs() % coverGradients.length];
}

class AppTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.coffee,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.coffee,
      onPrimary: Colors.white,
      secondary: AppColors.caramel,
      onSecondary: Colors.white,
      tertiary: AppColors.mint,
      surface: AppColors.foam,
      onSurface: AppColors.textDark,
      error: AppColors.berry,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.cream,
      fontFamily: 'Roboto',
    );

    return base.copyWith(
      textTheme: base.textTheme
          .copyWith(
            headlineLarge: const TextStyle(
                fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.5),
            headlineMedium: const TextStyle(
                fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
            headlineSmall:
                const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            titleLarge:
                const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            titleMedium:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            bodyMedium: const TextStyle(fontSize: 14, height: 1.4),
            labelLarge:
                const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          )
          .apply(
              fontFamily: 'Roboto',
              bodyColor: AppColors.textDark,
              displayColor: AppColors.textDark),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.cream,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          color: AppColors.textDark,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.foam,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.divider),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.foam,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.coffee, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.berry),
        ),
        labelStyle: const TextStyle(color: AppColors.textMuted),
        prefixIconColor: AppColors.mocha,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.coffee,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16)),
          textStyle:
              const TextStyle(fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.coffee,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          textStyle:
              const TextStyle(fontFamily: 'Roboto', fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.coffee,
          minimumSize: const Size(64, 48),
          side: const BorderSide(color: AppColors.latte, width: 1.4),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14)),
          textStyle:
              const TextStyle(fontFamily: 'Roboto', fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.foam,
        selectedColor: AppColors.coffee,
        secondarySelectedColor: AppColors.coffee,
        labelStyle: const TextStyle(
            fontFamily: 'Roboto',
            color: AppColors.textDark, fontWeight: FontWeight.w600),
        secondaryLabelStyle: const TextStyle(fontFamily: 'Roboto', color: Colors.white),
        side: const BorderSide(color: AppColors.divider),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        checkmarkColor: Colors.white,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.foam,
        indicatorColor: AppColors.latte,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
            color: selected ? AppColors.coffee : AppColors.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
              color: selected ? AppColors.coffee : AppColors.textMuted);
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.espresso,
        contentTextStyle: const TextStyle(fontFamily: 'Roboto', color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.divider, space: 1),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.coffee,
        foregroundColor: Colors.white,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.cream,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      }),
    );
  }
}
