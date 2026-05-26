import 'package:flutter/material.dart';

/// Brand and semantic colors aligned with the design reference (#4B68FF accent).
class AppColors {
  AppColors._();

  /// Primary accent aligned with the reference home UI (#3D5AFE).
  static const Color accentBlue = Color(0xFF3D5AFE);
  static const Color discountYellow = Color(0xFFFFD600);
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSecondaryText = Color(0xFF666666);
  static const Color lightDivider = Color(0xFFE8E8E8);
  static const Color danger = Color(0xFFFF5C5C);

  static const Color darkBackground = Color(0xFF121212);
  static const Color darkSurface = Color(0xFF1C1C1E);
  static const Color darkPrimaryText = Color(0xFFFFFFFF);
  static const Color darkSecondaryText = Color(0xFFBBBBBB);
}

ThemeData buildLightTheme() {
  const seed = AppColors.accentBlue;
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.light,
      primary: AppColors.accentBlue,
    ),
    scaffoldBackgroundColor: AppColors.lightBackground,
    dividerColor: AppColors.lightDivider,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: true,
      backgroundColor: AppColors.lightBackground,
      foregroundColor: Colors.black,
      titleTextStyle: TextStyle(
        color: Colors.black,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 0),
    ),
  );
}

ThemeData buildDarkTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.accentBlue,
      brightness: Brightness.dark,
      surface: AppColors.darkSurface,
    ),
    scaffoldBackgroundColor: AppColors.darkBackground,
    dividerColor: Colors.white12,
    appBarTheme: const AppBarTheme(
      elevation: 0,
      centerTitle: true,
      backgroundColor: AppColors.darkBackground,
      foregroundColor: AppColors.darkPrimaryText,
      titleTextStyle: TextStyle(
        color: AppColors.darkPrimaryText,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
