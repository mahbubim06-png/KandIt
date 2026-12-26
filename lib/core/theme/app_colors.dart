import 'package:flutter/material.dart';

/// Color tokens for KandIt.
///
/// The core palette comes from the KandIt Figma design (Page 1), extended with
/// semantic status and interaction tokens that harmonize with the warm cream
/// and forest-green palette.
abstract final class AppColors {
  // Core Figma tokens (Page 1)
  static const Color background = Color(0xFFFFFAF1);
  static const Color surface = Color(0xFFFFFEFB);
  static const Color border = Color(0xFFE8DDCA);
  static const Color inputBorder = Color(0xFFC7B9A2);
  static const Color textPrimary = Color(0xFF293820);
  static const Color textMuted = Color(0xFF625B4D);
  static const Color darkGreen = Color(0xFF394D2E);
  static const Color accentBrown = Color(0xFF834314);
  static const Color primaryButton = Color(0xFFF9B880);
  static const Color secondarySurface = Color(0xFFE7EDD9);
  static const Color cream = Color(0xFFFFF0CF);
  static const Color peachTint = Color(0xFFFFE7D5);
  static const Color navActive = Color(0xFFD9E5C6);

  // Semantic & state tokens harmonized with the warm palette
  static const Color error = Color(0xFFB33A2B);
  static const Color errorTint = Color(0xFFFDECE8);
  static const Color errorBorder = Color(0xFFE7B8B0);

  static const Color success = darkGreen;
  static const Color successTint = secondarySurface;
  static const Color successBorder = navActive;

  static const Color warning = accentBrown;
  static const Color warningTint = peachTint;
  static const Color warningBorder = Color(0xFFF2C8A8);

  static const Color info = darkGreen;
  static const Color infoTint = cream;
  static const Color infoBorder = border;

  // Interactive / utility tones
  static const Color disabledSurface = Color(0xFFF2ECE0);
  static const Color disabledText = Color(0xFF9C9383);
  static const Color shimmerBase = Color(0xFFF3EBDC);
  static const Color shimmerHighlight = Color(0xFFFFF8EC);
  static const Color scrim = Color(0x66293820);
}
