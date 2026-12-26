import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Visual hierarchy variants for [KanditButton].
enum KanditButtonVariant { primary, dark, secondary, outlined, text, danger }

/// Height & padding presets for [KanditButton].
enum KanditButtonSize { regular, compact }

/// Reusable button built to match KandIt's warm palette and typography.
class KanditButton extends StatelessWidget {
  const KanditButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = KanditButtonVariant.primary,
    this.size = KanditButtonSize.regular,
    this.isLoading = false,
    this.isExpanded = true,
    this.leadingIcon,
    this.trailingIcon,
  });

  const KanditButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = KanditButtonSize.regular,
    this.isLoading = false,
    this.isExpanded = true,
    this.leadingIcon,
    this.trailingIcon,
  }) : variant = KanditButtonVariant.primary;

  const KanditButton.dark({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = KanditButtonSize.regular,
    this.isLoading = false,
    this.isExpanded = true,
    this.leadingIcon,
    this.trailingIcon,
  }) : variant = KanditButtonVariant.dark;

  const KanditButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = KanditButtonSize.regular,
    this.isLoading = false,
    this.isExpanded = true,
    this.leadingIcon,
    this.trailingIcon,
  }) : variant = KanditButtonVariant.secondary;

  const KanditButton.outlined({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = KanditButtonSize.regular,
    this.isLoading = false,
    this.isExpanded = true,
    this.leadingIcon,
    this.trailingIcon,
  }) : variant = KanditButtonVariant.outlined;

  const KanditButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = KanditButtonSize.compact,
    this.isLoading = false,
    this.isExpanded = false,
    this.leadingIcon,
    this.trailingIcon,
  }) : variant = KanditButtonVariant.text;

  const KanditButton.danger({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = KanditButtonSize.regular,
    this.isLoading = false,
    this.isExpanded = true,
    this.leadingIcon,
    this.trailingIcon,
  }) : variant = KanditButtonVariant.danger;

  final String label;
  final VoidCallback? onPressed;
  final KanditButtonVariant variant;
  final KanditButtonSize size;
  final bool isLoading;
  final bool isExpanded;
  final Widget? leadingIcon;
  final Widget? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final spec = _styleFor(variant);
    final isDisabled = onPressed == null || isLoading;
    final height = size == KanditButtonSize.regular
        ? AppSpacing.buttonHeight
        : AppSpacing.buttonCompactHeight;
    final horizontalPadding = size == KanditButtonSize.regular
        ? AppSpacing.lg
        : AppSpacing.base;

    final fgColor = isDisabled ? AppColors.disabledText : spec.foreground;

    final content = Row(
      mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fgColor),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (leadingIcon != null) ...[
          IconTheme(
            data: IconThemeData(size: 18, color: fgColor),
            child: leadingIcon!,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.button.copyWith(color: fgColor),
          ),
        ),
        if (!isLoading && trailingIcon != null) ...[
          const SizedBox(width: AppSpacing.sm),
          IconTheme(
            data: IconThemeData(size: 18, color: fgColor),
            child: trailingIcon!,
          ),
        ],
      ],
    );

    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return variant == KanditButtonVariant.text
              ? Colors.transparent
              : AppColors.disabledSurface;
        }
        return spec.background;
      }),
      foregroundColor: WidgetStatePropertyAll(fgColor),
      overlayColor: WidgetStatePropertyAll(
        spec.foreground.withValues(alpha: 0.08),
      ),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: WidgetStatePropertyAll(
        Size(isExpanded ? double.infinity : 0, height),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      side: WidgetStateProperty.resolveWith((states) {
        if (spec.borderColor == null) return BorderSide.none;
        final color = states.contains(WidgetState.disabled)
            ? AppColors.border
            : spec.borderColor!;
        return BorderSide(color: color);
      }),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: AppRadii.button),
      ),
    );

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: label,
      child: TextButton(
        onPressed: isDisabled ? null : onPressed,
        style: style,
        child: content,
      ),
    );
  }

  _ButtonStyleSpec _styleFor(KanditButtonVariant variant) {
    switch (variant) {
      case KanditButtonVariant.primary:
        return const _ButtonStyleSpec(
          background: AppColors.primaryButton,
          foreground: AppColors.textPrimary,
        );
      case KanditButtonVariant.dark:
        return const _ButtonStyleSpec(
          background: AppColors.darkGreen,
          foreground: AppColors.surface,
        );
      case KanditButtonVariant.secondary:
        return const _ButtonStyleSpec(
          background: AppColors.secondarySurface,
          foreground: AppColors.darkGreen,
        );
      case KanditButtonVariant.outlined:
        return const _ButtonStyleSpec(
          background: AppColors.surface,
          foreground: AppColors.textPrimary,
          borderColor: AppColors.inputBorder,
        );
      case KanditButtonVariant.text:
        return const _ButtonStyleSpec(
          background: Colors.transparent,
          foreground: AppColors.darkGreen,
        );
      case KanditButtonVariant.danger:
        return const _ButtonStyleSpec(
          background: AppColors.errorTint,
          foreground: AppColors.error,
          borderColor: AppColors.errorBorder,
        );
    }
  }
}

class _ButtonStyleSpec {
  const _ButtonStyleSpec({
    required this.background,
    required this.foreground,
    this.borderColor,
  });

  final Color background;
  final Color foreground;
  final Color? borderColor;
}
