import 'package:flutter/material.dart';

/// Central brand palette for My Doctor. Keep all app colours here so screens stay
/// visually consistent and accessible when the identity changes.
class AppColors {
  AppColors._();

  static const mint = Color(0xFFB7FBED);
  static const pink = Color(0xFFFACBEF);
  static const surface = Color(0xFFFFFFFF);
  static const background = Color(0xFFF7FFFC);
  static const ink = Color(0xFF243B3A);
  static const muted = Color(0xFF718583);
  static const action = Color(0xFF238778);
  static const line = Color(0xFFDCEFEA);
  static const danger = Color(0xFFC62828);
  static const success = Color(0xFF21865D);

  // Compatibility aliases used by existing widgets; they now point to the
  // new My Doctor identity instead of the previous burgundy theme.
  static const primary = action;
  static const primaryDark = ink;
  static const plum = ink;
  static const rose = Color(0xFFCB8ABF);
  static const blush = Color(0xFFFFE9FA);
  static const blue = action;
  static const palePink = Color(0xFFFFF1FC);
  static const peach = Color(0xFFEAFBF6);
  static const gold = Color(0xFFB77A21);
  static const mintDark = Color(0xFF176A60);
  static const successSoft = Color(0xFFE8F7EF);
  static const dangerSoft = Color(0xFFFFEEEE);

  static const brandGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [pink, Color(0xFFFCEFF9), background, mint],
    stops: [0, .32, .68, 1],
  );
}

class AppTheme {
  AppTheme._();

  static ThemeData build() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.action,
      primary: AppColors.action,
      onPrimary: Colors.white,
      secondary: AppColors.rose,
      onSecondary: AppColors.ink,
      surface: AppColors.surface,
      error: AppColors.danger,
      onError: Colors.white,
      brightness: Brightness.light,
    );
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: AppColors.line),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Cairo',
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.ink,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Cairo',
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: outline,
        enabledBorder: outline,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.action, width: 1.7),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.7),
        ),
        labelStyle: const TextStyle(color: AppColors.muted),
        hintStyle: const TextStyle(color: AppColors.muted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.action,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
          textStyle: const TextStyle(
            fontFamily: 'Cairo',
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.action,
          side: const BorderSide(color: AppColors.line),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(fontFamily: 'Cairo', color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        selectedColor: AppColors.mint,
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        labelStyle: const TextStyle(fontFamily: 'Cairo', color: AppColors.ink),
      ),
    );
  }
}
