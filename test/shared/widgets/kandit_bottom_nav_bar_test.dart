import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/shared/widgets/kandit_bottom_nav_bar.dart';
import 'package:kandit/core/theme/app_colors.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('KanditBottomNavBar', () {
    final items = const [
      KanditNavItem(
        label: 'Home',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      KanditNavItem(
        label: 'Search',
        icon: Icons.search_outlined,
        activeIcon: Icons.search_rounded,
      ),
      KanditNavItem(
        label: 'Report',
        icon: Icons.add_circle_outline,
        activeIcon: Icons.add_circle,
      ),
      KanditNavItem(
        label: 'Matches',
        icon: Icons.auto_awesome_outlined,
        activeIcon: Icons.auto_awesome,
        badgeCount: 120,
      ),
      KanditNavItem(
        label: 'Profile',
        icon: Icons.person_outline,
        activeIcon: Icons.person,
      ),
    ];

    testWidgets('renders 5 items cleanly at 375px width and handles taps', (
      tester,
    ) async {
      int? selectedIndex;

      await tester.pumpKanditWidget(
        const SizedBox.shrink(),
        bottomNavigationBar: KanditBottomNavBar(
          items: items,
          currentIndex: 0,
          onTap: (index) => selectedIndex = index,
        ),
      );

      for (final item in items) {
        expect(find.text(item.label), findsOneWidget);
      }
      expect(find.text('99+'), findsOneWidget);
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);

      final pill = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer).first,
      );
      expect(
        (pill.decoration as BoxDecoration).color,
        AppColors.navActive,
      );

      await tester.tap(find.text('Matches'));
      expect(selectedIndex, 3);
    });
  });
}
