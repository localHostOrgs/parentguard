import 'package:flutter/material.dart';

/// Calm blue and teal palette from the proposal (section 3).
/// Every colour used in the app lives here so the whole look can change in one place.
class AppColors {
  AppColors._();

  static const Color blue = Color(0xFF1E6FD9);
  static const Color blueDark = Color(0xFF14509F);
  static const Color blueTint = Color(0xFFE6F0FC);
  static const Color blueBar = Color(0xFFBFD8F7);

  static const Color teal = Color(0xFF14B8A6);
  static const Color tealDark = Color(0xFF0A6E64);
  static const Color tealTint = Color(0xFFE3F6F3);

  static const Color background = Color(0xFFF2F8FB);
  static const Color card = Colors.white;
  static const Color ink = Color(0xFF12263A);
  static const Color muted = Color(0xFF5B7083);
  static const Color line = Color(0xFFDCE7EE);

  static const Color amber = Color(0xFF9A5B00);
  static const Color amberBar = Color(0xFFF59E0B);
  static const Color amberTint = Color(0xFFFEF3C7);

  static const Color danger = Color(0xFFC62F3B);
  static const Color dangerTint = Color(0xFFFDECEE);
}

class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.blue,
      secondary: AppColors.teal,
      surface: AppColors.background,
      onSurface: AppColors.ink,
      error: AppColors.danger,
    );

    final base = ThemeData(useMaterial3: true, colorScheme: scheme);

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          foregroundColor: AppColors.blueDark,
          side: const BorderSide(color: AppColors.line, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.blue, width: 2),
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.blueTint,
      ),
    );
  }
}
