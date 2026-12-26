import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';
import 'package:kandit/core/theme/app_colors.dart';
import 'package:kandit/core/theme/app_radii.dart';
import 'package:kandit/core/theme/app_spacing.dart';
import 'package:kandit/core/theme/app_text_styles.dart';

import '../../domain/entities/home_item_summary.dart';

/// Two-column photo-tile section for "Recently found" (`19:2858`) and
/// "Recently lost" (`19:2859`).
class HomeItemSection extends StatelessWidget {
  const HomeItemSection({
    super.key,
    required this.title,
    required this.items,
    required this.onItemTap,
    this.onSeeAllTap,
  });

  final String title;
  final List<HomeItemSummary> items;
  final ValueChanged<HomeItemSummary> onItemTap;
  final VoidCallback? onSeeAllTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    final visibleItems = items.take(4).toList();
    final rows = <List<HomeItemSummary>>[];
    for (var i = 0; i < visibleItems.length; i += 2) {
      rows.add(visibleItems.sublist(i, (i + 2).clamp(0, visibleItems.length)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.h3.copyWith(
                  fontSize: 17,
                  height: 24 / 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (onSeeAllTap != null && items.length > 2)
              TextButton(
                onPressed: onSeeAllTap,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accentBrown,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'See all',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.accentBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: HomePhotoTile(
                  item: rows[r][0],
                  onTap: () => onItemTap(rows[r][0]),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: rows[r].length > 1
                    ? HomePhotoTile(
                        item: rows[r][1],
                        onTap: () => onItemTap(rows[r][1]),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Reusable Photo Tile card matching Figma node `Photo Tile` (`6:799`).
class HomePhotoTile extends StatelessWidget {
  const HomePhotoTile({
    super.key,
    required this.item,
    required this.onTap,
    this.subtitleOverride,
  });

  final HomeItemSummary item;
  final VoidCallback onTap;
  final String? subtitleOverride;

  @override
  Widget build(BuildContext context) {
    final subtitle = subtitleOverride ?? item.subtitle;

    return Semantics(
      button: true,
      label: '${item.title}, $subtitle',
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadii.card,
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.card,
          child: SizedBox(
            height: 176,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox.expand(
                        child: _ItemThumbnail(item: item),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemThumbnail extends StatelessWidget {
  const _ItemThumbnail({required this.item});

  final HomeItemSummary item;

  @override
  Widget build(BuildContext context) {
    final url = item.imageUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, _) => const KanditSkeletonBox(
          height: double.infinity,
          borderRadius: BorderRadius.all(Radius.circular(10)),
        ),
        errorWidget: (_, _, _) => _fallbackImage(),
      );
    }
    return _fallbackImage();
  }

  Widget _fallbackImage() {
    final asset = item.placeholderAsset;
    if (asset != null && asset.isNotEmpty) {
      return Image.asset(
        asset,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _iconFallback(),
      );
    }
    return _iconFallback();
  }

  Widget _iconFallback() {
    return const ColoredBox(
      color: AppColors.cream,
      child: Center(
        child: Icon(
          Icons.inventory_2_outlined,
          size: 28,
          color: AppColors.accentBrown,
        ),
      ),
    );
  }
}
