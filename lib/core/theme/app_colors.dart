import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color background = Color(0xFF10171D);
  static const Color surface = Color(0xFF18212A);
  static const Color surfaceElevated = Color(0xFF222D37);
  static const Color divider = Color(0xFF303D47);
  static const Color primary = Color(0xFF5BC8E5);
  static const Color primaryDark = Color(0xFF268CA8);
  static const Color primaryLight = Color(0xFF9AE2F1);
  static const Color textPrimary = Color(0xFFF4F8FA);
  static const Color textSecondary = Color(0xFFA9B5BD);
  static const Color textTertiary = Color(0xFF798791);
  static const Color textDisabled = Color(0xFF52616B);
  static const Color error = Color(0xFFFF667A);
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color accentViolet = Color(0xFF79B7D0);
  static const Color accentRed = Color(0xFFFF6687);
  static const Color accentGreen = Color(0xFF66C9D9);
  static const Color accentBlue = Color(0xFF5BC8E5);
  static const Color overlayLight = Color(0x0AFFFFFF);
  static const Color overlayDark = Color(0x80000000);
}

extension AppThemeColors on BuildContext {
  Color get appBackground => Theme.of(this).scaffoldBackgroundColor;
  Color get appSurface => Theme.of(this).colorScheme.surface;
  Color get appSurfaceElevated =>
      Theme.of(this).colorScheme.surfaceContainerHighest;
  Color get appDivider => Theme.of(this).dividerColor;
  Color get appTextPrimary => Theme.of(this).colorScheme.onSurface;
  Color get appTextSecondary => Theme.of(this).colorScheme.onSurfaceVariant;
  Color get appTextTertiary => Theme.of(this).brightness == Brightness.dark
      ? AppColors.textTertiary
      : const Color(0xFF71818A);
}
