import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/firebase_options.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void>? _firebaseInit;

/// Ensures Firebase is initialized for tests.
///
/// Goals:
/// - Single-flight init across the whole test process (prevents inter-test races)
/// - Don't explode if `.env` isn't present in CI (most CI runs don't ship secrets)
/// - Optionally connect Firestore to an emulator if env vars are set
Future<void> ensureFirebaseTestInitialized() {
  _firebaseInit ??= () async {
    TestWidgetsFlutterBinding.ensureInitialized();

    // Many parts of the runtime config read from `dotenv.env`.
    // In tests we usually don't have a real `.env`. Avoid throwing if missing.
    if (!dotenv.isInitialized) {
      try {
        await dotenv.load(fileName: '.env', mergeWith: const {});
      } catch (_) {
        // Ignore missing/unreadable .env in tests.
        dotenv.testLoad(mergeWith: const {});
      }
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } on FirebaseException catch (e) {
      // Ignore only the “already exists” case so other init failures are visible.
      if (e.code != 'duplicate-app') rethrow;
    } on Exception catch (e) {
      // Many Firebase Flutter plugins require a real platform (Android/iOS/web).
      // On `flutter test` (VM) the platform channel may be unavailable, e.g.:
      // PlatformException(channel-error, Unable to establish connection ...)
      // In that case we don't hard-fail the whole test process; downstream tests
      // that truly require Firebase should be skipped via emulator gates.
      // `debugPrint` lives in Flutter; keep this helper usable from pure tests.
      print('Firebase init skipped in unit-test runner: $e');
      return;
    }

    // Optional: Firestore emulator wiring (only if explicitly requested).
    final emulatorHost = Platform.environment['FIRESTORE_EMULATOR_HOST'] ??
        dotenv.env['FIRESTORE_EMULATOR_HOST'];
    final emulatorPortRaw = Platform.environment['FIRESTORE_EMULATOR_PORT'] ??
        dotenv.env['FIRESTORE_EMULATOR_PORT'];

    final emulatorPort = int.tryParse(emulatorPortRaw ?? '');
    if (emulatorHost != null &&
        emulatorHost.isNotEmpty &&
        emulatorPort != null) {
      FirebaseFirestore.instance
          .useFirestoreEmulator(emulatorHost, emulatorPort);
    }
  }();

  return _firebaseInit!;
}

/// Returns `true` if Firestore emulator is configured for this test run.
bool isFirestoreEmulatorConfigured() {
  // Allow this function to be used at test file load time where dotenv
  // may not be initialized yet (e.g., when used inside `skip:`).
  final env = dotenv.isInitialized ? dotenv.env : const <String, String>{};
  final host = Platform.environment['FIRESTORE_EMULATOR_HOST'] ??
      env['FIRESTORE_EMULATOR_HOST'];
  final portRaw = Platform.environment['FIRESTORE_EMULATOR_PORT'] ??
      env['FIRESTORE_EMULATOR_PORT'];
  return (host != null &&
      host.isNotEmpty &&
      int.tryParse(portRaw ?? '') != null);
}

/// Convenience guard for tests that would otherwise hit real Firebase.
void requireFirestoreEmulatorConfigured() {
  if (!isFirestoreEmulatorConfigured()) {
    throw TestFailure(
      'Firestore emulator not configured. Set FIRESTORE_EMULATOR_HOST and FIRESTORE_EMULATOR_PORT to run this test hermetically.',
    );
  }
}
