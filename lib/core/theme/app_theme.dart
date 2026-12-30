import 'package:flutter/material.dart';

/// Premium network-operations theme: deep slate-navy background,
/// teal primary accent and cyan secondary. Calm, professional,
/// built for a network device tracker — not a game UI.
abstract final class AppColors {
  static const Color background = Color(0xFF071018);
  static const Color card = Color(0xE60D1B26);
  static const Color field = Color(0xD90A1620);
  static const Color text = Color(0xFFE6F2F5);
  static const Color muted = Color(0xFF8FB3C2);
  static const Color accent = Color(0xFF14B8A6); // teal
  static const Color accent2 = Color(0xFF22D3EE); // cyan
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
        backgroundColor: const Color(0xFF0D2231),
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
