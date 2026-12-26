import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/shared/widgets/kandit_app_bar.dart';
import 'package:kandit/core/shared/widgets/kandit_section_header.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('KanditAppBar', () {
    testWidgets('renders title, subtitle, back button and actions', (
      tester,
    ) async {
      var backTapped = false;

      await tester.pumpKanditWidget(
        const SizedBox.shrink(),
        appBar: KanditAppBar(
          title: 'Lost Items',
          subtitle: 'Near Campus Center',
          showBackButton: true,
          onBack: () => backTapped = true,
          showDivider: true,
          actions: [
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications_none_rounded),
            ),
          ],
        ),
      );

      expect(find.text('Lost Items'), findsOneWidget);
      expect(find.text('Near Campus Center'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
      expect(find.byType(Divider), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      expect(backTapped, isTrue);
    });
  });

  group('KanditSectionHeader', () {
    testWidgets('renders title, subtitle and triggers action', (tester) async {
      var actionTapped = false;

      await tester.pumpKanditWidget(
        KanditSectionHeader(
          title: 'Recent Reports',
          subtitle: 'Updated just now',
          actionLabel: 'See all',
          onActionTap: () => actionTapped = true,
        ),
      );

      expect(find.text('Recent Reports'), findsOneWidget);
      expect(find.text('Updated just now'), findsOneWidget);

      await tester.tap(find.text('See all'));
      expect(actionTapped, isTrue);
    });
  });
}
