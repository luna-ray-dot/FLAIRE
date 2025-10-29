import 'dart:isolate';
import 'package:flutter/foundation.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import '../../utils/logger.dart';

/// Global error handler for the Flaire app
/// Handles all uncaught exceptions and provides centralized error management
class GlobalErrorHandler {
  factory GlobalErrorHandler() => _instance;
  GlobalErrorHandler._internal();
  static final GlobalErrorHandler _instance = GlobalErrorHandler._internal();

  // Logger is a static class, no need to instantiate
  // Lazy-initialize Crashlytics to avoid accessing it before Firebase init
  FirebaseCrashlytics? _crashlytics;
  FirebaseCrashlytics get crashlytics {
    _crashlytics ??= FirebaseCrashlytics.instance;
    return _crashlytics!;
  }

  /// Initialize the global error handler
  void initialize() {
    // Handle Flutter framework errors
    FlutterError.onError = (FlutterErrorDetails details) {
      _handleFlutterError(details);
    };

    // Handle async errors
    PlatformDispatcher.instance.onError = (error, stack) {
      _handleAsyncError(error, stack);
      return true;
    };

    // Handle errors in isolates
    Isolate.current.addErrorListener(
      RawReceivePort((pair) async {
        final List<dynamic> errorAndStacktrace = pair;
        _handleIsolateError(
          errorAndStacktrace.first,
          errorAndStacktrace.last,
        );
      }).sendPort,
    );
  }

  /// Handle Flutter framework errors
  void _handleFlutterError(FlutterErrorDetails details) {
    Logger.error('Flutter Error: ${details.exception}', 'FLUTTER_ERROR',
        details.exception, details.stack);

    // Report to Crashlytics (only if Firebase initialized)
    try {
      crashlytics.recordFlutterFatalError(details);
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }

    // In debug mode, show the error
    if (kDebugMode) {
      FlutterError.presentError(details);
    }
  }

  /// Handle async errors
  void _handleAsyncError(Object error, StackTrace stackTrace) {
    Logger.error('Async Error: $error', 'ASYNC_ERROR', error, stackTrace);

    // Report to Crashlytics (only if Firebase initialized)
    try {
      crashlytics.recordError(error, stackTrace, fatal: true);
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }
  }

  /// Handle isolate errors
  void _handleIsolateError(dynamic error, dynamic stackTrace) {
    Logger.error('Isolate Error: $error', 'ISOLATE_ERROR', error, stackTrace);

    // Report to Crashlytics (only if Firebase initialized)
    try {
      crashlytics.recordError(error, stackTrace, fatal: true);
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }
  }

  /// Handle and log application errors
  void handleError(
    Object error, {
    StackTrace? stackTrace,
    String? context,
    bool fatal = false,
    Map<String, dynamic>? additionalData,
  }) {
    final errorMessage =
        context != null ? '$context: $error' : error.toString();

    Logger.error(errorMessage, 'APP_ERROR', error, stackTrace);

    try {
      // Add additional data to Crashlytics
      if (additionalData != null) {
        for (final entry in additionalData.entries) {
          crashlytics.setCustomKey(entry.key, entry.value);
        }
      }

      // Report to Crashlytics
      crashlytics.recordError(
        error,
        stackTrace,
        fatal: fatal,
      );
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }
  }

  /// Handle network errors specifically
  void handleNetworkError(
    Object error, {
    String? endpoint,
    String? method,
    int? statusCode,
    Map<String, dynamic>? requestData,
  }) {
    final additionalData = <String, dynamic>{
      'error_type': 'network_error',
      if (endpoint != null) 'endpoint': endpoint,
      if (method != null) 'method': method,
      if (statusCode != null) 'status_code': statusCode,
      if (requestData != null) 'request_data': requestData,
    };

    handleError(
      error,
      context: 'Network Error',
      additionalData: additionalData,
    );
  }

  /// Handle authentication errors specifically
  void handleAuthError(
    Object error, {
    String? userId,
    String? authMethod,
  }) {
    final additionalData = <String, dynamic>{
      'error_type': 'auth_error',
      if (userId != null) 'user_id': userId,
      if (authMethod != null) 'auth_method': authMethod,
    };

    handleError(
      error,
      context: 'Authentication Error',
      additionalData: additionalData,
    );
  }

  /// Handle file operation errors specifically
  void handleFileError(
    Object error, {
    String? fileName,
    String? operation,
    int? fileSize,
  }) {
    final additionalData = <String, dynamic>{
      'error_type': 'file_error',
      if (fileName != null) 'file_name': fileName,
      if (operation != null) 'operation': operation,
      if (fileSize != null) 'file_size': fileSize,
    };

    handleError(
      error,
      context: 'File Operation Error',
      additionalData: additionalData,
    );
  }

  /// Handle AI service errors specifically
  void handleAIError(
    Object error, {
    String? service,
    String? model,
    int? tokenCount,
  }) {
    final additionalData = <String, dynamic>{
      'error_type': 'ai_error',
      if (service != null) 'ai_service': service,
      if (model != null) 'ai_model': model,
      if (tokenCount != null) 'token_count': tokenCount,
    };

    handleError(
      error,
      context: 'AI Service Error',
      additionalData: additionalData,
    );
  }

  /// Set user context for error reporting
  void setUserContext(String userId, {String? email, String? displayName}) {
    try {
      crashlytics.setUserIdentifier(userId);
      if (email != null) {
        crashlytics.setCustomKey('user_email', email);
      }
      if (displayName != null) {
        crashlytics.setCustomKey('user_display_name', displayName);
      }
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }
  }

  /// Clear user context
  void clearUserContext() {
    try {
      crashlytics.setUserIdentifier('');
      crashlytics.setCustomKey('user_email', '');
      crashlytics.setCustomKey('user_display_name', '');
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }
  }

  /// Log a non-fatal error
  void logError(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    Map<String, dynamic>? additionalData,
  }) {
    Logger.warning(message, 'NON_FATAL_ERROR', error, stackTrace);

    try {
      if (additionalData != null) {
        for (final entry in additionalData.entries) {
          crashlytics.setCustomKey(entry.key, entry.value);
        }
      }

      crashlytics.recordError(
        error ?? message,
        stackTrace,
        fatal: false,
      );
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }
  }

  /// Log a warning
  void logWarning(
    String message, {
    Map<String, dynamic>? additionalData,
  }) {
    Logger.warning(message, 'WARNING');

    try {
      if (additionalData != null) {
        for (final entry in additionalData.entries) {
          crashlytics.setCustomKey(entry.key, entry.value);
        }
      }
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }
  }

  /// Log an info message
  void logInfo(
    String message, {
    Map<String, dynamic>? additionalData,
  }) {
    Logger.info(message, 'INFO');

    try {
      if (additionalData != null) {
        for (final entry in additionalData.entries) {
          crashlytics.setCustomKey(entry.key, entry.value);
        }
      }
    } catch (_) {
      // Firebase not initialized yet, skip Crashlytics
    }
  }
}
