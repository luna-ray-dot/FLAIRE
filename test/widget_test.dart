// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flaire/app.dart';
import 'firebase_test_init.dart';

// Ensure Firebase is initialized before any test code runs
void _initTestEnv() {
  TestWidgetsFlutterBinding.ensureInitialized();
}

final _firebaseInit = ensureFirebaseTestInitialized();

void main() {
  _initTestEnv();

  setUpAll(() async {
    await _firebaseInit;
  });

  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FlaireApp());

    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
}
