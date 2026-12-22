import 'package:flutter/material.dart';
import 'package:kandit/core/shared/widgets/kandit_logo.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// Splash screen (Figma: "Splash", 375x812).
///
/// In the prototype this navigates to Onboarding after a delay. That
/// navigation is wired in Phase 2 together with the auth-state check.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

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