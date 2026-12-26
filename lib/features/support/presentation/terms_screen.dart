import 'package:flutter/material.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';

/// Terms & Conditions screen matching KandIt's warm editorial design system.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const List<({String title, String body})> _sections = [
    (
      title: '1. Community Purpose',
      body:
          'KandIt helps community members report lost items, log found items, and verify ownership safely. By creating an account, you agree to provide accurate, truthful descriptions and act in good faith.',
    ),
    (
      title: '2. Honest Reporting & Claims',
      body:
          'Do not submit false claims, misleading item photos, or impersonate another person. Claim verification details are reviewed by the original reporter before any handoff is agreed upon.',
    ),
    (
      title: '3. Safe Handoffs',
      body:
          'KandIt facilitates discovery and verification, not physical custody. Always meet in well-lit public or campus desk locations when returning or collecting items.',
    ),
    (
      title: '4. Prohibited Content',
      body:
          'Reports containing illegal items, harassment, spam, or sensitive personal identifiers (such as full government ID numbers or payment card numbers in public descriptions) may be removed.',
    ),
    (
      title: '5. Account Responsibility',
      body:
          'You are responsible for safeguarding your login credentials and keeping your contact information current so legitimate owners or finders can reach you.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const KanditAppBar(
        title: 'Terms & Conditions',
        showBackButton: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: AppRadii.card,
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Last updated: December 2026\nPlease read these terms carefully before using KandIt.',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.base),
            for (final section in _sections)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadii.card,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(section.title, style: AppTextStyles.titleSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      section.body,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
