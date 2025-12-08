import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Error Monitoring Service
///
/// Integrates with Firebase Crashlytics and custom error tracking
/// for comprehensive error monitoring and alerting
class ErrorMonitoringService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  static final ErrorMonitoringService _instance =
      ErrorMonitoringService._internal();
  factory ErrorMonitoringService() => _instance;
  ErrorMonitoringService._internal();

  /// Initialize error monitoring
  Future<void> initialize() async {
    // Configure Crashlytics
    await _crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);

    // Set user identifier for tracking
    final userId = _auth.currentUser?.uid;
    if (userId != null) {
      await _crashlytics.setUserIdentifier(userId);
    }

    // Setup Flutter error handling
    FlutterError.onError = (details) {
      _crashlytics.recordFlutterFatalError(details);
      _logError(
        error: details.exception,
        stackTrace: details.stack,
        fatal: true,
        context: 'FlutterError',
      );
    };

    // Setup Platform error handling
    PlatformDispatcher.instance.onError = (error, stack) {
      _crashlytics.recordError(error, stack, fatal: true);
      _logError(
        error: error,
        stackTrace: stack,
        fatal: true,
        context: 'PlatformError',
      );
      return true;
    };
  }

  /// Log non-fatal error
  Future<void> logError({
    required Object error,
    StackTrace? stackTrace,
    String? context,
    Map<String, dynamic>? metadata,
  }) async {
    await _logError(
      error: error,
      stackTrace: stackTrace,
      fatal: false,
      context: context,
      metadata: metadata,
    );
  }

  /// Log fatal error
  Future<void> logFatalError({
    required Object error,
    StackTrace? stackTrace,
    String? context,
    Map<String, dynamic>? metadata,
  }) async {
    await _logError(
      error: error,
      stackTrace: stackTrace,
      fatal: true,
      context: context,
      metadata: metadata,
    );
  }

  /// Internal error logging
  Future<void> _logError({
    required Object error,
    StackTrace? stackTrace,
    required bool fatal,
    String? context,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Log to Crashlytics
      await _crashlytics.recordError(
        error,
        stackTrace,
        fatal: fatal,
        information: [
          if (context != null) 'Context: $context',
          if (metadata != null) 'Metadata: ${metadata.toString()}',
        ],
      );

      // Log to Firestore for analytics
      final userId = _auth.currentUser?.uid ?? 'anonymous';
      await _firestore.collection('error_logs').add({
        'userId': userId,
        'error': error.toString(),
        'stackTrace': stackTrace?.toString(),
        'fatal': fatal,
        'context': context,
        'metadata': metadata,
        'timestamp': FieldValue.serverTimestamp(),
        'platform': defaultTargetPlatform.toString(),
      });

      // Print to console in debug mode
      if (kDebugMode) {
        print('🚨 ${fatal ? "FATAL" : "ERROR"}: $error');
        if (context != null) print('   Context: $context');
        if (metadata != null) print('   Metadata: $metadata');
        if (stackTrace != null) print('   Stack: $stackTrace');
      }
    } catch (e) {
      // Last resort: print to console
      print('❌ Failed to log error: $e');
      print('   Original error: $error');
    }
  }

  /// Log podcast generation error
  Future<void> logPodcastError({
    required String podcastId,
    required String stage,
    required Object error,
    StackTrace? stackTrace,
    Map<String, dynamic>? metadata,
  }) async {
    await logError(
      error: error,
      stackTrace: stackTrace,
      context: 'PodcastGeneration',
      metadata: {
        'podcastId': podcastId,
        'stage': stage,
        ...?metadata,
      },
    );
  }

  /// Log API error
  Future<void> logAPIError({
    required String apiName,
    required String endpoint,
    required int statusCode,
    required Object error,
    StackTrace? stackTrace,
  }) async {
    await logError(
      error: error,
      stackTrace: stackTrace,
      context: 'APIError',
      metadata: {
        'apiName': apiName,
        'endpoint': endpoint,
        'statusCode': statusCode,
      },
    );
  }

  /// Log rate limit error
  Future<void> logRateLimitError({
    required String resource,
    required int limit,
    required int current,
  }) async {
    await logError(
      error: 'Rate limit exceeded',
      context: 'RateLimiting',
      metadata: {
        'resource': resource,
        'limit': limit,
        'current': current,
      },
    );
  }

  /// Set custom key for tracking
  Future<void> setCustomKey(String key, dynamic value) async {
    await _crashlytics.setCustomKey(key, value);
  }

  /// Log custom event
  Future<void> logEvent(String event, Map<String, dynamic>? parameters) async {
    if (kDebugMode) {
      print('📊 Event: $event ${parameters ?? ""}');
    }
  }

  /// Get error statistics
  Future<Map<String, dynamic>> getErrorStats({
    Duration? timeWindow,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    final cutoff = timeWindow != null
        ? DateTime.now().subtract(timeWindow)
        : DateTime.now().subtract(const Duration(days: 7));

    final snapshot = await _firestore
        .collection('error_logs')
        .where('userId', isEqualTo: userId)
        .where('timestamp', isGreaterThan: Timestamp.fromDate(cutoff))
        .get();

    final errors = snapshot.docs.map((doc) => doc.data()).toList();

    return {
      'totalErrors': errors.length,
      'fatalErrors': errors.where((e) => e['fatal'] == true).length,
      'nonFatalErrors': errors.where((e) => e['fatal'] == false).length,
      'errorsByContext': _groupBy(errors, 'context'),
      'recentErrors': errors.take(10).toList(),
    };
  }

  Map<String, int> _groupBy(List<Map<String, dynamic>> items, String key) {
    final result = <String, int>{};
    for (final item in items) {
      final value = item[key]?.toString() ?? 'unknown';
      result[value] = (result[value] ?? 0) + 1;
    }
    return result;
  }
}
