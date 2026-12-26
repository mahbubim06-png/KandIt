import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/shared/widgets/kandit_banner.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('KanditBanner', () {
    testWidgets('renders title, message, action and dismiss callbacks', (
      tester,
    ) async {
      var actionTapped = false;
      var dismissed = false;

      await tester.pumpKanditWidget(
        Padding(
          padding: const EdgeInsets.all(16),
          child: KanditBanner(
            title: 'Possible Match Found',
            message: 'A brown leather wallet was posted nearby.',
            tone: KanditBannerTone.warning,
            actionLabel: 'Review match',
            onAction: () => actionTapped = true,
            onDismiss: () => dismissed = true,
          ),
        ),
      );

      expect(find.text('Possible Match Found'), findsOneWidget);
      expect(
        find.text('A brown leather wallet was posted nearby.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Review match'));
      expect(actionTapped, isTrue);

      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(dismissed, isTrue);
    });

    testWidgets('renders all semantic tones without error', (tester) async {
      await tester.pumpKanditWidget(
        const Column(
          children: [
            KanditBanner(message: 'Info', tone: KanditBannerTone.info),
            KanditBanner(message: 'Success', tone: KanditBannerTone.success),
            KanditBanner(message: 'Warning', tone: KanditBannerTone.warning),
            KanditBanner(message: 'Error', tone: KanditBannerTone.error),
          ],
        ),
      );

      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    });
  });
}
