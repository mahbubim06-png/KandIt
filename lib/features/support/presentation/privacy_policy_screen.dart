import 'package:flutter/material.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';

/// Privacy Policy screen matching KandIt's warm editorial design system.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const List<({String title, String body})> _sections = [
    (
      title: '1. Information You Provide',
      body:
          'We store your account name, email address, optional phone number, optional profile photo, and any Lost & Found reports, claims, or feedback you choose to submit.',
    ),
    (
      title: '2. How Your Data Is Used',
      body:
          'Your report details and photo labels are used to power Search, AI matching between lost and found items, claim verification, and real-time notifications.',
    ),
    (
      title: '3. Privacy & Visibility Controls',
      body:
          'Your account email and phone number are stored privately in your user profile and are not exposed on public item listings. Only claim participants see contact details you explicitly enter in a claim.',
    ),
    (
      title: '4. Storage & Security',
      body:
          'KandIt uses Firebase Authentication, Cloud Firestore, and Firebase Storage protected by strict owner-scoped security rules to prevent unauthorized reads or edits.',
    ),
    (
      title: '5. Managing Your Data',
      body:
          'You can edit your name, phone number, and profile photo anytime in Profile, or resolve and delete your item reports from My Reports.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const KanditAppBar(
        title: 'Privacy Policy',
        showBackButton: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: [
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: AppColors.secondarySurface,
                borderRadius: AppRadii.card,
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                'Last updated: December 2026\nKandIt collects only the information needed to reconnect lost items with their owners.',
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
