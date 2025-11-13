import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flaire/services/analytics_service.dart';
import '../firebase_test_init.dart';
import 'dart:io';

// Ensure test binding and Firebase are initialized before any test code runs
void _initTestEnv() {
  TestWidgetsFlutterBinding.ensureInitialized();
}

// Top-level await for Firebase initialization before any test code runs
Future<void> _topLevelFirebaseInit = (() async {
  _initTestEnv();
  await ensureFirebaseTestInitialized();
})();

void main() {
  setUpAll(() async {
    await _topLevelFirebaseInit;
    // Optionally configure emulators if needed
    final host = Platform.environment['FIREBASE_EMULATOR_HOST'] ?? 'localhost';
    final firestorePort = int.tryParse(
            Platform.environment['FIRESTORE_EMULATOR_PORT'] ?? '8080') ??
        8080;
    FirebaseFirestore.instance.useFirestoreEmulator(host, firestorePort);
  });

  group('AnalyticsService integration', () {
    test('logs event to Firestore custom collection', () async {
      final service = AnalyticsService();

      // Log an event
      await service.logEvent(
        eventName: 'test_event',
        parameters: {'k': 'v', 'test_user': 'test-user'},
      );

      // Wait a bit for Firestore to process
      await Future.delayed(const Duration(milliseconds: 500));

      // Verify the event was written to Firestore custom collection
      final snap = await FirebaseFirestore.instance
          .collection('analytics_events')
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      expect(snap.docs.isNotEmpty, true);
      final data = snap.docs.first.data();
      expect(data['eventName'], 'test_event');
      expect((data['parameters'] as Map<String, dynamic>)['k'], 'v');
    });

    test('analytics API does not throw on logEvent', () async {
      final analytics = FirebaseAnalytics.instance;
      // This should not throw even without emulator
      await analytics.logEvent(name: 'unit_test_ping');
    });
  });
}
