import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Pill-shaped filter chip used across feeds, search, and category filters.
class KanditFilterChip extends StatelessWidget {
  const KanditFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.leading,
    this.count,
    this.enabled = true,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Widget? leading;
  final int? count;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final isInteractive = enabled && onSelected != null;
    final bgColor = !enabled
        ? AppColors.disabledSurface
        : selected
        ? AppColors.secondarySurface
        : AppColors.surface;
    final borderColor = !enabled
        ? AppColors.border
        : selected
        ? AppColors.darkGreen
        : AppColors.border;
    final fgColor = !enabled
        ? AppColors.disabledText
        : selected
        ? AppColors.darkGreen
        : AppColors.textMuted;

    return Semantics(
      button: true,
      selected: selected,
      enabled: isInteractive,
      label: label,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.chip,
          side: BorderSide(color: borderColor, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          onTap: isInteractive ? () => onSelected!(!selected) : null,
          borderRadius: AppRadii.chip,
          child: Container(
            constraints: const BoxConstraints(minHeight: AppSpacing.chipHeight),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[
                  IconTheme(
                    data: IconThemeData(size: 16, color: fgColor),
                    child: leading!,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Text(
                  label,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: fgColor,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.navActive : AppColors.cream,
                      borderRadius: AppRadii.pillRadius,
                    ),
                    child: Text(
                      '$count',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: fgColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Convenience group rendering a single-selection list of [KanditFilterChip]s.
class KanditFilterChipGroup<T> extends StatelessWidget {
  const KanditFilterChipGroup({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.labelBuilder,
    required this.onSelected,
    this.countBuilder,
    this.scrollable = true,
    this.padding = EdgeInsets.zero,
  });

  final List<T> items;
  final T? selectedValue;
  final String Function(T item) labelBuilder;
  final int? Function(T item)? countBuilder;
  final ValueChanged<T> onSelected;
  final bool scrollable;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final item in items)
        KanditFilterChip(
          label: labelBuilder(item),
          selected: item == selectedValue,
          count: countBuilder?.call(item),
          onSelected: (_) => onSelected(item),
        ),
    ];

    if (!scrollable) {
      return Padding(
        padding: padding,
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: chips,
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (var i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            chips[i],
          ],
        ],
      ),
    );
  }
}
