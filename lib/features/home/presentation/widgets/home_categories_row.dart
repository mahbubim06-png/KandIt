import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';

import '../../domain/entities/home_item_summary.dart';

/// 5-item quick category strip matching Figma node `19:2857`.
class HomeCategoriesRow extends StatelessWidget {
  const HomeCategoriesRow({super.key, required this.onCategoryTap});

  final ValueChanged<HomeCategory> onCategoryTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Categories',
          style: AppTextStyles.h3.copyWith(
            fontSize: 17,
            height: 24 / 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final category in HomeCategory.values)
              _CategoryTile(
                category: category,
                backgroundColor: _tintFor(category),
                onTap: () => onCategoryTap(category),
              ),
          ],
        ),
      ],
    );
  }

  static Color _tintFor(HomeCategory category) {
    switch (category) {
      case HomeCategory.bags:
      case HomeCategory.ids:
        return AppColors.cream;
      case HomeCategory.keys:
      case HomeCategory.more:
        return AppColors.peachTint;
      case HomeCategory.phones:
        return AppColors.secondarySurface;
    }
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.backgroundColor,
    required this.onTap,
  });

  final HomeCategory category;
  final Color backgroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${category.label} category',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 52,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: SvgPicture.asset(
                  category.iconAsset,
                  width: 22,
                  height: 22,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                category.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
