import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';

/// Firebase configuration and initialization service
class FirebaseConfig {
  static FirebaseApp? _app;
  static FirebaseAuth? _auth;
  static FirebaseFirestore? _firestore;
  static FirebaseStorage? _storage;
  static FirebaseAnalytics? _analytics;
  static FirebaseCrashlytics? _crashlytics;
  static FirebaseMessaging? _messaging;
  static FirebaseDatabase? _database;

  /// Initialize Firebase with all services
  static Future<void> initialize() async {
    try {
      // Check if running on unsupported platform (Linux/Windows desktop)
      if (defaultTargetPlatform == TargetPlatform.linux ||
          defaultTargetPlatform == TargetPlatform.windows) {
        print(
            '⚠️ Firebase not fully supported on ${defaultTargetPlatform.name}');
        print('   Running in mock mode - Firebase features will be limited');
        print(
            '   For full Firebase support, please run on Android, iOS, Web, or macOS');
        // Don't initialize Firebase on unsupported platforms
        // The app will use fallback/mock implementations
        return;
      }

      // Try to get existing Firebase app first
      try {
        _app = Firebase.app();
        print('✅ Firebase already initialized (using existing instance)');
      } catch (e) {
        // No existing app in Dart, try to initialize
        // (or reconnect to native instance)
        print('🔄 No existing Firebase app in Dart, initializing...');
        try {
          _app = await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
          print('✅ Firebase manually initialized');
        } on FirebaseException catch (e) {
          if (e.code == 'duplicate-app') {
            // Firebase exists in native but not in Dart after hot restart
            print('⚠️ Firebase exists in native layer, reconnecting...');
            _app = Firebase.app();
            print('✅ Reconnected to existing Firebase instance');
          } else {
            rethrow;
          }
        }
      }

      // Initialize services
      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      _storage = FirebaseStorage.instance;
      _analytics = FirebaseAnalytics.instance;
      _crashlytics = FirebaseCrashlytics.instance;
      _messaging = FirebaseMessaging.instance;
      _database = FirebaseDatabase.instance;

      // Re-enabled App Check for security
      // Conditionally activate App Check provider based on build mode.
      // NOTE: App Check activation can fail on development devices if the
      // native provider/plugin isn't available or the debug token isn't
      // registered. Activation is attempted but failures are caught so the
      // app can continue initializing without being blocked.
      try {
        if (kDebugMode) {
          // Use debug provider for development/testing
          final activateFuture = FirebaseAppCheck.instance.activate(
            androidProvider: AndroidProvider.debug,
            appleProvider: AppleProvider.debug,
          );
          // Short timeout so a flaky native plugin doesn't block startup.
          await activateFuture.timeout(const Duration(seconds: 2));
          print('✅ Firebase App Check activated in DEBUG mode');
          print(
              '   Note: You may need to register debug token in Firebase Console');
        } else {
          // Use Play Integrity and Device Check for production
          final activateFuture = FirebaseAppCheck.instance.activate(
            androidProvider: AndroidProvider.playIntegrity,
            appleProvider: AppleProvider.deviceCheck,
          );
          // Production activation may take slightly longer; still guard with a timeout.
          await activateFuture.timeout(const Duration(seconds: 5));
          print('✅ Firebase App Check activated in RELEASE mode');
        }
      } catch (e) {
        // Don't rethrow — App should keep running even if App Check activation fails.
        print('⚠️ Firebase App Check activation failed: $e');
        // Helpful guidance for developers in logs.
        print(
            '   App will continue without App Check. If this is a development run,');
        print(
            '   register the debug token in the Firebase Console or verify native plugin registration.');
      }

      // Configure Firestore settings
      _firestore?.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );

      // Configure Analytics
      await _analytics?.setAnalyticsCollectionEnabled(true);

      // Configure Crashlytics
      await _crashlytics?.setCrashlyticsCollectionEnabled(true);

      // Configure Messaging
      await _messaging?.setAutoInitEnabled(true);

      print('✅ Firebase initialized successfully');
    } catch (e, stackTrace) {
      print('❌ Firebase initialization failed: $e');
      print('Stack trace: $stackTrace');
      // Don't rethrow on desktop platforms - let app continue with limited functionality
      if (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS ||
          kIsWeb) {
        rethrow;
      } else {
        print(
            '⚠️ Continuing without Firebase on ${defaultTargetPlatform.name}');
      }
    }
  }

  /// Get Firebase App instance
  static FirebaseApp get app {
    if (_app == null) {
      throw Exception(
          'Firebase not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _app!;
  }

  /// Get Firebase Auth instance
  static FirebaseAuth get auth {
    if (_auth == null) {
      throw Exception(
          'Firebase Auth not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _auth!;
  }

  /// Get Firestore instance
  static FirebaseFirestore get firestore {
    if (_firestore == null) {
      throw Exception(
          'Firestore not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _firestore!;
  }

  /// Get Storage instance
  static FirebaseStorage get storage {
    if (_storage == null) {
      throw Exception(
          'Storage not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _storage!;
  }

  /// Get Analytics instance
  static FirebaseAnalytics get analytics {
    if (_analytics == null) {
      throw Exception(
          'Analytics not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _analytics!;
  }

  /// Get Crashlytics instance
  static FirebaseCrashlytics get crashlytics {
    if (_crashlytics == null) {
      throw Exception(
          'Crashlytics not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _crashlytics!;
  }

  /// Get Messaging instance
  static FirebaseMessaging get messaging {
    if (_messaging == null) {
      throw Exception(
          'Messaging not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _messaging!;
  }

  /// Get Database instance
  static FirebaseDatabase get database {
    if (_database == null) {
      throw Exception(
          'Database not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _database!;
  }

  /// Check if Firebase is initialized
  static bool get isInitialized => _app != null;

  /// Get current user
  static User? get currentUser => _auth?.currentUser;

  /// Check if user is authenticated
  static bool get isAuthenticated => currentUser != null;

  /// Get user ID
  static String? get userId => currentUser?.uid;

  /// Get user email
  static String? get userEmail => currentUser?.email;

  /// Get user display name
  static String? get userDisplayName => currentUser?.displayName;

  /// Get user photo URL
  static String? get userPhotoURL => currentUser?.photoURL;

  /// Check if email is verified
  static bool get isEmailVerified => currentUser?.emailVerified ?? false;

  /// Sign out user
  static Future<void> signOut() async {
    await _auth?.signOut();
  }

  /// Delete user account
  static Future<void> deleteUser() async {
    await currentUser?.delete();
  }

  /// Update user profile
  static Future<void> updateProfile({
    String? displayName,
    String? photoURL,
  }) async {
    await currentUser?.updateDisplayName(displayName);
    await currentUser?.updatePhotoURL(photoURL);
  }

  /// Send email verification
  static Future<void> sendEmailVerification() async {
    await currentUser?.sendEmailVerification();
  }

  /// Reload user data
  static Future<void> reloadUser() async {
    await currentUser?.reload();
  }

  /// Get FCM token
  static Future<String?> getFCMToken() async {
    return await _messaging?.getToken();
  }

  /// Request notification permissions
  static Future<NotificationSettings> requestNotificationPermissions() async {
    return await _messaging?.requestPermission(
          alert: true,
          announcement: false,
          badge: true,
          carPlay: false,
          criticalAlert: false,
          sound: true,
          provisional: false,
        ) ??
        const NotificationSettings(
          authorizationStatus: AuthorizationStatus.notDetermined,
          alert: AppleNotificationSetting.disabled,
          announcement: AppleNotificationSetting.disabled,
          badge: AppleNotificationSetting.disabled,
          carPlay: AppleNotificationSetting.disabled,
          criticalAlert: AppleNotificationSetting.disabled,
          lockScreen: AppleNotificationSetting.disabled,
          notificationCenter: AppleNotificationSetting.disabled,
          providesAppNotificationSettings: AppleNotificationSetting.disabled,
          showPreviews: AppleShowPreviewSetting.always,
          sound: AppleNotificationSetting.disabled,
          timeSensitive: AppleNotificationSetting.disabled,
        );
  }

  /// Log custom event
  static Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    await _analytics?.logEvent(
      name: name,
      parameters: parameters,
    );
  }

  /// Set user properties
  static Future<void> setUserProperties({
    required String name,
    required String value,
  }) async {
    await _analytics?.setUserProperty(
      name: name,
      value: value,
    );
  }

  /// Set user ID for analytics
  static Future<void> setUserId(String userId) async {
    await _analytics?.setUserId(id: userId);
    await _crashlytics?.setUserIdentifier(userId);
  }

  /// Record error
  static Future<void> recordError(
    dynamic error,
    StackTrace? stackTrace, {
    String? reason,
    bool fatal = false,
  }) async {
    await _crashlytics?.recordError(
      error,
      stackTrace,
      reason: reason,
      fatal: fatal,
    );
  }

  /// Log breadcrumb
  static Future<void> logBreadcrumb(String message) async {
    await _crashlytics?.log(message);
  }

  /// Set custom key
  static Future<void> setCustomKey(String key, Object value) async {
    await _crashlytics?.setCustomKey(key, value);
  }

  /// Get Firestore collection reference
  static CollectionReference<Map<String, dynamic>> collection(String path) {
    return _firestore!.collection(path);
  }

  /// Get Firestore document reference
  static DocumentReference<Map<String, dynamic>> doc(String path) {
    return _firestore!.doc(path);
  }

  /// Get Storage reference
  static Reference storageRef(String path) {
    return _storage!.ref(path);
  }

  /// Get Database reference
  static DatabaseReference databaseRef(String path) {
    return _database!.ref(path);
  }

  /// Dispose resources
  static void dispose() {
    _auth = null;
    _firestore = null;
    _storage = null;
    _analytics = null;
    _crashlytics = null;
    _messaging = null;
    _database = null;
    _app = null;
  }
}
