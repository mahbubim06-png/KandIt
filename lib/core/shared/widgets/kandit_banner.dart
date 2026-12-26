import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Semantic tones for [KanditBanner].
enum KanditBannerTone { info, success, warning, error }

/// Inline notification or status banner with optional action and dismiss.
class KanditBanner extends StatelessWidget {
  const KanditBanner({
    super.key,
    required this.message,
    this.title,
    this.tone = KanditBannerTone.info,
    this.icon,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final String? title;
  final String message;
  final KanditBannerTone tone;
  final Widget? icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(tone);

    return Semantics(
      container: true,
      liveRegion: tone == KanditBannerTone.error,
      child: Container(
        width: double.infinity,
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: AppRadii.banner,
          border: Border.all(color: style.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: icon ?? Icon(style.defaultIcon, size: 20, color: style.accent),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (title != null) ...[
                    Text(
                      title!,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  Text(
                    message,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    GestureDetector(
                      onTap: onAction,
                      child: Text(
                        actionLabel!,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: style.accent,
                          decoration: TextDecoration.underline,
                          decorationColor: style.accent,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onDismiss != null) ...[
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                tooltip: 'Dismiss',
                onPressed: onDismiss,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: style.accent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  _BannerStyle _styleFor(KanditBannerTone tone) {
    switch (tone) {
      case KanditBannerTone.info:
        return const _BannerStyle(
          background: AppColors.infoTint,
          border: AppColors.infoBorder,
          accent: AppColors.darkGreen,
          defaultIcon: Icons.info_outline_rounded,
        );
      case KanditBannerTone.success:
        return const _BannerStyle(
          background: AppColors.successTint,
          border: AppColors.successBorder,
          accent: AppColors.success,
          defaultIcon: Icons.check_circle_outline_rounded,
        );
      case KanditBannerTone.warning:
        return const _BannerStyle(
          background: AppColors.warningTint,
          border: AppColors.warningBorder,
          accent: AppColors.warning,
          defaultIcon: Icons.warning_amber_rounded,
        );
      case KanditBannerTone.error:
        return const _BannerStyle(
          background: AppColors.errorTint,
          border: AppColors.errorBorder,
          accent: AppColors.error,
          defaultIcon: Icons.error_outline_rounded,
        );
    }
  }
}

class _BannerStyle {
  const _BannerStyle({
    required this.background,
    required this.border,
    required this.accent,
    required this.defaultIcon,
  });

  final Color background;
  final Color border;
  final Color accent;
  final IconData defaultIcon;
}
