import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/theme/theme.dart';

void main() {
  group('Design System', () {
    test('preserves approved Figma Page 1 colors', () {
      expect(AppColors.background, const Color(0xFFFFFAF1));
      expect(AppColors.surface, const Color(0xFFFFFEFB));
      expect(AppColors.border, const Color(0xFFE8DDCA));
      expect(AppColors.inputBorder, const Color(0xFFC7B9A2));
      expect(AppColors.textPrimary, const Color(0xFF293820));
      expect(AppColors.textMuted, const Color(0xFF625B4D));
      expect(AppColors.darkGreen, const Color(0xFF394D2E));
      expect(AppColors.accentBrown, const Color(0xFF834314));
      expect(AppColors.primaryButton, const Color(0xFFF9B880));
      expect(AppColors.secondarySurface, const Color(0xFFE7EDD9));
      expect(AppColors.cream, const Color(0xFFFFF0CF));
      expect(AppColors.peachTint, const Color(0xFFFFE7D5));
      expect(AppColors.navActive, const Color(0xFFD9E5C6));
    });

    test('uses Inter font family across AppTextStyles and AppTheme', () {
      expect(AppTextStyles.fontFamily, 'Inter');
      expect(AppTextStyles.h1.fontFamily, 'Inter');
      expect(AppTextStyles.bodyMedium.fontFamily, 'Inter');
      expect(AppTextStyles.button.fontFamily, 'Inter');

      final theme = AppTheme.light;
      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, AppColors.background);
      expect(theme.colorScheme.primary, AppColors.darkGreen);
      expect(theme.colorScheme.secondary, AppColors.primaryButton);
      expect(theme.colorScheme.surface, AppColors.surface);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'Inter');
    });

    test('spacing and radii tokens follow consistent scales', () {
      expect(AppSpacing.screenHorizontal, 20);
      expect(AppSpacing.buttonHeight, 52);
      expect(AppSpacing.bottomNavHeight, 68);
      expect(AppRadii.md, 12);
      expect(AppRadii.lg, 16);
      expect(AppRadii.pill, 999);
    });
  });
}
