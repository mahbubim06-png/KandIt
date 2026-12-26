import 'package:flutter/widgets.dart';

/// Spacing and layout dimension tokens for KandIt.
///
/// Built on a 4px grid matching the Figma screen frame metrics
/// (20px horizontal screen padding, 12px top, 28px bottom).
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double base = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;
  static const double xxxl = 32;
  static const double section = 40;

  // Screen & component layout metrics
  static const double screenHorizontal = lg;
  static const double screenTop = md;
  static const double screenBottom = xxl;
  static const double minTouchTarget = 48;
  static const double buttonHeight = 52;
  static const double buttonCompactHeight = 40;
  static const double chipHeight = 36;
  static const double bottomNavHeight = 68;
  static const double appBarHeight = 60;

  static const EdgeInsets screenPadding = EdgeInsets.fromLTRB(
    screenHorizontal,
    screenTop,
    screenHorizontal,
    screenBottom,
  );

  static const EdgeInsets pageHorizontal = EdgeInsets.symmetric(
    horizontal: screenHorizontal,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(base);
  static const EdgeInsets compactCardPadding = EdgeInsets.all(md);
}
