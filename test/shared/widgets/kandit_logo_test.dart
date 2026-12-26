import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/shared/widgets/kandit_logo.dart';

import '../../helpers/pump_app.dart';

void main() {
  testWidgets('KanditLogo renders with requested size and semantics', (
    tester,
  ) async {
    await tester.pumpKanditWidget(const KanditLogo(size: 80));

    final size = tester.getSize(find.byType(KanditLogo));
    expect(size.width, 80);
    expect(size.height, 80);
    expect(find.bySemanticsLabel('KandIt logo'), findsOneWidget);
  });
}
