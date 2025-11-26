import 'dart:async';
import 'dart:io';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import '../core/result/result.dart';
import '../utils/logger.dart';

/// Comprehensive error tracking service with Firebase Crashlytics
class ErrorTrackingService {
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isInitialized = false;
  String? _currentUserId;
  Map<String, dynamic> _userContext = {};
  Map<String, dynamic> _appContext = {};

  // Error categories
  static const String authenticationError = 'authentication_error';
  static const String networkError = 'network_error';
  static const String databaseError = 'database_error';
  static const String aiServiceError = 'ai_service_error';
  static const String fileUploadError = 'file_upload_error';
  static const String examError = 'exam_error';
  static const String studySessionError = 'study_session_error';
  static const String uiError = 'ui_error';
  static const String unknownError = 'unknown_error';

  /// Initialize the error tracking service
  Future<Result<void>> initialize() async {
    try {
      if (_isInitialized) {
        return Result.success(null);
      }

      // Set up Crashlytics
      await _setupCrashlytics();

      // Set up error handlers
      await _setupErrorHandlers();

      // Collect app context
      await _collectAppContext();

      _isInitialized = true;
      Logger.info('Error tracking service initialized successfully');
      return Result.success(null);
    } catch (e) {
      Logger.error('Failed to initialize error tracking service: $e');
      return Result.error('Failed to initialize error tracking service: $e');
    }
  }

  /// Set up Firebase Crashlytics
  Future<void> _setupCrashlytics() async {
    try {
      // Enable crashlytics collection
      await _crashlytics.setCrashlyticsCollectionEnabled(true);

      Logger.info('Crashlytics setup completed');
    } catch (e) {
      Logger.error('Error setting up Crashlytics: $e');
    }
  }

  /// Set up error handlers
  Future<void> _setupErrorHandlers() async {
    try {
      // Hook into your app flows to call recordError on failure paths as needed.

      Logger.info('Error handlers setup completed');
    } catch (e) {
      Logger.error('Error setting up error handlers: $e');
    }
  }

  /// Collect app context information
  Future<void> _collectAppContext() async {
    try {
      // Get package info
      final packageInfo = await PackageInfo.fromPlatform();
      _appContext = {
        'app_name': packageInfo.appName,
        'package_name': packageInfo.packageName,
        'version': packageInfo.version,
        'build_number': packageInfo.buildNumber,
        'build_signature': packageInfo.buildSignature,
      };

      // Get device info
      final deviceInfo = DeviceInfoPlugin();
      if (Platform.isAndroid) {
        final androidInfo = await deviceInfo.androidInfo;
        _appContext.addAll({
          'platform': 'android',
          'device_model': androidInfo.model,
          'device_brand': androidInfo.brand,
          'android_version': androidInfo.version.release,
          'android_sdk': androidInfo.version.sdkInt,
        });
      } else if (Platform.isIOS) {
        final iosInfo = await deviceInfo.iosInfo;
        _appContext.addAll({
          'platform': 'ios',
          'device_model': iosInfo.model,
          'device_name': iosInfo.name,
          'ios_version': iosInfo.systemVersion,
          'ios_version_major': iosInfo.systemVersion.split('.').first,
        });
      }

      // Set app context in Crashlytics
      await _crashlytics.setCustomKey('app_context', _appContext.toString());

      Logger.info('App context collected and set');
    } catch (e) {
      Logger.error('Error collecting app context: $e');
    }
  }

  /// Set user context
  Future<Result<void>> setUserContext({
    required String userId,
    Map<String, dynamic>? additionalContext,
  }) async {
    try {
      _currentUserId = userId;
      _userContext = {
        'user_id': userId,
        'timestamp': DateTime.now().toIso8601String(),
        ...?additionalContext,
      };

      // Set user identifier in Crashlytics
      await _crashlytics.setUserIdentifier(userId);

      // Set user context as custom key
      await _crashlytics.setCustomKey('user_context', _userContext.toString());

      // Save to Firestore for custom analytics
      await _firestore.collection('user_contexts').doc(userId).set({
        'context': _userContext,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Logger.info('User context set for: $userId');
      return Result.success(null);
    } catch (e) {
      Logger.error('Error setting user context: $e');
      return Result.error('Failed to set user context: $e');
    }
  }

  /// Record error
  Future<Result<void>> recordError({
    required dynamic error,
    StackTrace? stackTrace,
    String? context,
    bool fatal = false,
    String? category,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      // Prepare error data
      final errorData = {
        'error': error.toString(),
        'context': context,
        'category': category ?? _categorizeError(error),
        'fatal': fatal,
        'timestamp': DateTime.now().toIso8601String(),
        'user_id': _currentUserId,
        'app_context': _appContext,
        'user_context': _userContext,
        'additional_data': additionalData,
      };

      // Record in Crashlytics
      // Push context/category as custom keys prior to recording the error
      if (context != null) {
        await _crashlytics.setCustomKey('error_context', context);
      }
      if (category != null) {
        await _crashlytics.setCustomKey('error_category', category);
      }
      await _crashlytics.recordError(
        error,
        stackTrace ?? StackTrace.current,
        fatal: fatal,
      );

      // Set custom keys for additional context
      if (additionalData != null) {
        for (final entry in additionalData.entries) {
          await _crashlytics.setCustomKey(entry.key, entry.value.toString());
        }
      }

      // Save to Firestore for custom analytics
      await _firestore.collection('error_logs').add({
        'error_data': errorData,
        'stack_trace': stackTrace?.toString(),
        'timestamp': FieldValue.serverTimestamp(),
      });

      Logger.error('Error recorded: ${error.toString()}');
      return Result.success(null);
    } catch (e) {
      Logger.error('Error recording error: $e');
      return Result.error('Failed to record error: $e');
    }
  }

  /// Record non-fatal error
  Future<Result<void>> recordNonFatalError({
    required dynamic error,
    StackTrace? stackTrace,
    String? context,
    String? category,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: context,
      fatal: false,
      category: category,
      additionalData: additionalData,
    );
  }

  /// Record fatal error
  Future<Result<void>> recordFatalError({
    required dynamic error,
    StackTrace? stackTrace,
    String? context,
    String? category,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: context,
      fatal: true,
      category: category,
      additionalData: additionalData,
    );
  }

  /// Record authentication error
  Future<Result<void>> recordAuthenticationError({
    required dynamic error,
    StackTrace? stackTrace,
    required String operation,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: 'Authentication: $operation',
      category: authenticationError,
      additionalData: {
        'operation': operation,
        ...?additionalData,
      },
    );
  }

  /// Record network error
  Future<Result<void>> recordNetworkError({
    required dynamic error,
    StackTrace? stackTrace,
    required String endpoint,
    required String method,
    int? statusCode,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: 'Network: $method $endpoint',
      category: networkError,
      additionalData: {
        'endpoint': endpoint,
        'method': method,
        'status_code': statusCode,
        ...?additionalData,
      },
    );
  }

  /// Record database error
  Future<Result<void>> recordDatabaseError({
    required dynamic error,
    StackTrace? stackTrace,
    required String operation,
    required String collection,
    String? documentId,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: 'Database: $operation $collection',
      category: databaseError,
      additionalData: {
        'operation': operation,
        'collection': collection,
        'document_id': documentId,
        ...?additionalData,
      },
    );
  }

  /// Record AI service error
  Future<Result<void>> recordAiServiceError({
    required dynamic error,
    StackTrace? stackTrace,
    required String service,
    required String operation,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: 'AI Service: $service $operation',
      category: aiServiceError,
      additionalData: {
        'service': service,
        'operation': operation,
        ...?additionalData,
      },
    );
  }

  /// Record file upload error
  Future<Result<void>> recordFileUploadError({
    required dynamic error,
    StackTrace? stackTrace,
    required String fileName,
    required String fileType,
    int? fileSize,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: 'File Upload: $fileName',
      category: fileUploadError,
      additionalData: {
        'file_name': fileName,
        'file_type': fileType,
        'file_size': fileSize,
        ...?additionalData,
      },
    );
  }

  /// Record exam error
  Future<Result<void>> recordExamError({
    required dynamic error,
    StackTrace? stackTrace,
    required String examId,
    required String operation,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: 'Exam: $operation $examId',
      category: examError,
      additionalData: {
        'exam_id': examId,
        'operation': operation,
        ...?additionalData,
      },
    );
  }

  /// Record study session error
  Future<Result<void>> recordStudySessionError({
    required dynamic error,
    StackTrace? stackTrace,
    required String sessionId,
    required String operation,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: 'Study Session: $operation $sessionId',
      category: studySessionError,
      additionalData: {
        'session_id': sessionId,
        'operation': operation,
        ...?additionalData,
      },
    );
  }

  /// Record UI error
  Future<Result<void>> recordUiError({
    required dynamic error,
    StackTrace? stackTrace,
    required String screen,
    required String widget,
    Map<String, dynamic>? additionalData,
  }) async {
    return await recordError(
      error: error,
      stackTrace: stackTrace,
      context: 'UI: $screen $widget',
      category: uiError,
      additionalData: {
        'screen': screen,
        'widget': widget,
        ...?additionalData,
      },
    );
  }

  /// Categorize error based on type
  String _categorizeError(dynamic error) {
    final errorString = error.toString().toLowerCase();

    if (errorString.contains('auth') ||
        errorString.contains('login') ||
        errorString.contains('signup')) {
      return authenticationError;
    } else if (errorString.contains('network') ||
        errorString.contains('connection') ||
        errorString.contains('timeout')) {
      return networkError;
    } else if (errorString.contains('firestore') ||
        errorString.contains('database') ||
        errorString.contains('collection')) {
      return databaseError;
    } else if (errorString.contains('ai') ||
        errorString.contains('chatgpt') ||
        errorString.contains('openai')) {
      return aiServiceError;
    } else if (errorString.contains('upload') ||
        errorString.contains('file') ||
        errorString.contains('storage')) {
      return fileUploadError;
    } else if (errorString.contains('exam') ||
        errorString.contains('test') ||
        errorString.contains('quiz')) {
      return examError;
    } else if (errorString.contains('study') ||
        errorString.contains('session') ||
        errorString.contains('flashcard')) {
      return studySessionError;
    } else if (errorString.contains('widget') ||
        errorString.contains('screen') ||
        errorString.contains('ui')) {
      return uiError;
    } else {
      return unknownError;
    }
  }

  /// Get error statistics
  Future<Result<Map<String, dynamic>>> getErrorStatistics({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final query = await _firestore
          .collection('error_logs')
          .where('error_data.user_id', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .where('timestamp', isLessThanOrEqualTo: endDate)
          .get();

      final errors = query.docs.map((doc) => doc.data()).toList();

      // Calculate statistics
      final totalErrors = errors.length;
      final fatalErrors =
          errors.where((e) => e['error_data']['fatal'] == true).length;
      final nonFatalErrors = totalErrors - fatalErrors;

      // Group by category
      final categoryCounts = <String, int>{};
      for (final error in errors) {
        final category =
            error['error_data']['category'] as String? ?? unknownError;
        categoryCounts[category] = (categoryCounts[category] ?? 0) + 1;
      }

      final statistics = {
        'total_errors': totalErrors,
        'fatal_errors': fatalErrors,
        'non_fatal_errors': nonFatalErrors,
        'category_counts': categoryCounts,
        'period': {
          'start_date': startDate.toIso8601String(),
          'end_date': endDate.toIso8601String(),
        },
      };

      return Result.success(statistics);
    } catch (e) {
      Logger.error('Error getting error statistics: $e');
      return Result.error('Failed to get error statistics: $e');
    }
  }

  /// Clear error logs (for testing or user privacy requests)
  /// Use sparingly - consider archiving for debugging if issues recur
  Future<Result<void>> clearErrorLogs() async {
    try {
      await _firestore
          .collection('error_logs')
          .where('error_data.user_id', isEqualTo: _currentUserId)
          .get()
          .then((snapshot) {
        for (final doc in snapshot.docs) {
          doc.reference.delete();
        }
      });

      Logger.info('Error logs cleared for user: $_currentUserId');
      return Result.success(null);
    } catch (e) {
      Logger.error('Error clearing error logs: $e');
      return Result.error('Failed to clear error logs: $e');
    }
  }

  /// Set custom key for additional context
  Future<Result<void>> setCustomKey(String key, String value) async {
    try {
      await _crashlytics.setCustomKey(key, value);
      return Result.success(null);
    } catch (e) {
      Logger.error('Error setting custom key: $e');
      return Result.error('Failed to set custom key: $e');
    }
  }

  /// Log breadcrumb for debugging
  Future<Result<void>> logBreadcrumb(String message) async {
    try {
      await _crashlytics.log(message);
      return Result.success(null);
    } catch (e) {
      Logger.error('Error logging breadcrumb: $e');
      return Result.error('Failed to log breadcrumb: $e');
    }
  }
}
