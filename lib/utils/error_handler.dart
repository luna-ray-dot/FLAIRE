import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../config/environment_config.dart';

// ============================================================================
// GLOBAL ERROR HANDLER (Compatibility class for app initialization)
// ============================================================================

/// Global error handler for Flutter zone errors
/// Wraps runZonedGuarded for centralized error handling
class GlobalErrorHandler {
  /// Singleton pattern for compatibility with instance-based usage
  static final GlobalErrorHandler _instance = GlobalErrorHandler._internal();
  factory GlobalErrorHandler() => _instance;
  GlobalErrorHandler._internal();

  /// Run the app within an error-protected zone
  static T runZonedGuarded<T>(T Function() body) {
    late T result;
    runZonedGuardedImpl(
      () {
        result = body();
      },
      (error, stackTrace) {
        _handleErrorInternal(error, stackTrace);
      },
    );
    return result;
  }

  /// Run the app with async support within an error-protected zone
  static Future<void> runZonedGuardedAsync(Future<void> Function() body) async {
    await runZonedGuardedImpl(
      () async {
        await body();
      },
      (error, stackTrace) {
        _handleErrorInternal(error, stackTrace);
      },
    );
  }

  static void _handleErrorInternal(Object error, StackTrace? stackTrace,
      {String? context,
      bool fatal = false,
      String? service,
      String? model,
      String? authMethod,
      String? operation,
      String? fileName,
      Map<String, dynamic>? additionalData}) {
    if (EnvironmentConfig.isDevelopment) {
      print(
          'GlobalErrorHandler caught error${context != null ? ' in $context' : ''}: $error');
      if (stackTrace != null) print('Stack trace: $stackTrace');
      if (fatal) print('FATAL ERROR');
      if (service != null) print('Service: $service');
      if (model != null) print('Model: $model');
    }
    // Log to crashlytics or other error tracking service in production
  }

  /// Instance method for error handling - supports both positional and named arguments
  /// Called as: GlobalErrorHandler().handleError(error, context: '...', fatal: true)
  void handleError(
    Object error, {
    String? context,
    bool fatal = false,
    Map<String, dynamic>? additionalData,
    String? service,
    String? model,
    String? authMethod,
    String? operation,
    String? fileName,
  }) {
    _handleErrorInternal(error, StackTrace.current,
        context: context,
        fatal: fatal,
        additionalData: additionalData,
        service: service,
        model: model,
        authMethod: authMethod,
        operation: operation,
        fileName: fileName);
  }

  /// Static method for error handling with explicit stackTrace
  static void handleErrorStatic(Object error, StackTrace stackTrace,
      {String? context, bool fatal = false}) {
    _handleErrorInternal(error, stackTrace, context: context, fatal: fatal);
  }

  /// Handle AI-specific errors
  void handleAIError(Object error,
      {String? context, String? service, String? model}) {
    _handleErrorInternal(error, StackTrace.current,
        context: context ?? 'AI operation', service: service, model: model);
  }

  /// Handle auth-specific errors
  void handleAuthError(Object error, {String? context, String? authMethod}) {
    _handleErrorInternal(error, StackTrace.current,
        context: context ?? 'Auth operation', authMethod: authMethod);
  }

  /// Handle file-specific errors
  void handleFileError(Object error,
      {String? context, String? operation, String? fileName, int? fileSize}) {
    _handleErrorInternal(error, StackTrace.current,
        context: context ?? 'File operation',
        operation: operation,
        fileName: fileName);
  }

  /// Handle network-specific errors
  void handleNetworkError(Object error,
      {String? context, String? endpoint, String? method, int? statusCode}) {
    _handleErrorInternal(error, StackTrace.current,
        context: context ?? 'Network operation',
        additionalData: {
          if (endpoint != null) 'endpoint': endpoint,
          if (method != null) 'method': method,
          if (statusCode != null) 'statusCode': statusCode,
        });
  }

  /// Log info message
  void logInfo(String message,
      {String? context, Map<String, dynamic>? additionalData}) {
    if (EnvironmentConfig.isDevelopment) {
      final extra = additionalData != null ? ' $additionalData' : '';
      print('INFO${context != null ? ' [$context]' : ''}: $message$extra');
    }
  }

  /// Log warning message
  void logWarning(String message,
      {String? context, Map<String, dynamic>? additionalData}) {
    if (EnvironmentConfig.isDevelopment) {
      final extra = additionalData != null ? ' $additionalData' : '';
      print('WARNING${context != null ? ' [$context]' : ''}: $message$extra');
    }
  }

  /// Set user context for error reporting
  void setUserContext(
      {String? userId, String? email, Map<String, dynamic>? userData}) {
    // Store user context for error reporting (would integrate with Crashlytics/Sentry)
    if (EnvironmentConfig.isDevelopment && userId != null) {
      print('Setting user context: $userId');
    }
  }

  /// Initialize the global error handler (called at app startup)
  static void initialize() {
    FlutterError.onError = (FlutterErrorDetails details) {
      if (EnvironmentConfig.isDevelopment) {
        FlutterError.dumpErrorToConsole(details);
      }
      _handleErrorInternal(
          details.exception, details.stack ?? StackTrace.current,
          context: 'FlutterError');
    };
  }
}

/// Helper function to run code in a guarded zone
R runZonedGuardedImpl<R>(
    R Function() body, void Function(Object, StackTrace) onError) {
  late R result;
  runZonedGuarded(
    () {
      result = body();
    },
    onError,
  );
  return result;
}

// ============================================================================
// AI RESULT AND ERROR HANDLING
// ============================================================================

/// Result wrapper for AI operations with fallback support
class AIResult<T> {
  final T? data;
  final AppError? error;
  final bool usedFallback;
  final String? fallbackReason;

  AIResult.success(this.data)
      : error = null,
        usedFallback = false,
        fallbackReason = null;

  AIResult.fallback(this.data, this.fallbackReason)
      : error = null,
        usedFallback = true;

  AIResult.failure(this.error)
      : data = null,
        usedFallback = false,
        fallbackReason = null;

  bool get isSuccess => data != null && error == null;
  bool get isFailure => error != null;
}

class AppError {
  AppError({
    required this.code,
    required this.message,
    this.details,
    this.stackTrace,
  });

  final String code;
  final String message;
  final String? details;
  final StackTrace? stackTrace;

  @override
  String toString() {
    return 'AppError(code: $code, message: $message, details: $details)';
  }
}

class ErrorHandler {
  /// Show an error dialog/snackbar to the user
  static void show({
    required BuildContext context,
    required dynamic error,
    VoidCallback? onRetry,
    String? title,
  }) {
    final appError = handleError(error);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(appError.message),
        backgroundColor: Colors.red.shade700,
        action: onRetry != null
            ? SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  static AppError handleError(dynamic error, [StackTrace? stackTrace]) {
    if (EnvironmentConfig.isDevelopment) {
      print('Error: $error');
      print('StackTrace: $stackTrace');
    }

    if (error is AppError) {
      return error;
    }

    if (error is firebase_auth.FirebaseAuthException) {
      return _handleFirebaseAuthError(error);
    }

    if (error is FirebaseException) {
      return _handleFirebaseError(error);
    }

    if (error is FirebaseException && error.plugin == 'firebase_storage') {
      return _handleStorageError(error);
    }

    if (error is Exception) {
      return _handleGenericException(error);
    }

    return AppError(
      code: 'UNKNOWN_ERROR',
      message: 'An unknown error occurred',
      details: error.toString(),
      stackTrace: stackTrace,
    );
  }

  static AppError _handleFirebaseAuthError(
      firebase_auth.FirebaseAuthException error) {
    switch (error.code) {
      case 'weak-password':
        return AppError(
          code: 'WEAK_PASSWORD',
          message:
              'The password provided is too weak. Please choose a stronger password.',
        );
      case 'email-already-in-use':
        return AppError(
          code: 'EMAIL_ALREADY_IN_USE',
          message: 'An account already exists for this email address.',
        );
      case 'user-not-found':
        return AppError(
          code: 'USER_NOT_FOUND',
          message: 'No user found with this email address.',
        );
      case 'wrong-password':
        return AppError(
          code: 'WRONG_PASSWORD',
          message: 'Incorrect password. Please try again.',
        );
      case 'invalid-email':
        return AppError(
          code: 'INVALID_EMAIL',
          message: 'The email address is not valid.',
        );
      case 'user-disabled':
        return AppError(
          code: 'USER_DISABLED',
          message: 'This account has been disabled.',
        );
      case 'too-many-requests':
        return AppError(
          code: 'TOO_MANY_REQUESTS',
          message: 'Too many failed attempts. Please try again later.',
        );
      case 'operation-not-allowed':
        return AppError(
          code: 'OPERATION_NOT_ALLOWED',
          message: 'This operation is not allowed.',
        );
      case 'network-request-failed':
        return AppError(
          code: 'NETWORK_ERROR',
          message: 'Network error. Please check your internet connection.',
        );
      default:
        return AppError(
          code: 'AUTH_ERROR',
          message: 'Authentication error: ${error.message}',
        );
    }
  }

  static AppError _handleFirebaseError(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return AppError(
          code: 'PERMISSION_DENIED',
          message: 'You don\'t have permission to perform this action.',
        );
      case 'unavailable':
        return AppError(
          code: 'SERVICE_UNAVAILABLE',
          message:
              'Service is temporarily unavailable. Please try again later.',
        );
      case 'deadline-exceeded':
        return AppError(
          code: 'TIMEOUT',
          message: 'Request timed out. Please try again.',
        );
      case 'resource-exhausted':
        return AppError(
          code: 'QUOTA_EXCEEDED',
          message: 'Quota exceeded. Please try again later.',
        );
      case 'unauthenticated':
        return AppError(
          code: 'UNAUTHENTICATED',
          message: 'Please log in to continue.',
        );
      case 'not-found':
        return AppError(
          code: 'NOT_FOUND',
          message: 'The requested resource was not found.',
        );
      case 'already-exists':
        return AppError(
          code: 'ALREADY_EXISTS',
          message: 'This resource already exists.',
        );
      case 'failed-precondition':
        return AppError(
          code: 'FAILED_PRECONDITION',
          message: 'Operation failed due to a precondition.',
        );
      case 'aborted':
        return AppError(
          code: 'ABORTED',
          message: 'Operation was aborted. Please try again.',
        );
      case 'out-of-range':
        return AppError(
          code: 'OUT_OF_RANGE',
          message: 'Value is out of range.',
        );
      case 'unimplemented':
        return AppError(
          code: 'UNIMPLEMENTED',
          message: 'This feature is not implemented yet.',
        );
      case 'internal':
        return AppError(
          code: 'INTERNAL_ERROR',
          message: 'Internal server error. Please try again later.',
        );
      case 'unavailable':
        return AppError(
          code: 'UNAVAILABLE',
          message: 'Service is unavailable. Please try again later.',
        );
      case 'data-loss':
        return AppError(
          code: 'DATA_LOSS',
          message: 'Data loss occurred. Please try again.',
        );
      default:
        return AppError(
          code: 'FIREBASE_ERROR',
          message: 'Firebase error: ${error.message}',
        );
    }
  }

  static AppError _handleStorageError(FirebaseException error) {
    switch (error.code) {
      case 'object-not-found':
        return AppError(
          code: 'FILE_NOT_FOUND',
          message: 'The requested file was not found.',
        );
      case 'bucket-not-found':
        return AppError(
          code: 'BUCKET_NOT_FOUND',
          message: 'Storage bucket not found.',
        );
      case 'project-not-found':
        return AppError(
          code: 'PROJECT_NOT_FOUND',
          message: 'Firebase project not found.',
        );
      case 'quota-exceeded':
        return AppError(
          code: 'QUOTA_EXCEEDED',
          message: 'Storage quota exceeded.',
        );
      case 'unauthenticated':
        return AppError(
          code: 'UNAUTHENTICATED',
          message: 'Please log in to upload files.',
        );
      case 'unauthorized':
        return AppError(
          code: 'UNAUTHORIZED',
          message: 'You don\'t have permission to upload files.',
        );
      case 'retry-limit-exceeded':
        return AppError(
          code: 'RETRY_LIMIT_EXCEEDED',
          message: 'Upload failed after multiple attempts.',
        );
      case 'invalid-checksum':
        return AppError(
          code: 'INVALID_CHECKSUM',
          message: 'File upload failed due to corruption.',
        );
      case 'cancelled':
        return AppError(
          code: 'CANCELLED',
          message: 'Upload was cancelled.',
        );
      case 'unknown':
        return AppError(
          code: 'UNKNOWN_STORAGE_ERROR',
          message: 'Unknown storage error occurred.',
        );
      default:
        return AppError(
          code: 'STORAGE_ERROR',
          message: 'Storage error: ${error.message}',
        );
    }
  }

  static AppError _handleGenericException(Exception error) {
    if (error.toString().contains('SocketException')) {
      return AppError(
        code: 'NETWORK_ERROR',
        message: 'Network error. Please check your internet connection.',
      );
    }

    if (error.toString().contains('TimeoutException')) {
      return AppError(
        code: 'TIMEOUT',
        message: 'Request timed out. Please try again.',
      );
    }

    if (error.toString().contains('FormatException')) {
      return AppError(
        code: 'FORMAT_ERROR',
        message: 'Invalid data format.',
      );
    }

    return AppError(
      code: 'GENERIC_ERROR',
      message: 'An error occurred: ${error.toString()}',
    );
  }

  static void showErrorSnackBar(BuildContext context, AppError error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.message),
        backgroundColor: Theme.of(context).colorScheme.error,
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  static void showErrorDialog(BuildContext context, AppError error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(error.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  static String getErrorMessage(AppError error) {
    return error.message;
  }

  static String getErrorCode(AppError error) {
    return error.code;
  }

  static bool isNetworkError(AppError error) {
    return error.code == 'NETWORK_ERROR' ||
        error.code == 'TIMEOUT' ||
        error.code == 'SERVICE_UNAVAILABLE';
  }

  static bool isAuthError(AppError error) {
    return error.code.startsWith('AUTH_') ||
        error.code == 'UNAUTHENTICATED' ||
        error.code == 'UNAUTHORIZED';
  }

  static bool isRetryableError(AppError error) {
    return isNetworkError(error) ||
        error.code == 'TIMEOUT' ||
        error.code == 'SERVICE_UNAVAILABLE' ||
        error.code == 'INTERNAL_ERROR';
  }

  // ============================================================
  // AI-SPECIFIC ERROR HANDLING (Enterprise Standardization)
  // ============================================================

  /// Handle AI API errors with specific categorization
  static AppError handleAIError(dynamic error, [StackTrace? stackTrace]) {
    if (EnvironmentConfig.isDevelopment) {
      print('AI Error: $error');
      print('StackTrace: $stackTrace');
    }

    final errorString = error.toString().toLowerCase();

    // Rate limiting / quota errors
    if (errorString.contains('rate limit') ||
        errorString.contains('429') ||
        errorString.contains('quota exceeded') ||
        errorString.contains('too many requests')) {
      return AppError(
        code: 'AI_RATE_LIMITED',
        message:
            'AI service is temporarily busy. Please wait a moment and try again.',
        details: error.toString(),
        stackTrace: stackTrace,
      );
    }

    // API key / authentication errors
    if (errorString.contains('401') ||
        errorString.contains('403') ||
        errorString.contains('unauthorized') ||
        errorString.contains('invalid api key') ||
        errorString.contains('authentication')) {
      return AppError(
        code: 'AI_AUTH_ERROR',
        message: 'AI service authentication failed. Please contact support.',
        details: error.toString(),
        stackTrace: stackTrace,
      );
    }

    // Content policy / safety errors
    if (errorString.contains('content policy') ||
        errorString.contains('safety') ||
        errorString.contains('blocked') ||
        errorString.contains('harmful')) {
      return AppError(
        code: 'AI_CONTENT_BLOCKED',
        message:
            'Content was blocked by AI safety filters. Please rephrase your request.',
        details: error.toString(),
        stackTrace: stackTrace,
      );
    }

    // Token limit errors
    if (errorString.contains('token') ||
        errorString.contains('context length') ||
        errorString.contains('too long')) {
      return AppError(
        code: 'AI_TOKEN_LIMIT',
        message: 'Request was too long. Please try with shorter content.',
        details: error.toString(),
        stackTrace: stackTrace,
      );
    }

    // Model availability errors
    if (errorString.contains('model') ||
        errorString.contains('unavailable') ||
        errorString.contains('503') ||
        errorString.contains('overloaded')) {
      return AppError(
        code: 'AI_MODEL_UNAVAILABLE',
        message: 'AI model is temporarily unavailable. Trying alternative...',
        details: error.toString(),
        stackTrace: stackTrace,
      );
    }

    // Network / timeout errors
    if (errorString.contains('timeout') ||
        errorString.contains('socket') ||
        errorString.contains('network') ||
        errorString.contains('connection')) {
      return AppError(
        code: 'AI_NETWORK_ERROR',
        message:
            'Network error connecting to AI service. Please check your connection.',
        details: error.toString(),
        stackTrace: stackTrace,
      );
    }

    // Malformed response errors
    if (errorString.contains('json') ||
        errorString.contains('parse') ||
        errorString.contains('format')) {
      return AppError(
        code: 'AI_PARSE_ERROR',
        message: 'AI response was malformed. Trying again...',
        details: error.toString(),
        stackTrace: stackTrace,
      );
    }

    // Default AI error
    return AppError(
      code: 'AI_ERROR',
      message: 'AI service encountered an error. Please try again.',
      details: error.toString(),
      stackTrace: stackTrace,
    );
  }

  /// Check if AI error is retryable
  static bool isAIRetryable(AppError error) {
    const retryableCodes = {
      'AI_RATE_LIMITED',
      'AI_MODEL_UNAVAILABLE',
      'AI_NETWORK_ERROR',
      'AI_PARSE_ERROR',
      'NETWORK_ERROR',
      'TIMEOUT',
    };
    return retryableCodes.contains(error.code);
  }

  /// Check if AI error should trigger fallback to alternative provider
  static bool shouldUseFallbackProvider(AppError error) {
    const fallbackCodes = {
      'AI_RATE_LIMITED',
      'AI_MODEL_UNAVAILABLE',
      'AI_AUTH_ERROR',
      'AI_TOKEN_LIMIT',
    };
    return fallbackCodes.contains(error.code);
  }

  /// Calculate retry delay with exponential backoff
  static Duration getRetryDelay(int attemptNumber,
      {Duration baseDelay = const Duration(seconds: 1)}) {
    // Exponential backoff: 1s, 2s, 4s, 8s, max 30s
    final multiplier = (1 << attemptNumber).clamp(1, 30);
    return baseDelay * multiplier;
  }

  /// Execute with retry logic (enterprise pattern)
  static Future<AIResult<T>> executeWithRetry<T>({
    required Future<T> Function() operation,
    required T Function() fallback,
    int maxRetries = 3,
    Duration baseDelay = const Duration(seconds: 1),
    String operationName = 'AI operation',
  }) async {
    AppError? lastError;

    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final result = await operation();
        return AIResult.success(result);
      } catch (e, stackTrace) {
        lastError = handleAIError(e, stackTrace);

        if (EnvironmentConfig.isDevelopment) {
          print(
              '$operationName attempt ${attempt + 1} failed: ${lastError.code}');
        }

        // Don't retry non-retryable errors
        if (!isAIRetryable(lastError)) {
          break;
        }

        // Don't wait after last attempt
        if (attempt < maxRetries) {
          final delay = getRetryDelay(attempt, baseDelay: baseDelay);
          await Future.delayed(delay);
        }
      }
    }

    // All retries exhausted, use fallback
    try {
      final fallbackResult = fallback();
      return AIResult.fallback(
        fallbackResult,
        'Used fallback after ${maxRetries + 1} attempts. Last error: ${lastError?.code ?? "unknown"}',
      );
    } catch (e) {
      return AIResult.failure(lastError ?? handleAIError(e));
    }
  }

  /// Execute with fallback provider (enterprise pattern)
  static Future<AIResult<T>> executeWithFallback<T>({
    required Future<T> Function() primary,
    required Future<T> Function() fallback,
    String primaryName = 'Primary AI',
    String fallbackName = 'Fallback AI',
  }) async {
    try {
      final result = await primary();
      return AIResult.success(result);
    } catch (e, stackTrace) {
      final primaryError = handleAIError(e, stackTrace);

      if (EnvironmentConfig.isDevelopment) {
        print(
            '$primaryName failed with ${primaryError.code}, trying $fallbackName...');
      }

      // Try fallback if primary fails
      if (shouldUseFallbackProvider(primaryError)) {
        try {
          final fallbackResult = await fallback();
          return AIResult.fallback(
            fallbackResult,
            '$primaryName failed (${primaryError.code}), used $fallbackName',
          );
        } catch (fallbackError, fallbackStack) {
          final fallbackAppError = handleAIError(fallbackError, fallbackStack);
          return AIResult.failure(AppError(
            code: 'AI_ALL_PROVIDERS_FAILED',
            message: 'All AI providers failed. Please try again later.',
            details:
                'Primary: ${primaryError.code}, Fallback: ${fallbackAppError.code}',
          ));
        }
      }

      return AIResult.failure(primaryError);
    }
  }
}
