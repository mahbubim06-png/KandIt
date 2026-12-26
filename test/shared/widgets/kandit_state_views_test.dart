import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/error/failure.dart';
import 'package:kandit/core/shared/widgets/kandit_empty_state.dart';
import 'package:kandit/core/shared/widgets/kandit_error_state.dart';
import 'package:kandit/core/shared/widgets/kandit_loading_view.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('Loading widgets', () {
    testWidgets('KanditLoadingView shows spinner and optional message', (
      tester,
    ) async {
      await tester.pumpKanditWidget(
        const KanditLoadingView(message: 'Loading nearby items...'),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading nearby items...'), findsOneWidget);
    });

    testWidgets('KanditLoadingOverlay blocks child taps when isLoading is true', (
      tester,
    ) async {
      var taps = 0;

      await tester.pumpKanditWidget(
        KanditLoadingOverlay(
          isLoading: true,
          message: 'Saving report...',
          child: Center(
            child: ElevatedButton(
              onPressed: () => taps++,
              child: const Text('Save'),
            ),
          ),
        ),
      );

      expect(find.text('Saving report...'), findsOneWidget);
      await tester.tap(find.text('Save'), warnIfMissed: false);
      expect(taps, 0);
    });

    testWidgets('KanditSkeletonBox animates without error', (tester) async {
      await tester.pumpKanditWidget(
        const Center(child: KanditSkeletonBox(width: 120, height: 20)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(KanditSkeletonBox), findsOneWidget);
    });
  });

  group('KanditEmptyState', () {
    testWidgets('renders title, message and invokes primary & secondary actions', (
      tester,
    ) async {
      var primaryTapped = false;
      var secondaryTapped = false;

      await tester.pumpKanditWidget(
        KanditEmptyState(
          title: 'No items yet',
          message: 'Start by reporting a lost or found item.',
          actionLabel: 'Report Item',
          onAction: () => primaryTapped = true,
          secondaryActionLabel: 'Refresh',
          onSecondaryAction: () => secondaryTapped = true,
        ),
      );

      expect(find.text('No items yet'), findsOneWidget);
      expect(
        find.text('Start by reporting a lost or found item.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Report Item'));
      await tester.tap(find.text('Refresh'));
      expect(primaryTapped, isTrue);
      expect(secondaryTapped, isTrue);
    });
  });

  group('KanditErrorState', () {
    testWidgets('uses Failure message and triggers retry callback', (
      tester,
    ) async {
      var retried = false;

      await tester.pumpKanditWidget(
        KanditErrorState(
          failure: const NetworkFailure('No internet connection.'),
          onRetry: () => retried = true,
        ),
      );

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('No internet connection.'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);
    });
  });
}
