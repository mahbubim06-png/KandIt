import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/shared/widgets/kandit_logo.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';

import 'providers/auth_providers.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.title,
    required this.description,
    required this.badgeLabel,
    required this.icon,
    required this.backdropColor,
    required this.iconColor,
  });

  final String title;
  final String description;
  final String badgeLabel;
  final IconData icon;
  final Color backdropColor;
  final Color iconColor;
}

/// First-time user onboarding carousel saving completion via
/// [onboardingCompletedProvider].
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      title: 'Spot & Report in Seconds',
      description:
          'Lost something important or found an item nearby? Post clear details and location pins so your community can help.',
      badgeLabel: 'Report Lost & Found',
      icon: Icons.pin_drop_outlined,
      backdropColor: AppColors.cream,
      iconColor: AppColors.accentBrown,
    ),
    _OnboardingSlide(
      title: 'Stay Updated Automatically',
      description:
          'Browse recent reports with quick filters and receive timely updates when potential matches appear in your area.',
      badgeLabel: 'Smart Alerts',
      icon: Icons.notifications_active_outlined,
      backdropColor: AppColors.secondarySurface,
      iconColor: AppColors.darkGreen,
    ),
    _OnboardingSlide(
      title: 'Verified, Safe Reconnections',
      description:
          'Confirm ownership cleanly and coordinate safe handoffs with verified community members.',
      badgeLabel: 'Trusted Handoffs',
      icon: Icons.verified_user_outlined,
      backdropColor: AppColors.peachTint,
      iconColor: AppColors.accentBrown,
    ),
  ];

  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isFinishing = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    await ref.read(onboardingCompletedProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go(AppRoutes.login);
  }

  void _nextOrFinish() {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    _finishOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: AppSpacing.screenPadding,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const KanditLogo(size: 32),
                      const SizedBox(width: AppSpacing.sm),
                      Text.rich(
                        const TextSpan(
                          children: [
                            TextSpan(text: 'Kand'),
                            TextSpan(
                              text: 'It',
                              style: TextStyle(color: AppColors.accentBrown),
                            ),
                          ],
                        ),
                        style: AppTextStyles.h3,
                      ),
                    ],
                  ),
                  if (!isLastPage)
                    KanditButton.text(
                      label: 'Skip',
                      onPressed: _isFinishing ? null : _finishOnboarding,
                    )
                  else
                    const SizedBox(height: AppSpacing.minTouchTarget),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _slides.length,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return _SlideContent(slide: slide);
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      width: i == _currentPage ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _currentPage
                            ? AppColors.darkGreen
                            : AppColors.border,
                        borderRadius: AppRadii.pillRadius,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              KanditButton.primary(
                label: isLastPage ? 'Get Started' : 'Continue',
                isLoading: _isFinishing,
                onPressed: _nextOrFinish,
                trailingIcon: Icon(
                  isLastPage
                      ? Icons.arrow_forward_rounded
                      : Icons.chevron_right_rounded,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideContent extends StatelessWidget {
  const _SlideContent({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 176,
                height: 176,
                decoration: BoxDecoration(
                  color: slide.backdropColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(
                  slide.icon,
                  size: 72,
                  color: slide.iconColor,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadii.pillRadius,
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  slide.badgeLabel,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.darkGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.base),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: AppTextStyles.h1,
              ),
              const SizedBox(height: AppSpacing.md),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  slide.description,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
