import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_radii.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';

/// Navigation item configuration for [KanditBottomNavBar].
class KanditNavItem {
  const KanditNavItem({
    required this.label,
    required this.icon,
    this.activeIcon,
    this.customIcon,
    this.activeCustomIcon,
    this.inactivePillColor,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData? activeIcon;

  /// Optional custom widget (e.g. exported SVG icon) when inactive.
  final Widget? customIcon;

  /// Optional custom widget (e.g. exported SVG icon) when active.
  final Widget? activeCustomIcon;

  /// Optional pill background when inactive (e.g. peach tint for Report).
  final Color? inactivePillColor;

  final int badgeCount;
}

/// Bottom navigation bar matching KandIt's surface, hairline border, and
/// sage-green active pill (`AppColors.navActive`).
class KanditBottomNavBar extends StatelessWidget {
  const KanditBottomNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<KanditNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AppSpacing.bottomNavHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: _NavDestination(
                      item: items[i],
                      selected: i == currentIndex,
                      onTap: () => onTap(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavDestination extends StatelessWidget {
  const _NavDestination({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final KanditNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fgColor = selected ? AppColors.darkGreen : AppColors.textMuted;
    final labelColor = selected ? AppColors.textPrimary : AppColors.textMuted;
    final pillColor = selected
        ? AppColors.navActive
        : (item.inactivePillColor ?? Colors.transparent);
    final Widget iconWidget;
    if (selected && item.activeCustomIcon != null) {
      iconWidget = item.activeCustomIcon!;
    } else if (item.customIcon != null) {
      iconWidget = item.customIcon!;
    } else {
      iconWidget = Icon(
        selected ? (item.activeIcon ?? item.icon) : item.icon,
        size: 22,
        color: fgColor,
      );
    }

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.mdRadius,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: pillColor,
                borderRadius: AppRadii.navPill,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  iconWidget,
                  if (item.badgeCount > 0)
                    Positioned(
                      right: -8,
                      top: -4,
                      child: _Badge(count: item.badgeCount),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelSmall.copyWith(
                color: labelColor,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count > 99 ? '99+' : '$count';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: const BoxDecoration(
        color: AppColors.accentBrown,
        borderRadius: AppRadii.pillRadius,
      ),
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTextStyles.labelSmall.copyWith(
          color: AppColors.surface,
          fontSize: 10,
          height: 1.2,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
