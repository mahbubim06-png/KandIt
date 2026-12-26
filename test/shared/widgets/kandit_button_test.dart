import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/shared/widgets/kandit_button.dart';
import 'package:kandit/core/theme/app_colors.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('KanditButton', () {
    testWidgets('renders label and triggers onPressed when enabled', (
      tester,
    ) async {
      var taps = 0;

      await tester.pumpKanditWidget(
        Center(
          child: KanditButton.primary(
            label: 'Report Lost Item',
            onPressed: () => taps++,
          ),
        ),
      );

      expect(find.text('Report Lost Item'), findsOneWidget);
      await tester.tap(find.text('Report Lost Item'));
      expect(taps, 1);
    });

    testWidgets('renders all button variants cleanly', (tester) async {
      await tester.pumpKanditWidget(
        Column(
          children: [
            KanditButton.primary(label: 'Primary', onPressed: () {}),
            KanditButton.dark(label: 'Dark', onPressed: () {}),
            KanditButton.secondary(label: 'Secondary', onPressed: () {}),
            KanditButton.outlined(label: 'Outlined', onPressed: () {}),
            KanditButton.text(label: 'Text', onPressed: () {}),
            KanditButton.danger(label: 'Danger', onPressed: () {}),
          ],
        ),
      );

      for (final label in [
        'Primary',
        'Dark',
        'Secondary',
        'Outlined',
        'Text',
        'Danger',
      ]) {
        expect(find.text(label), findsOneWidget);
      }

      final primaryBtn = tester.widget<TextButton>(
        find.ancestor(
          of: find.text('Primary'),
          matching: find.byType(TextButton),
        ),
      );
      expect(
        primaryBtn.style?.backgroundColor?.resolve({}),
        AppColors.primaryButton,
      );
    });

    testWidgets('disables taps and shows spinner when isLoading is true', (
      tester,
    ) async {
      var taps = 0;

      await tester.pumpKanditWidget(
        KanditButton.primary(
          label: 'Submitting',
          isLoading: true,
          onPressed: () => taps++,
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.text('Submitting'));
      expect(taps, 0);
    });

    testWidgets('renders leading and trailing icons', (tester) async {
      await tester.pumpKanditWidget(
        KanditButton.outlined(
          label: 'Continue',
          leadingIcon: const Icon(Icons.add),
          trailingIcon: const Icon(Icons.arrow_forward),
          onPressed: () {},
        ),
      );

      expect(find.byIcon(Icons.add), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward), findsOneWidget);
    });
  });
}
