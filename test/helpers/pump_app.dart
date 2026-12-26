import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kandit/core/theme/app_theme.dart';

extension WidgetTesterX on WidgetTester {
  Future<void> pumpKanditWidget(
    Widget child, {
    Size surfaceSize = const Size(375, 812),
    PreferredSizeWidget? appBar,
    Widget? bottomNavigationBar,
  }) async {
    await binding.setSurfaceSize(surfaceSize);
    addTearDown(() => binding.setSurfaceSize(null));

    await pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          appBar: appBar,
          body: child,
          bottomNavigationBar: bottomNavigationBar,
        ),
      ),
    );
  }
}
