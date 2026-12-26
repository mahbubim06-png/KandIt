import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/shared/widgets/kandit_filter_chip.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('KanditFilterChip', () {
    testWidgets('toggles selection and displays optional count', (
      tester,
    ) async {
      bool? nextValue;

      await tester.pumpKanditWidget(
        Center(
          child: KanditFilterChip(
            label: 'Lost',
            selected: false,
            count: 14,
            leading: const Icon(Icons.search),
            onSelected: (value) => nextValue = value,
          ),
        ),
      );

      expect(find.text('Lost'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
      expect(find.byIcon(Icons.search), findsOneWidget);

      await tester.tap(find.text('Lost'));
      expect(nextValue, isTrue);
    });

    testWidgets('does not fire when disabled', (tester) async {
      var tapped = false;

      await tester.pumpKanditWidget(
        Center(
          child: KanditFilterChip(
            label: 'Disabled',
            selected: false,
            enabled: false,
            onSelected: (_) => tapped = true,
          ),
        ),
      );

      await tester.tap(find.text('Disabled'));
      expect(tapped, isFalse);
    });
  });

  group('KanditFilterChipGroup', () {
    testWidgets('renders items and passes selected value', (tester) async {
      String? picked;

      await tester.pumpKanditWidget(
        KanditFilterChipGroup<String>(
          items: const ['All', 'Lost', 'Found'],
          selectedValue: 'All',
          labelBuilder: (item) => item,
          scrollable: false,
          onSelected: (item) => picked = item,
        ),
      );

      expect(find.text('All'), findsOneWidget);
      expect(find.text('Lost'), findsOneWidget);
      expect(find.text('Found'), findsOneWidget);

      await tester.tap(find.text('Found'));
      expect(picked, 'Found');
    });
  });
}
