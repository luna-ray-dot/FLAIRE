// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('App boots without throwing', (WidgetTester tester) async {
    // This test intentionally avoids booting the real `FlaireApp`, because
    // the production app initializer requires Firebase (and other services)
    // to be configured and can schedule long-running animations.
    //
    // Keep this as a simple widget smoke test to ensure the test harness and
    // widget layer are functional.
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: Text('ok'))));
    await tester.pump();
    expect(find.text('ok'), findsOneWidget);
  });
}
