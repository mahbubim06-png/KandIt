import 'package:flutter/material.dart';

import '../../error/failure.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import 'kandit_button.dart';

/// Reusable error-state view displaying a friendly message (or [Failure]) with
/// an optional retry action.
class KanditErrorState extends StatelessWidget {
  const KanditErrorState({
    super.key,
    this.title = 'Something went wrong',
    this.message,
    this.failure,
    this.icon = Icons.error_outline_rounded,
    this.illustration,
    this.retryLabel = 'Try again',
    this.onRetry,
  });

  final String title;
  final String? message;
  final Failure? failure;
  final IconData icon;

  /// Optional custom widget (e.g., an exported SVG illustration) rendered in
  /// place of the default circular error icon badge.
  final Widget? illustration;

  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final resolvedMessage =
        message ?? failure?.message ?? 'Please check your connection and try again.';

    return Center(
      child: Padding(
        padding: AppSpacing.screenPadding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              illustration ??
                  Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: AppColors.errorTint,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 32, color: AppColors.error),
                  ),
              const SizedBox(height: AppSpacing.base),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTextStyles.h3,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                resolvedMessage,
                textAlign: TextAlign.center,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.xl),
                KanditButton.outlined(
                  label: retryLabel,
                  onPressed: onRetry,
                  isExpanded: false,
                  leadingIcon: const Icon(Icons.refresh_rounded, size: 18),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
