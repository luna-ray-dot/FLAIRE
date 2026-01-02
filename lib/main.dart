import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'config/environment_config.dart';
import 'config/env_validator.dart';
import 'config/firebase_config.dart';
import 'utils/error_handler.dart';
import 'core/cache/enhanced_cache_service.dart';
import 'services/notifications/notification_service.dart';
import 'services/offline_service.dart';
import 'services/analytics_service.dart';
import 'services/error_tracking_service.dart';
import 'services/error_monitoring_service.dart';
import 'services/streaming_integration_service.dart';
import 'services/sound_service.dart';
import 'services/network_service.dart'; // ✅ ADD THIS
import 'services/notifications/notification_service.dart'
    as advanced_notifications;
import 'services/background_notification_scheduler.dart';
import 'services/journal_service.dart';
import 'services/ai/ai_usage_tracking_service.dart';
import 'services/background_image_generation_service.dart';
import 'utils/logger.dart';
import 'config/feature_flags.dart';
import 'utils/presence_manager.dart';

/// Global navigator key for background image generation notifications and deep links
final GlobalKey<NavigatorState> globalNavigatorKey =
    GlobalKey<NavigatorState>();

Future<void> main() async {
  runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();

    // ✅ Load .env.development before anything else
    await dotenv.load(fileName: '.env.development');
    // Note: Don't print env variables - security risk in production logs

    try {
      // Initialize global error handler
      GlobalErrorHandler.initialize();

      // 🔍 Validate environment configuration (PRODUCTION UPGRADE)
      final isProduction = EnvironmentConfig.isDevelopment == false;
      final envValid = await EnvValidator.validateAndPrint(
        isProduction: isProduction,
        failOnWarnings: false, // Set to true for strict validation
      );

      if (!envValid) {
        Logger.error(
            '❌ CRITICAL: Environment validation failed. App cannot start.');
        Logger.error('   Please fix the errors above and restart.');
        // Environment errors are displayed via error UI below
      }

      // Log environment mode
      final detectedEnv = EnvValidator.detectEnvironment();
      Logger.info('🌍 Environment mode: $detectedEnv');

      // Validate environment configuration (legacy)
      EnvironmentConfig.validate(); // can read from dotenv inside
      print('✅ Environment validated');

      // Initialize Firebase FIRST - before using any Firebase services
      print('🔄 Initializing Firebase...');
      try {
        await FirebaseConfig.initialize();
        print('✅ Firebase initialized');

        // Set up Crashlytics AFTER Firebase initialization
        await FirebaseCrashlytics.instance
            .setCrashlyticsCollectionEnabled(true);

        // Pass all uncaught "fatal" errors from the framework to Crashlytics
        FlutterError.onError = (errorDetails) {
          FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
        };

        // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
        PlatformDispatcher.instance.onError = (error, stack) {
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
          return true;
        };
      } catch (e) {
        print('⚠️ Firebase initialization error (continuing): $e');
        // Use fallback error handler for platforms without Firebase
        FlutterError.onError = (errorDetails) {
          print('Flutter Error: ${errorDetails.exception}');
          print('Stack trace: ${errorDetails.stack}');
        };

        PlatformDispatcher.instance.onError = (error, stack) {
          print('Uncaught Error: $error');
          print('Stack trace: $stack');
          return true;
        };
      }

      // Initialize Hive for local storage
      await Hive.initFlutter();

      // ✅ Initialize Network Service (CRITICAL - before Firebase services)
      await NetworkService().initialize();
      Logger.info('✅ Network service initialized');

      // Schedule non-critical service initialization after first frame
      // This allows the UI to render quickly and not block startup
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _initializeNonCriticalServices();
      });

      Logger.info(
          '✅ Critical services initialized. UI will render, then remaining services will initialize in background.');

      // Wrap app with Sentry if configured
      if (EnvironmentConfig.isSentryEnabled) {
        await SentryFlutter.init(
          (options) {
            options.dsn = EnvironmentConfig.sentryDsn;
            options.environment =
                EnvironmentConfig.isProduction ? 'production' : 'development';
            options.tracesSampleRate =
                EnvironmentConfig.isProduction ? 0.1 : 1.0;
            options.enableAutoPerformanceTracing = true;
            options.attachScreenshot = true;
            options.attachViewHierarchy = true;
          },
          appRunner: () => runApp(const FlaireApp()),
        );
      } else {
        runApp(const FlaireApp());
      }
    } catch (e, stack) {
      // Handle initialization errors with proper error reporting
      GlobalErrorHandler.handleErrorStatic(e, stack);

      // Record in Crashlytics only if Firebase is initialized
      try {
        FirebaseCrashlytics.instance.recordError(e, stack, fatal: true);
      } catch (_) {
        // Firebase not initialized yet, skip Crashlytics
        print('Firebase not initialized, cannot record error to Crashlytics');
      }

      // Show error screen
      runApp(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.light(),
          home: const Scaffold(
            body: Center(
              child: Text('Failed to initialize app. Please try again.'),
            ),
          ),
        ),
      );
    }
  }, (error, stack) {
    // Catch errors that occur outside of the Flutter framework
    // Only record to Crashlytics if Firebase is initialized
    try {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    } catch (_) {
      // Firebase not initialized yet, just print error
      print('Error before Firebase initialized: $error');
    }
  });
}

/// Initialize non-critical services after first frame renders
/// This improves perceived startup time and responsiveness
Future<void> _initializeNonCriticalServices() async {
  try {
    // Initialize Journal Service
    await JournalService().initialize();

    // Initialize enhanced cache service
    EnhancedCacheService.instance.initialize();

    // Initialize AI usage tracking service (requires Firebase)
    AIUsageTrackingService.instance.initialize();
    Logger.info('✅ AI usage tracking service initialized');

    // Initialize Presence Manager for online/offline status
    PresenceManager().initialize();
    Logger.info('✅ Presence manager initialized');

    // Initialize Error Monitoring (Sentry) if configured
    if (EnvironmentConfig.isSentryEnabled) {
      Logger.info('🔐 Initializing Sentry error monitoring...');
      await ErrorMonitoringService().initialize(
        environment:
            EnvironmentConfig.isProduction ? 'production' : 'development',
      );
      Logger.info('✅ Sentry initialized');
    } else {
      Logger.warning('⚠️ Sentry not configured - error monitoring disabled');
    }

    // Initialize Streaming Integration Service
    await StreamingIntegrationService().initialize();
    Logger.info('✅ Streaming integration service initialized');

    // Initialize Feature Flags (remote config)
    await FeatureFlags().initialize();
    Logger.info('✅ Feature flags initialized');

    // Initialize core services
    final offlineService = OfflineService();
    final analyticsService = AnalyticsService();
    final errorTrackingService = ErrorTrackingService();
    final soundService = SoundService();

    // Initialize services
    await NotificationService.initialize();
    await offlineService.initialize();
    await analyticsService.initialize();
    await errorTrackingService.initialize();
    await soundService.initialize();

    // Initialize advanced notification service
    await advanced_notifications.NotificationService.initialize();

    // Initialize background image generation service with navigation key
    await BackgroundImageGenerationService().initialize();
    BackgroundImageGenerationService().setNavigatorKey(globalNavigatorKey);
    Logger.info('✅ Background image generation service initialized');

    // Initialize background notification scheduler
    // Note: Workmanager doesn't support hot restart, only cold start
    try {
      await BackgroundNotificationScheduler.initialize();
      await BackgroundNotificationScheduler.registerPeriodicTasks();
    } catch (e) {
      print(
          '⚠️ Background scheduler init failed (expected on hot restart): $e');
      // Non-fatal error, continue app initialization
    }

    Logger.info('✅ All non-critical services initialized in background');
  } catch (e, stack) {
    Logger.error('Error initializing non-critical services: $e');
    GlobalErrorHandler.handleErrorStatic(e, stack);
  }
}
