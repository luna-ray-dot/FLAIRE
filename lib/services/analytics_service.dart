import 'dart:async';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../core/result/result.dart';
import '../core/error/error_handler.dart';
import '../utils/logger.dart';

/// Comprehensive analytics service with Firebase Analytics and custom tracking
class AnalyticsService {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  final FirebaseCrashlytics _crashlytics = FirebaseCrashlytics.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();

  bool _isInitialized = false;
  String? _currentUserId;

  // Event names
  static const String studySessionStarted = 'study_session_started';
  static const String studySessionCompleted = 'study_session_completed';
  static const String flashcardReviewed = 'flashcard_reviewed';
  static const String examStarted = 'exam_started';
  static const String examCompleted = 'exam_completed';
  static const String documentUploaded = 'document_uploaded';
  static const String aiChatMessage = 'ai_chat_message';
  static const String battleJoined = 'battle_joined';
  static const String achievementUnlocked = 'achievement_unlocked';
  static const String appOpened = 'app_opened';
  static const String screenViewed = 'screen_viewed';
  static const String errorOccurred = 'error_occurred';

  /// Initialize the analytics service
  Future<Result<void>> initialize() async {
    try {
      if (_isInitialized) {
        return Result.success(null);
      }

      // Set up crashlytics
      await _setupCrashlytics();

      // Set up analytics
      await _setupAnalytics();

      _isInitialized = true;
      Logger.info('Analytics service initialized successfully');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Initialize analytics service');
      return Result.error('Failed to initialize analytics service: $e');
    }
  }

  /// Set up Firebase Crashlytics
  Future<void> _setupCrashlytics() async {
    try {
      // Enable crashlytics collection
      await _crashlytics.setCrashlyticsCollectionEnabled(true);

      Logger.info('Crashlytics setup completed');
    } catch (e) {
      Logger.error('Error setting up crashlytics: $e');
    }
  }

  /// Set up Firebase Analytics
  Future<void> _setupAnalytics() async {
    try {
      // Set analytics collection enabled
      await _analytics.setAnalyticsCollectionEnabled(true);

      // Get app version from package info
      String appVersion = '1.0.0';
      try {
        final packageInfo = await PackageInfo.fromPlatform();
        appVersion = packageInfo.version;
      } catch (e) {
        Logger.warning('Could not get package info, using default version: $e');
      }

      // Set default event parameters
      await _analytics.setDefaultEventParameters({
        'app_version': appVersion,
        'platform': 'flutter',
      });

      Logger.info('Analytics setup completed with version: $appVersion');
    } catch (e) {
      Logger.error('Error setting up analytics: $e');
    }
  }

  /// Set user ID for analytics
  Future<Result<void>> setUserId(String userId) async {
    try {
      _currentUserId = userId;
      await _analytics.setUserId(id: userId);
      await _crashlytics.setUserIdentifier(userId);

      Logger.info('User ID set for analytics: $userId');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Set user ID');
      return Result.error('Failed to set user ID: $e');
    }
  }

  /// Set user properties
  Future<Result<void>> setUserProperties(
      Map<String, dynamic> properties) async {
    try {
      // Set Firebase Analytics user properties
      for (final entry in properties.entries) {
        await _analytics.setUserProperty(
          name: entry.key,
          value: entry.value?.toString(),
        );
      }

      // Save to Firestore for custom analytics
      if (_currentUserId != null) {
        await _firestore.collection('user_analytics').doc(_currentUserId).set({
          'properties': properties,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      Logger.info('User properties set: ${properties.keys.join(', ')}');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Set user properties');
      return Result.error('Failed to set user properties: $e');
    }
  }

  /// Log custom event
  Future<Result<void>> logEvent({
    required String eventName,
    Map<String, dynamic>? parameters,
  }) async {
    try {
      // Add common parameters
      final eventParams = <String, dynamic>{
        'timestamp': DateTime.now().toIso8601String(),
        'user_id': _currentUserId,
        ...?parameters,
      };

      // Log to Firebase Analytics
      await _analytics.logEvent(
        name: eventName,
        parameters:
            eventParams.map((key, value) => MapEntry(key, value as Object)),
      );

      // Log to custom Firestore collection
      await _logToFirestore(eventName, eventParams);

      Logger.info('Event logged: $eventName');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Log event');
      return Result.error('Failed to log event: $e');
    }
  }

  /// Log to Firestore for custom analytics
  Future<void> _logToFirestore(
      String eventName, Map<String, dynamic> parameters) async {
    try {
      await _firestore.collection('analytics_events').add({
        'event_name': eventName,
        'parameters': parameters,
        'user_id': _currentUserId,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error logging to Firestore: $e');
    }
  }

  /// Log screen view
  Future<Result<void>> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    try {
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenClass,
      );

      await logEvent(
        eventName: screenViewed,
        parameters: {
          'screen_name': screenName,
          'screen_class': screenClass,
        },
      );

      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Log screen view');
      return Result.error('Failed to log screen view: $e');
    }
  }

  /// Log study session started
  Future<Result<void>> logStudySessionStarted({
    required String sessionId,
    required String subject,
    required String sessionType,
  }) async {
    return await logEvent(
      eventName: studySessionStarted,
      parameters: {
        'session_id': sessionId,
        'subject': subject,
        'session_type': sessionType,
      },
    );
  }

  /// Log study session completed
  Future<Result<void>> logStudySessionCompleted({
    required String sessionId,
    required String subject,
    required int cardsReviewed,
    required int correctAnswers,
    required Duration duration,
  }) async {
    return await logEvent(
      eventName: studySessionCompleted,
      parameters: {
        'session_id': sessionId,
        'subject': subject,
        'cards_reviewed': cardsReviewed,
        'correct_answers': correctAnswers,
        'accuracy': cardsReviewed > 0 ? (correctAnswers / cardsReviewed) : 0.0,
        'duration_seconds': duration.inSeconds,
      },
    );
  }

  /// Log flashcard review
  Future<Result<void>> logFlashcardReviewed({
    required String flashcardId,
    required String subject,
    required String difficulty,
    required bool wasCorrect,
    required int responseTime,
  }) async {
    return await logEvent(
      eventName: flashcardReviewed,
      parameters: {
        'flashcard_id': flashcardId,
        'subject': subject,
        'difficulty': difficulty,
        'was_correct': wasCorrect,
        'response_time_ms': responseTime,
      },
    );
  }

  /// Log exam started
  Future<Result<void>> logExamStarted({
    required String examId,
    required String subject,
    required String examType,
    required int questionCount,
  }) async {
    return await logEvent(
      eventName: examStarted,
      parameters: {
        'exam_id': examId,
        'subject': subject,
        'exam_type': examType,
        'question_count': questionCount,
      },
    );
  }

  /// Log exam completed
  Future<Result<void>> logExamCompleted({
    required String examId,
    required String subject,
    required int score,
    required int totalQuestions,
    required Duration duration,
  }) async {
    return await logEvent(
      eventName: examCompleted,
      parameters: {
        'exam_id': examId,
        'subject': subject,
        'score': score,
        'total_questions': totalQuestions,
        'percentage': totalQuestions > 0 ? (score / totalQuestions) * 100 : 0.0,
        'duration_seconds': duration.inSeconds,
      },
    );
  }

  /// Log document upload
  Future<Result<void>> logDocumentUploaded({
    required String documentId,
    required String fileName,
    required String fileType,
    required int fileSize,
    required String subject,
  }) async {
    return await logEvent(
      eventName: documentUploaded,
      parameters: {
        'document_id': documentId,
        'file_name': fileName,
        'file_type': fileType,
        'file_size_bytes': fileSize,
        'subject': subject,
      },
    );
  }

  /// Log AI chat message
  Future<Result<void>> logAiChatMessage({
    required String messageId,
    required String messageType, // 'user' or 'ai'
    required int messageLength,
    required String? subject,
  }) async {
    return await logEvent(
      eventName: aiChatMessage,
      parameters: {
        'message_id': messageId,
        'message_type': messageType,
        'message_length': messageLength,
        'subject': subject,
      },
    );
  }

  /// Log battle joined
  Future<Result<void>> logBattleJoined({
    required String battleId,
    required String battleType,
    required String subject,
  }) async {
    return await logEvent(
      eventName: battleJoined,
      parameters: {
        'battle_id': battleId,
        'battle_type': battleType,
        'subject': subject,
      },
    );
  }

  /// Log achievement unlocked
  Future<Result<void>> logAchievementUnlocked({
    required String achievementId,
    required String achievementName,
    required String achievementType,
  }) async {
    return await logEvent(
      eventName: achievementUnlocked,
      parameters: {
        'achievement_id': achievementId,
        'achievement_name': achievementName,
        'achievement_type': achievementType,
      },
    );
  }

  /// Log app opened
  Future<Result<void>> logAppOpened() async {
    return await logEvent(
      eventName: appOpened,
      parameters: {
        'session_start': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Log error
  Future<Result<void>> logError({
    required String errorType,
    required String errorMessage,
    String? stackTrace,
    Map<String, dynamic>? context,
  }) async {
    try {
      // Log to Crashlytics
      if (context != null) {
        for (final entry in context.entries) {
          await _crashlytics.setCustomKey('ctx_${entry.key}', entry.value);
        }
      }
      await _crashlytics.recordError(
        errorMessage,
        stackTrace != null ? StackTrace.fromString(stackTrace) : null,
      );

      // Log to custom analytics
      await logEvent(
        eventName: errorOccurred,
        parameters: {
          'error_type': errorType,
          'error_message': errorMessage,
          'stack_trace': stackTrace,
          'context': context,
        },
      );

      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Log error');
      return Result.error('Failed to log error: $e');
    }
  }

  /// Get user analytics data
  Future<Result<Map<String, dynamic>>> getUserAnalytics(String userId) async {
    try {
      final doc =
          await _firestore.collection('user_analytics').doc(userId).get();

      if (!doc.exists) {
        return Result.success({});
      }

      return Result.success(doc.data() ?? {});
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get user analytics');
      return Result.error('Failed to get user analytics: $e');
    }
  }

  /// Get study session analytics
  Future<Result<List<Map<String, dynamic>>>> getStudySessionAnalytics({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final query = await _firestore
          .collection('analytics_events')
          .where('user_id', isEqualTo: userId)
          .where('event_name', isEqualTo: studySessionCompleted)
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .where('timestamp', isLessThanOrEqualTo: endDate)
          .orderBy('timestamp', descending: true)
          .get();

      final sessions = query.docs.map((doc) => doc.data()).toList();
      return Result.success(sessions);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get study session analytics');
      return Result.error('Failed to get study session analytics: $e');
    }
  }

  /// Get exam performance analytics
  Future<Result<List<Map<String, dynamic>>>> getExamPerformanceAnalytics({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final query = await _firestore
          .collection('analytics_events')
          .where('user_id', isEqualTo: userId)
          .where('event_name', isEqualTo: examCompleted)
          .where('timestamp', isGreaterThanOrEqualTo: startDate)
          .where('timestamp', isLessThanOrEqualTo: endDate)
          .orderBy('timestamp', descending: true)
          .get();

      final exams = query.docs.map((doc) => doc.data()).toList();
      return Result.success(exams);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Get exam performance analytics');
      return Result.error('Failed to get exam performance analytics: $e');
    }
  }

  /// Set conversion event
  Future<Result<void>> setConversionEvent({
    required String eventName,
    required double value,
    String? currency,
  }) async {
    try {
      await _analytics.logPurchase(
        currency: currency ?? 'USD',
        value: value,
        parameters: {
          'event_name': eventName,
        },
      );

      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Set conversion event');
      return Result.error('Failed to set conversion event: $e');
    }
  }

  /// Reset analytics data (for testing)
  Future<Result<void>> resetAnalytics() async {
    try {
      await _analytics.resetAnalyticsData();
      Logger.info('Analytics data reset');
      return Result.success(null);
    } catch (e) {
      _errorHandler.handleError(e, context: 'Reset analytics');
      return Result.error('Failed to reset analytics: $e');
    }
  }
}
