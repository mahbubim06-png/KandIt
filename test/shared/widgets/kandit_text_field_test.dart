import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/shared/widgets/kandit_text_field.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('KanditTextField', () {
    testWidgets('displays label, hint, errorText and accepts input', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await tester.pumpKanditWidget(
        Padding(
          padding: const EdgeInsets.all(16),
          child: KanditTextField(
            controller: controller,
            label: 'Email Address',
            hintText: 'you@example.com',
            errorText: 'Invalid email',
          ),
        ),
      );

      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('you@example.com'), findsOneWidget);
      expect(find.text('Invalid email'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'user@kandit.app');
      expect(controller.text, 'user@kandit.app');
    });

    testWidgets('toggles password visibility when showPasswordToggle is true', (
      tester,
    ) async {
      await tester.pumpKanditWidget(
        const Padding(
          padding: EdgeInsets.all(16),
          child: KanditTextField(
            label: 'Password',
            obscureText: true,
            showPasswordToggle: true,
          ),
        ),
      );

      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).obscureText,
        isTrue,
      );

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).obscureText,
        isFalse,
      );
    });
  });

  group('KanditSearchField', () {
    testWidgets('shows clear button when text is entered and clears on tap', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      var cleared = false;
      String? lastQuery;

      await tester.pumpKanditWidget(
        Padding(
          padding: const EdgeInsets.all(16),
          child: KanditSearchField(
            controller: controller,
            onChanged: (value) => lastQuery = value,
            onClear: () => cleared = true,
            trailing: const Icon(Icons.tune_rounded),
          ),
        ),
      );

      expect(find.byIcon(Icons.close_rounded), findsNothing);
      expect(find.byIcon(Icons.tune_rounded), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'wallet');
      await tester.pump();

      expect(lastQuery, 'wallet');
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();

      expect(controller.text, isEmpty);
      expect(cleared, isTrue);
      expect(lastQuery, '');
    });
  });
}
