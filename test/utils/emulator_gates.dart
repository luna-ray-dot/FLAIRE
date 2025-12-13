import '../firebase_test_init.dart';

/// Returns a non-null skip reason when Firestore emulator is NOT configured.
///
/// Use this with the `skip:` parameter of `test()` / `testWidgets()`.
///
/// Example:
/// ```dart
/// test('writes to firestore', () async {
///   ...
/// }, skip: firestoreEmulatorSkipReason());
/// ```
String? firestoreEmulatorSkipReason() {
  if (isFirestoreEmulatorConfigured()) return null;
  return 'Skipping: Firestore emulator not configured (set FIRESTORE_EMULATOR_HOST and FIRESTORE_EMULATOR_PORT).';
}

/// Convenience boolean.
bool isFirestoreEmulatorAvailable() => isFirestoreEmulatorConfigured();

/// Guard for tests that should FAIL (not skip) without emulator.
void requireFirestoreEmulator() => requireFirestoreEmulatorConfigured();
