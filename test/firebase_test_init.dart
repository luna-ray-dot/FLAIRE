import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/firebase_options.dart';

/// Ensures Firebase is initialized for tests.
Future<void> ensureFirebaseTestInitialized() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } catch (e) {
    // Ignore if already initialized
  }
}
