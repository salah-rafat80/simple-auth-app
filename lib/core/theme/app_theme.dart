import 'package:flutter/material.dart';

/// NEONPLAY neon theme: dark navy background, neon blue + pink accents.
/// Same design tokens as the NEONPLAY website
/// (assets/css/main.css in that project).
abstract final class AppColors {
  static const Color background = Color(0xFF05050A);
  static const Color card = Color(0xE6050A1A); // rgba(5,10,26,0.90)
  static const Color field = Color(0xD905050A); // rgba(5,5,10,0.85)
  static const Color text = Color(0xFFEEF4FF);
  static const Color muted = Color(0xFFA8C4E8);
  static const Color accent = Color(0xFF0096FF); // neon blue
  static const Color accent2 = Color(0xFFFF69B4); // neon pink
}

abstract final class AppTheme {
  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.accent,
      brightness: Brightness.dark,
    ).copyWith(primary: AppColors.accent, secondary: AppColors.accent2);

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w900,
        ),
        bodyLarge: TextStyle(color: AppColors.muted),
        bodyMedium: TextStyle(color: AppColors.text),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF0A1430),
        contentTextStyle: const TextStyle(color: AppColors.text),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppColors.accent, width: 1.5),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
