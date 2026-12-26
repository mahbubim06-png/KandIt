import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/constants/app_routes.dart';
import 'package:kandit/core/shared/widgets/kandit_logo.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_text_styles.dart';

import 'providers/auth_providers.dart';

/// Splash screen (Figma: "Splash", 375x812).
///
/// Waits for [splashDuration] (default 2.4s), checks onboarding completion and
/// Firebase auth state, then navigates to Onboarding, Login, or Home.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({
    super.key,
    this.splashDuration = const Duration(milliseconds: 2400),
  });

  final Duration splashDuration;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _navigationTimer = Timer(widget.splashDuration, _navigateNext);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    super.dispose();
  }

  void _navigateNext() {
    if (!mounted) return;

    final authAsync = ref.read(authStateChangesProvider);
    final currentUser =
        authAsync.asData?.value ?? ref.read(authRepositoryProvider).currentUser;
    if (currentUser != null) {
      context.go(AppRoutes.home);
      return;
    }

    final onboardingCompleted = ref.read(onboardingCompletedProvider);
    context.go(
      onboardingCompleted ? AppRoutes.login : AppRoutes.onboarding,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          // Main content frame: padding 12 top, 28 bottom, 20 horizontal.
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const KanditLogo(size: 140),
                const SizedBox(height: 14),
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
                  textAlign: TextAlign.center,
                  style: AppTextStyles.splashTitle,
                ),
                const SizedBox(height: 14),
                const Text(
                  'Find  •  Report  •  Reconnect',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.splashTagline,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
