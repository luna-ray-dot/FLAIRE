import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import '../utils/logger.dart';

class ErrorHandlingService {
  factory ErrorHandlingService() => _instance;
  ErrorHandlingService._internal();
  static final ErrorHandlingService _instance =
      ErrorHandlingService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;

  // Error types
  static const String _networkError = 'NETWORK_ERROR';
  static const String _authError = 'AUTH_ERROR';
  static const String _validationError = 'VALIDATION_ERROR';
  static const String _serverError = 'SERVER_ERROR';
  static const String _unknownError = 'UNKNOWN_ERROR';

  // Handle and log errors
  Future<void> handleError({
    required dynamic error,
    required String context,
    StackTrace? stackTrace,
    Map<String, dynamic>? additionalData,
    bool shouldReport = true,
  }) async {
    try {
      // Log error locally
      Logger.error(
          'Error in $context: $error', 'ERROR_HANDLING', error, stackTrace);

      // Create error report
      final errorReport = ErrorReport(
        id: _generateErrorId(),
        context: context,
        errorType: _categorizeError(error),
        errorMessage: error.toString(),
        stackTrace: stackTrace?.toString(),
        additionalData: additionalData ?? {},
        timestamp: DateTime.now(),
        severity: _determineSeverity(error),
        userId: _getCurrentUserId(),
        deviceInfo: await _getDeviceInfo(),
        appVersion: _getAppVersion(),
      );

      // Save error to Firestore
      await _saveErrorReport(errorReport);

      // Report to Crashlytics if severe
      if (shouldReport && errorReport.severity == ErrorSeverity.critical) {
        // Attach context to Crashlytics via custom key before logging
        await _crashlytics.setCustomKey('error_context', context);
        await _crashlytics.recordError(error, stackTrace);
      }

      // Send to external monitoring service
      if (shouldReport) {
        await _sendToMonitoringService(errorReport);
      }
    } catch (e) {
      // Fallback error handling
      Logger.fatal('Error in error handling service: $e');
    }
  }

  // Handle specific error types
  Future<void> handleNetworkError({
    required String context,
    required String operation,
    Map<String, dynamic>? additionalData,
  }) async {
    await handleError(
      error: 'Network error during $operation',
      context: context,
      additionalData: {
        'operation': operation,
        'errorType': _networkError,
        ...?additionalData,
      },
    );
  }

  Future<void> handleAuthError({
    required String context,
    required String reason,
    Map<String, dynamic>? additionalData,
  }) async {
    await handleError(
      error: 'Authentication error: $reason',
      context: context,
      additionalData: {
        'reason': reason,
        'errorType': _authError,
        ...?additionalData,
      },
    );
  }

  Future<void> handleValidationError({
    required String context,
    required String field,
    required String message,
    Map<String, dynamic>? additionalData,
  }) async {
    await handleError(
      error: 'Validation error for $field: $message',
      context: context,
      additionalData: {
        'field': field,
        'message': message,
        'errorType': _validationError,
        ...?additionalData,
      },
    );
  }

  Future<void> handleServerError({
    required String context,
    required int statusCode,
    required String message,
    Map<String, dynamic>? additionalData,
  }) async {
    await handleError(
      error: 'Server error $statusCode: $message',
      context: context,
      additionalData: {
        'statusCode': statusCode,
        'message': message,
        'errorType': _serverError,
        ...?additionalData,
      },
    );
  }

  // Retry mechanism with exponential backoff
  Future<T> retryOperation<T>(
    Future<T> Function() operation, {
    int maxRetries = 3,
    Duration initialDelay = const Duration(seconds: 1),
    String? context,
  }) async {
    int attempt = 0;
    Duration delay = initialDelay;

    while (attempt < maxRetries) {
      try {
        return await operation();
      } catch (e) {
        attempt++;

        if (attempt >= maxRetries) {
          await handleError(
            error: e,
            context: context ?? 'Retry operation',
            additionalData: {
              'maxRetries': maxRetries,
              'attempts': attempt,
            },
          );
          rethrow;
        }

        Logger.warning(
            'Operation failed, retrying in ${delay.inSeconds}s (attempt $attempt/$maxRetries)');
        await Future.delayed(delay);
        delay = Duration(seconds: delay.inSeconds * 2); // Exponential backoff
      }
    }

    throw Exception('Operation failed after $maxRetries attempts');
  }

  // Circuit breaker pattern
  Future<T> executeWithCircuitBreaker<T>(
    Future<T> Function() operation, {
    required String operationName,
    int failureThreshold = 5,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    // This would be implemented with a proper circuit breaker
    // For now, just execute with timeout
    try {
      return await operation().timeout(timeout);
    } catch (e) {
      await handleError(
        error: e,
        context: 'Circuit breaker: $operationName',
        additionalData: {
          'operationName': operationName,
          'failureThreshold': failureThreshold,
        },
      );
      rethrow;
    }
  }

  // Graceful degradation
  Future<T?> executeWithFallback<T>(
    Future<T> Function() primaryOperation,
    Future<T> Function() fallbackOperation, {
    String? context,
  }) async {
    try {
      return await primaryOperation();
    } catch (e) {
      await handleError(
        error: e,
        context: context ?? 'Primary operation failed, using fallback',
        additionalData: {'fallbackUsed': true},
      );

      try {
        return await fallbackOperation();
      } catch (fallbackError) {
        await handleError(
          error: fallbackError,
          context: context ?? 'Fallback operation also failed',
          additionalData: {'fallbackFailed': true},
        );
        return null;
      }
    }
  }

  // Helper methods
  String _categorizeError(dynamic error) {
    final errorStr = error.toString().toLowerCase();
    if (errorStr.contains('network')) {
      return _networkError;
    }
    if (errorStr.contains('auth')) {
      return _authError;
    }
    if (errorStr.contains('validation')) {
      return _validationError;
    }
    if (errorStr.contains('server')) {
      return _serverError;
    }
    return _unknownError;
  }

  ErrorSeverity _determineSeverity(dynamic error) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('critical') || errorString.contains('fatal')) {
      return ErrorSeverity.critical;
    }

    if (errorString.contains('auth') || errorString.contains('permission')) {
      return ErrorSeverity.high;
    }

    if (errorString.contains('network') || errorString.contains('timeout')) {
      return ErrorSeverity.medium;
    }

    return ErrorSeverity.low;
  }

  String _generateErrorId() {
    return 'error_${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';
  }

  String? _getCurrentUserId() {
    // This would get the current user ID from your auth service
    return null;
  }

  Future<Map<String, dynamic>> _getDeviceInfo() async {
    // This would get device information
    return {
      'platform': 'flutter',
      'version': '1.0.0',
    };
  }

  String _getAppVersion() {
    // This would get the app version
    return '1.0.0';
  }

  Future<void> _saveErrorReport(ErrorReport errorReport) async {
    try {
      await _firestore
          .collection('error_reports')
          .doc(errorReport.id)
          .set(errorReport.toFirestore());
    } catch (e) {
      Logger.fatal('Failed to save error report: $e');
    }
  }

  Future<void> _sendToMonitoringService(ErrorReport errorReport) async {
    // This would send to external monitoring service like Sentry, Bugsnag, etc.
    Logger.info(
        'Sending error report to monitoring service: ${errorReport.id}');
  }

  // Get error statistics
  Future<Map<String, dynamic>> getErrorStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start =
          startDate ?? DateTime.now().subtract(const Duration(days: 7));
      final end = endDate ?? DateTime.now();

      final snapshot = await _firestore
          .collection('error_reports')
          .where('timestamp', isGreaterThanOrEqualTo: start)
          .where('timestamp', isLessThanOrEqualTo: end)
          .get();

      final errors =
          snapshot.docs.map((doc) => ErrorReport.fromFirestore(doc)).toList();

      final totalErrors = errors.length;
      final criticalErrors =
          errors.where((e) => e.severity == ErrorSeverity.critical).length;
      final highErrors =
          errors.where((e) => e.severity == ErrorSeverity.high).length;
      final mediumErrors =
          errors.where((e) => e.severity == ErrorSeverity.medium).length;
      final lowErrors =
          errors.where((e) => e.severity == ErrorSeverity.low).length;

      final errorTypes = <String, int>{};
      for (final error in errors) {
        errorTypes[error.errorType] = (errorTypes[error.errorType] ?? 0) + 1;
      }

      return {
        'totalErrors': totalErrors,
        'criticalErrors': criticalErrors,
        'highErrors': highErrors,
        'mediumErrors': mediumErrors,
        'lowErrors': lowErrors,
        'errorTypes': errorTypes,
        'period': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        },
      };
    } catch (e) {
      Logger.error('Error getting error statistics: $e');
      return {};
    }
  }
}

// Error report model
class ErrorReport {
  ErrorReport({
    required this.id,
    required this.context,
    required this.errorType,
    required this.errorMessage,
    this.stackTrace,
    required this.additionalData,
    required this.timestamp,
    required this.severity,
    this.userId,
    required this.deviceInfo,
    required this.appVersion,
  });

  factory ErrorReport.fromFirestore(DocumentSnapshot doc) {
    final Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return ErrorReport(
      id: doc.id,
      context: data['context'] ?? '',
      errorType: data['errorType'] ?? 'UNKNOWN_ERROR',
      errorMessage: data['errorMessage'] ?? '',
      stackTrace: data['stackTrace'],
      additionalData: Map<String, dynamic>.from(data['additionalData'] ?? {}),
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      severity: ErrorSeverity.values.firstWhere(
        (severity) => severity.toString().split('.').last == data['severity'],
        orElse: () => ErrorSeverity.low,
      ),
      userId: data['userId'],
      deviceInfo: Map<String, dynamic>.from(data['deviceInfo'] ?? {}),
      appVersion: data['appVersion'] ?? '1.0.0',
    );
  }
  final String id;
  final String context;
  final String errorType;
  final String errorMessage;
  final String? stackTrace;
  final Map<String, dynamic> additionalData;
  final DateTime timestamp;
  final ErrorSeverity severity;
  final String? userId;
  final Map<String, dynamic> deviceInfo;
  final String appVersion;

  Map<String, dynamic> toFirestore() {
    return {
      'context': context,
      'errorType': errorType,
      'errorMessage': errorMessage,
      'stackTrace': stackTrace,
      'additionalData': additionalData,
      'timestamp': Timestamp.fromDate(timestamp),
      'severity': severity.toString().split('.').last,
      'userId': userId,
      'deviceInfo': deviceInfo,
      'appVersion': appVersion,
    };
  }
}

enum ErrorSeverity {
  low,
  medium,
  high,
  critical,
}
