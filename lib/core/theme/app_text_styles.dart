import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Typography scale for KandIt using the bundled Inter font family
/// (Regular 400, Medium 500, SemiBold 600, Bold 700).
abstract final class AppTextStyles {
  static const String fontFamily = 'Inter';

  /// Splash wordmark: Inter Bold 46 / 54.
  static const TextStyle splashTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 46,
    fontWeight: FontWeight.w700,
    height: 54 / 46,
    letterSpacing: -0.5,
    color: AppColors.textPrimary,
  );

  /// Splash tagline: Inter Medium 15 / 22.
  static const TextStyle splashTagline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 22 / 15,
    color: AppColors.textMuted,
  );

  /// Page display headline: Inter Bold 28 / 34.
  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 34 / 28,
    letterSpacing: -0.3,
    color: AppColors.textPrimary,
  );

  /// Screen title / H1: Inter Bold 24 / 30.
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 30 / 24,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );

  /// Section title / H2: Inter SemiBold 20 / 26.
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 26 / 20,
    letterSpacing: -0.1,
    color: AppColors.textPrimary,
  );

  /// Card or header title / H3: Inter SemiBold 18 / 24.
  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 24 / 18,
    color: AppColors.textPrimary,
  );

  /// Emphasized list or subtitle: Inter SemiBold 16 / 22.
  static const TextStyle titleSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 22 / 16,
    color: AppColors.textPrimary,
  );

  /// Primary body copy: Inter Regular 16 / 24.
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 24 / 16,
    color: AppColors.textPrimary,
  );

  /// Default body copy: Inter Regular 14 / 20.
  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
    color: AppColors.textPrimary,
  );

  /// Secondary body / muted copy: Inter Regular 12 / 18.
  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 18 / 12,
    color: AppColors.textMuted,
  );

  /// Button & prominent CTA label: Inter SemiBold 15 / 20.
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 20 / 15,
    color: AppColors.textPrimary,
  );

  /// Field label & medium control text: Inter Medium 14 / 20.
  static const TextStyle labelLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 20 / 14,
    color: AppColors.textPrimary,
  );

  /// Chip & badge label: Inter Medium 13 / 18.
  static const TextStyle labelMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 18 / 13,
    color: AppColors.textPrimary,
  );

  /// Caption / nav label: Inter Medium 11 / 16.
  static const TextStyle labelSmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 16 / 11,
    color: AppColors.textMuted,
  );

  /// Material 3 [TextTheme] wired to the Inter hierarchy.
  static TextTheme get textTheme => const TextTheme(
        displayLarge: splashTitle,
        displayMedium: display,
        headlineLarge: h1,
        headlineMedium: h2,
        headlineSmall: h3,
        titleLarge: h2,
        titleMedium: h3,
        titleSmall: titleSmall,
        bodyLarge: bodyLarge,
        bodyMedium: bodyMedium,
        bodySmall: bodySmall,
        labelLarge: labelLarge,
        labelMedium: labelMedium,
        labelSmall: labelSmall,
      );
}
