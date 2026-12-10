import 'package:flutter/material.dart';

class AppColors {
  const AppColors._();

  static const ink = Color(0xFF1B2638);
  static const inkSoft = Color(0xFF2A3750);
  static const accent = Color(0xFF1F8A82);
  static const surface = Color(0xFFF4F6F8);
  static const card = Colors.white;
  static const border = Color(0xFFDDE3EA);
  static const muted = Color(0xFF6B778A);
  static const danger = Color(0xFFB3382C);
  static const success = Color(0xFF2E7D4F);
}

class AppTheme {
  const AppTheme._();

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        fontFamily: 'Segoe UI',
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.accent,
          surface: AppColors.surface,
        ),
        scaffoldBackgroundColor: AppColors.surface,
        cardTheme: const CardThemeData(
          color: AppColors.card,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            side: BorderSide(color: AppColors.border),
          ),
        ),
      );
}
