import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/app/app.dart';
import 'package:kandit/core/shared/widgets/kandit_logo.dart';


void main() {
  testWidgets('Splash screen shows the KandIt branding', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: KanditApp()));
    await tester.pumpAndSettle();

    expect(find.byType(KanditLogo), findsOneWidget);
    expect(find.text('KandIt', findRichText: true), findsOneWidget);
    expect(find.text('Find  •  Report  •  Reconnect'), findsOneWidget);
  });
}