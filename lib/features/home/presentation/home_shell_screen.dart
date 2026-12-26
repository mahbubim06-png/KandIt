import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:kandit/core/shared/widgets/kandit_bottom_nav_bar.dart';
import 'package:kandit/core/theme/app_colors.dart';

/// Persistent bottom navigation shell wrapping the 5 primary tabs:
/// Home, Search, Report, Matches, and Profile (`6:829`).
class HomeShellScreen extends StatelessWidget {
  const HomeShellScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final items = [
      KanditNavItem(
        label: 'Home',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
        customIcon: _navSvg('assets/icons/nav_home.svg', AppColors.textMuted),
        activeCustomIcon:
            _navSvg('assets/icons/nav_home.svg', AppColors.darkGreen),
      ),
      KanditNavItem(
        label: 'Search',
        icon: Icons.search_outlined,
        activeIcon: Icons.search_rounded,
        customIcon: _navSvg('assets/icons/nav_search.svg', AppColors.textMuted),
        activeCustomIcon:
            _navSvg('assets/icons/nav_search.svg', AppColors.darkGreen),
      ),
      KanditNavItem(
        label: 'Report',
        icon: Icons.add_rounded,
        activeIcon: Icons.add_rounded,
        inactivePillColor: AppColors.peachTint,
        customIcon:
            _navSvg('assets/icons/nav_plus.svg', AppColors.accentBrown),
        activeCustomIcon:
            _navSvg('assets/icons/nav_plus.svg', AppColors.darkGreen),
      ),
      KanditNavItem(
        label: 'Matches',
        icon: Icons.auto_awesome_outlined,
        activeIcon: Icons.auto_awesome_rounded,
        customIcon: _navSvg('assets/icons/nav_spark.svg', AppColors.textMuted),
        activeCustomIcon:
            _navSvg('assets/icons/nav_spark.svg', AppColors.darkGreen),
      ),
      KanditNavItem(
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        customIcon: _navSvg('assets/icons/nav_user.svg', AppColors.textMuted),
        activeCustomIcon:
            _navSvg('assets/icons/nav_user.svg', AppColors.darkGreen),
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: navigationShell,
      bottomNavigationBar: KanditBottomNavBar(
        items: items,
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }

  static Widget _navSvg(String assetPath, Color color) {
    return SvgPicture.asset(
      assetPath,
      width: 22,
      height: 22,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );
  }
}
