/// Enterprise-grade Deep Link Handler Service
///
/// Handles deep linking from:
/// - Push notifications (Firebase Cloud Messaging)
/// - Local notifications
/// - External links (URL schemes)
/// - In-app navigation
///
/// Supports routing to:
/// - Flashcard study sessions
/// - Daily queue
/// - Specific achievements
/// - Timetable events
/// - Battle invitations
/// - Document upload results
library;

import 'dart:convert';
import 'package:flutter/material.dart';
import '../navigation/app_router.dart';
import '../utils/logger.dart';
import '../models/exam.dart';

/// Deep link types
enum DeepLinkType {
  flashcardSession,
  dailyQueue,
  achievement,
  timetableEvent,
  battleInvite,
  documentUpload,
  courseDetail,
  examReminder,
  reviewSession,
  unknown,
}

/// Deep link data model
class DeepLinkData {
  final DeepLinkType type;
  final Map<String, dynamic> parameters;

  DeepLinkData({
    required this.type,
    required this.parameters,
  });

  factory DeepLinkData.fromPayload(String payload) {
    try {
      final data = jsonDecode(payload) as Map<String, dynamic>;
      final typeString = data['type'] as String? ?? 'unknown';
      final type = DeepLinkType.values.firstWhere(
        (e) => e.name == typeString,
        orElse: () => DeepLinkType.unknown,
      );

      return DeepLinkData(
        type: type,
        parameters: data['params'] as Map<String, dynamic>? ?? {},
      );
    } catch (e) {
      Logger.error('Failed to parse deep link payload: $e');
      return DeepLinkData(
        type: DeepLinkType.unknown,
        parameters: {},
      );
    }
  }

  String toPayload() {
    return jsonEncode({
      'type': type.name,
      'params': parameters,
    });
  }
}

/// Deep Link Handler Service
class DeepLinkHandler {
  static final DeepLinkHandler _instance = DeepLinkHandler._internal();
  factory DeepLinkHandler() => _instance;
  DeepLinkHandler._internal();

  /// Global navigator key for navigation without context
  static GlobalKey<NavigatorState>? _navigatorKey;

  /// Set the navigator key during app initialization
  static void setNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
    Logger.info('Deep link navigator key set');
  }

  /// Handle deep link navigation
  Future<void> handleDeepLink(String payload) async {
    try {
      Logger.info('Handling deep link: $payload');

      final deepLink = DeepLinkData.fromPayload(payload);

      if (_navigatorKey?.currentContext == null) {
        Logger.warning('Navigator context not available, queuing deep link');
        // Could implement queue here if needed
        return;
      }

      final context = _navigatorKey!.currentContext!;

      switch (deepLink.type) {
        case DeepLinkType.flashcardSession:
          await _handleFlashcardSession(context, deepLink.parameters);
          break;

        case DeepLinkType.dailyQueue:
          await _handleDailyQueue(context, deepLink.parameters);
          break;

        case DeepLinkType.achievement:
          await _handleAchievement(context, deepLink.parameters);
          break;

        case DeepLinkType.timetableEvent:
          await _handleTimetableEvent(context, deepLink.parameters);
          break;

        case DeepLinkType.battleInvite:
          await _handleBattleInvite(context, deepLink.parameters);
          break;

        case DeepLinkType.documentUpload:
          await _handleDocumentUpload(context, deepLink.parameters);
          break;

        case DeepLinkType.courseDetail:
          await _handleCourseDetail(context, deepLink.parameters);
          break;

        case DeepLinkType.examReminder:
          await _handleExamReminder(context, deepLink.parameters);
          break;

        case DeepLinkType.reviewSession:
          await _handleReviewSession(context, deepLink.parameters);
          break;

        case DeepLinkType.unknown:
          Logger.warning('Unknown deep link type, opening dashboard');
          await AppRouter.pushNamed(context, AppRouter.dashboardRoute);
          break;
      }
    } catch (e, stackTrace) {
      Logger.error('Error handling deep link', payload, e, stackTrace);
    }
  }

  /// Handle flashcard session deep link
  Future<void> _handleFlashcardSession(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    final sessionId = params['sessionId'] as String?;
    final subject = params['subject'] as String?;
    final topic = params['topic'] as String?;

    if (sessionId != null && subject != null && topic != null) {
      await AppRouter.pushNamed(
        context,
        AppRouter.flashcardSessionRoute,
        arguments: {
          'sessionId': sessionId,
          'subject': subject,
          'topic': topic,
        },
      );
      Logger.info('Navigated to flashcard session: $sessionId');
    } else {
      Logger.warning('Missing required parameters for flashcard session');
      await AppRouter.pushNamed(context, AppRouter.studyRoute);
    }
  }

  /// Handle daily queue deep link
  Future<void> _handleDailyQueue(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    // Navigate to study screen which shows daily queue
    await AppRouter.pushNamed(context, AppRouter.studyRoute);
    Logger.info('Navigated to daily queue');
  }

  /// Handle achievement deep link
  Future<void> _handleAchievement(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    final achievementId = params['achievementId'] as String?;

    if (achievementId != null) {
      // First navigate to achievements screen
      await AppRouter.pushNamed(context, AppRouter.achievementsRoute);
      Logger.info('Navigated to achievements for: $achievementId');
    } else {
      await AppRouter.pushNamed(context, AppRouter.achievementsRoute);
    }
  }

  /// Handle timetable event deep link
  Future<void> _handleTimetableEvent(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    final eventId = params['eventId'] as String?;

    await AppRouter.pushNamed(context, AppRouter.timetableRoute);
    Logger.info('Navigated to timetable event: $eventId');
  }

  /// Handle battle invite deep link
  Future<void> _handleBattleInvite(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    final battleId = params['battleId'] as String?;

    if (battleId != null) {
      await AppRouter.pushNamed(
        context,
        AppRouter.waitingRoomRoute,
        arguments: {
          'battleId': battleId,
        },
      );
      Logger.info('Navigated to battle: $battleId');
    } else {
      await AppRouter.pushNamed(context, AppRouter.battleMainRoute);
    }
  }

  /// Handle document upload deep link
  Future<void> _handleDocumentUpload(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    final courseId = params['courseId'] as String?;
    final documentId = params['documentId'] as String?;

    if (courseId != null) {
      await AppRouter.pushNamed(
        context,
        AppRouter.courseDetailRoute,
        arguments: {
          'courseId': courseId,
        },
      );
      Logger.info('Navigated to course: $courseId (document: $documentId)');
    } else {
      await AppRouter.pushNamed(context, AppRouter.documentsRoute);
    }
  }

  /// Handle course detail deep link
  Future<void> _handleCourseDetail(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    final courseId = params['courseId'] as String?;

    if (courseId != null) {
      await AppRouter.pushNamed(
        context,
        AppRouter.courseDetailRoute,
        arguments: {
          'courseId': courseId,
        },
      );
      Logger.info('Navigated to course detail: $courseId');
    } else {
      await AppRouter.pushNamed(context, AppRouter.documentsRoute);
    }
  }

  /// Handle exam reminder deep link
  Future<void> _handleExamReminder(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    final examId = params['examId'] as String?;

    if (examId != null) {
      // ALL exams are proctored - create Exam object and route to proctored screen
      final examData = {
        'id': examId,
        'userId': '',
        'title': params['examTitle'] ?? 'Exam',
        'subject': params['subject'] ?? '',
        'totalPoints': 100,
        'timeLimit': 60,
        'questions': <Map<String, dynamic>>[],
        'topics': <String>[],
        'difficultyDistribution': <String, int>{},
        'instructions': '',
        'passingScore': 70,
        'status': 'active',
        'createdAt': DateTime.now().toIso8601String(),
        'updatedAt': DateTime.now().toIso8601String(),
        'proctored': true,
      };
      final examObj = Exam.fromMap(examData);
      await AppRouter.pushNamed(
        context,
        AppRouter.proctoredExamRoute,
        arguments: {'exam': examObj},
      );
      Logger.info('Navigated to proctored exam: $examId');
    } else {
      await AppRouter.pushNamed(context, AppRouter.examsRoute);
    }
  }

  /// Handle review session deep link
  Future<void> _handleReviewSession(
    BuildContext context,
    Map<String, dynamic> params,
  ) async {
    final sessionId = params['sessionId'] as String?;
    final failedQuestions = params['failedQuestions'] as List?;

    if (sessionId != null) {
      await AppRouter.pushNamed(
        context,
        AppRouter.reviewSessionRoute,
        arguments: {
          'sessionId': sessionId,
          'failedQuestions': failedQuestions ?? [],
        },
      );
      Logger.info('Navigated to review session: $sessionId');
    } else {
      await AppRouter.pushNamed(context, AppRouter.reviewRoute);
    }
  }

  /// Create payload for flashcard session notification
  static String createFlashcardSessionPayload({
    required String sessionId,
    required String subject,
    required String topic,
  }) {
    return DeepLinkData(
      type: DeepLinkType.flashcardSession,
      parameters: {
        'sessionId': sessionId,
        'subject': subject,
        'topic': topic,
      },
    ).toPayload();
  }

  /// Create payload for daily queue notification
  static String createDailyQueuePayload() {
    return DeepLinkData(
      type: DeepLinkType.dailyQueue,
      parameters: {},
    ).toPayload();
  }

  /// Create payload for achievement notification
  static String createAchievementPayload({
    required String achievementId,
    String? achievementTitle,
  }) {
    return DeepLinkData(
      type: DeepLinkType.achievement,
      parameters: {
        'achievementId': achievementId,
        if (achievementTitle != null) 'achievementTitle': achievementTitle,
      },
    ).toPayload();
  }

  /// Create payload for timetable event notification
  static String createTimetableEventPayload({
    required String eventId,
    String? eventTitle,
  }) {
    return DeepLinkData(
      type: DeepLinkType.timetableEvent,
      parameters: {
        'eventId': eventId,
        if (eventTitle != null) 'eventTitle': eventTitle,
      },
    ).toPayload();
  }

  /// Create payload for battle invite notification
  static String createBattleInvitePayload({
    required String battleId,
    String? opponentName,
  }) {
    return DeepLinkData(
      type: DeepLinkType.battleInvite,
      parameters: {
        'battleId': battleId,
        if (opponentName != null) 'opponentName': opponentName,
      },
    ).toPayload();
  }

  /// Create payload for document upload completion notification
  static String createDocumentUploadPayload({
    required String courseId,
    required String documentId,
    int? flashcardsGenerated,
  }) {
    return DeepLinkData(
      type: DeepLinkType.documentUpload,
      parameters: {
        'courseId': courseId,
        'documentId': documentId,
        if (flashcardsGenerated != null)
          'flashcardsGenerated': flashcardsGenerated,
      },
    ).toPayload();
  }

  /// Create payload for course detail notification
  static String createCourseDetailPayload({
    required String courseId,
  }) {
    return DeepLinkData(
      type: DeepLinkType.courseDetail,
      parameters: {
        'courseId': courseId,
      },
    ).toPayload();
  }

  /// Create payload for exam reminder notification
  static String createExamReminderPayload({
    required String examId,
    String? examTitle,
  }) {
    return DeepLinkData(
      type: DeepLinkType.examReminder,
      parameters: {
        'examId': examId,
        if (examTitle != null) 'examTitle': examTitle,
      },
    ).toPayload();
  }

  /// Create payload for review session notification
  static String createReviewSessionPayload({
    required String sessionId,
    List<dynamic>? failedQuestions,
  }) {
    return DeepLinkData(
      type: DeepLinkType.reviewSession,
      parameters: {
        'sessionId': sessionId,
        if (failedQuestions != null) 'failedQuestions': failedQuestions,
      },
    ).toPayload();
  }
}
