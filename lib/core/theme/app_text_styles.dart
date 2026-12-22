import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Text styles from the Figma design. Inter is bundled in assets/fonts.
///
/// Only the styles used so far are defined here; the rest are added together
/// with the screens that use them so each one is checked against Figma.
abstract final class AppTextStyles {
  static const String fontFamily = 'Inter';

  /// Splash wordmark: Inter Bold 46 / 54.
  static const TextStyle splashTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 46,
    fontWeight: FontWeight.w700,
    height: 54 / 46,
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
}