import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import '../services/haptic_feedback_service.dart';
import 'environment_config.dart';

/// Global Error Handler
/// Provides centralized error handling, crash reporting, and user-friendly messages
class GlobalErrorHandler {
  static final GlobalErrorHandler _instance = GlobalErrorHandler._internal();
  factory GlobalErrorHandler() => _instance;
  GlobalErrorHandler._internal();

  bool _initialized = false;
  final List<ErrorRecord> _errorLog = [];
  static const int _maxErrorLogSize = 100;

  // ============================================================================
  // INITIALIZATION
  // ============================================================================

  /// Initialize global error handling
  Future<void> initialize() async {
    if (_initialized) return;

    // Flutter framework errors
    FlutterError.onError = (FlutterErrorDetails details) {
      _handleFlutterError(details);
    };

    // Async errors
    PlatformDispatcher.instance.onError = (error, stack) {
      _handlePlatformError(error, stack);
      return true;
    };

    // Initialize Crashlytics if enabled
    if (EnvironmentConfig.crashlyticsEnabled && !kDebugMode) {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
    }

    _initialized = true;
    debugPrint('✅ Global error handler initialized');
  }

  // ============================================================================
  // ERROR HANDLING
  // ============================================================================

  void _handleFlutterError(FlutterErrorDetails details) {
    _logError(
      error: details.exception,
      stackTrace: details.stack,
      context: details.context?.toString() ?? 'Flutter Error',
      isFatal: true,
    );

    // Report to Crashlytics in production
    if (!kDebugMode && EnvironmentConfig.crashlyticsEnabled) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    }
  }

  void _handlePlatformError(Object error, StackTrace stack) {
    _logError(
      error: error,
      stackTrace: stack,
      context: 'Platform Error',
      isFatal: false,
    );

    // Report to Crashlytics in production
    if (!kDebugMode && EnvironmentConfig.crashlyticsEnabled) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
    }
  }

  /// Log an error with context
  void _logError({
    required Object error,
    StackTrace? stackTrace,
    required String context,
    required bool isFatal,
  }) {
    final record = ErrorRecord(
      error: error.toString(),
      stackTrace: stackTrace?.toString() ?? '',
      context: context,
      timestamp: DateTime.now(),
      isFatal: isFatal,
    );

    _errorLog.add(record);
    if (_errorLog.length > _maxErrorLogSize) {
      _errorLog.removeAt(0);
    }

    if (kDebugMode) {
      debugPrint('❌ [$context] $error');
      if (stackTrace != null) {
        debugPrint(stackTrace.toString());
      }
    }
  }

  // ============================================================================
  // PUBLIC API
  // ============================================================================

  /// Report a non-fatal error
  void reportError(Object error, {StackTrace? stackTrace, String? context}) {
    _logError(
      error: error,
      stackTrace: stackTrace,
      context: context ?? 'App Error',
      isFatal: false,
    );

    if (!kDebugMode && EnvironmentConfig.crashlyticsEnabled) {
      FirebaseCrashlytics.instance.recordError(
        error,
        stackTrace ?? StackTrace.current,
        reason: context,
        fatal: false,
      );
    }
  }

  /// Show user-friendly error with haptic feedback
  void showError(
    BuildContext context, {
    required String message,
    String? title,
    Duration duration = const Duration(seconds: 4),
    VoidCallback? onRetry,
  }) {
    HapticFeedbackService().error();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  Text(message),
                ],
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  onRetry();
                },
                child: const Text(
                  'RETRY',
                  style: TextStyle(color: Colors.white),
                ),
              ),
          ],
        ),
        backgroundColor: Colors.red.shade700,
        duration: duration,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show network error with retry option
  void showNetworkError(BuildContext context, {VoidCallback? onRetry}) {
    showError(
      context,
      title: 'Connection Error',
      message: 'Please check your internet connection and try again.',
      onRetry: onRetry,
    );
  }

  /// Show timeout error
  void showTimeoutError(BuildContext context, {VoidCallback? onRetry}) {
    showError(
      context,
      title: 'Request Timeout',
      message: 'The server took too long to respond. Please try again.',
      onRetry: onRetry,
    );
  }

  /// Show authentication error
  void showAuthError(BuildContext context) {
    showError(
      context,
      title: 'Session Expired',
      message: 'Please sign in again to continue.',
    );
  }

  /// Show generic server error
  void showServerError(BuildContext context, {VoidCallback? onRetry}) {
    showError(
      context,
      title: 'Server Error',
      message: 'Something went wrong. Our team has been notified.',
      onRetry: onRetry,
    );
  }

  /// Show permission denied error
  void showPermissionError(BuildContext context, String permission) {
    showError(
      context,
      title: 'Permission Required',
      message: 'Please grant $permission permission to use this feature.',
    );
  }

  // ============================================================================
  // ERROR DIALOG
  // ============================================================================

  /// Show error dialog for critical errors
  Future<void> showErrorDialog(
    BuildContext context, {
    required String title,
    required String message,
    String? details,
    VoidCallback? onRetry,
  }) async {
    HapticFeedbackService().error();

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade700),
            const SizedBox(width: 12),
            Text(title),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (details != null && kDebugMode) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  details,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          if (onRetry != null)
            ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                onRetry();
              },
              child: const Text('Retry'),
            ),
        ],
      ),
    );
  }

  // ============================================================================
  // ERROR LOG
  // ============================================================================

  /// Get recent errors for debugging
  List<ErrorRecord> get recentErrors => List.unmodifiable(_errorLog);

  /// Clear error log
  void clearErrorLog() {
    _errorLog.clear();
  }

  // ============================================================================
  // USER IDENTIFICATION
  // ============================================================================

  /// Set user ID for crash reports
  Future<void> setUserId(String userId) async {
    if (EnvironmentConfig.crashlyticsEnabled) {
      await FirebaseCrashlytics.instance.setUserIdentifier(userId);
    }
  }

  /// Add custom key for crash reports
  Future<void> setCustomKey(String key, dynamic value) async {
    if (EnvironmentConfig.crashlyticsEnabled) {
      await FirebaseCrashlytics.instance.setCustomKey(key, value.toString());
    }
  }

  /// Log breadcrumb for debugging
  Future<void> logBreadcrumb(String message) async {
    if (EnvironmentConfig.crashlyticsEnabled) {
      await FirebaseCrashlytics.instance.log(message);
    }
  }
}

/// Error record for logging
class ErrorRecord {
  final String error;
  final String stackTrace;
  final String context;
  final DateTime timestamp;
  final bool isFatal;

  ErrorRecord({
    required this.error,
    required this.stackTrace,
    required this.context,
    required this.timestamp,
    required this.isFatal,
  });

  Map<String, dynamic> toJson() => {
        'error': error,
        'stackTrace': stackTrace,
        'context': context,
        'timestamp': timestamp.toIso8601String(),
        'isFatal': isFatal,
      };
}

/// Global instance
final globalErrorHandler = GlobalErrorHandler();
