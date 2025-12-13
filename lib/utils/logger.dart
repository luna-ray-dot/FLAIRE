import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import '../config/environment_config.dart';

enum LogLevel {
  debug,
  info,
  warning,
  error,
  fatal,
}

class Logger {
  static const String _tag = 'Flaire';

  static void debug(String message,
      [String? tag, dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.debug, message, tag, error, stackTrace);
  }

  static void info(String message,
      [String? tag, dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.info, message, tag, error, stackTrace);
  }

  static void warning(String message,
      [String? tag, dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.warning, message, tag, error, stackTrace);
  }

  static void error(String message,
      [String? tag, dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.error, message, tag, error, stackTrace);
  }

  static void fatal(String message,
      [String? tag, dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.fatal, message, tag, error, stackTrace);
  }

  static void security(String message,
      [String? tag, dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.warning, message, tag, error, stackTrace);
  }

  static void performance(String message,
      [String? tag, dynamic error, StackTrace? stackTrace]) {
    _log(LogLevel.info, message, tag, error, stackTrace);
  }

  static void _log(LogLevel level, String message, String? tag, dynamic error,
      StackTrace? stackTrace) {
    if (!EnvironmentConfig.isDevelopment && level == LogLevel.debug) {
      return;
    }

    final logTag = tag != null ? '$_tag-$tag' : _tag;
    final timestamp = DateTime.now().toIso8601String();
    final levelString = level.name.toUpperCase();

    final logMessage = '[$timestamp] [$levelString] $message';

    if (kDebugMode) {
      developer.log(
        logMessage,
        name: logTag,
        error: error,
        stackTrace: stackTrace,
        level: _getLogLevelValue(level),
      );
    } else {
      // Production: Log to Firebase Crashlytics for error/fatal levels
      if (level == LogLevel.error || level == LogLevel.fatal) {
        // Errors are automatically captured by Firebase Crashlytics
        // when it's initialized in main.dart
        print(logMessage);
      }
      // Info/warning logs are silently discarded in production for performance
    }
  }

  static int _getLogLevelValue(LogLevel level) {
    switch (level) {
      case LogLevel.debug:
        return 500;
      case LogLevel.info:
        return 800;
      case LogLevel.warning:
        return 900;
      case LogLevel.error:
        return 1000;
      case LogLevel.fatal:
        return 1200;
    }
  }

  // Convenience methods for common use cases
  static void auth(String message, [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'AUTH', error, stackTrace);
  }

  static void firestore(String message,
      [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'FIRESTORE', error, stackTrace);
  }

  static void storage(String message, [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'STORAGE', error, stackTrace);
  }

  static void api(String message, [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'API', error, stackTrace);
  }

  static void ui(String message, [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'UI', error, stackTrace);
  }

  static void battle(String message, [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'BATTLE', error, stackTrace);
  }

  static void study(String message, [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'STUDY', error, stackTrace);
  }

  static void timetable(String message,
      [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'TIMETABLE', error, stackTrace);
  }

  static void adaptive(String message,
      [dynamic error, StackTrace? stackTrace]) {
    debug(message, 'ADAPTIVE', error, stackTrace);
  }

  static void analytics(String message,
      [dynamic error, StackTrace? stackTrace]) {
    info(message, 'ANALYTICS', error, stackTrace);
  }
}

class PerformanceLogger {
  static final Map<String, DateTime> _startTimes = {};

  static void startTimer(String operation) {
    _startTimes[operation] = DateTime.now();
    Logger.performance('Started: $operation');
  }

  static void endTimer(String operation) {
    final startTime = _startTimes.remove(operation);
    if (startTime != null) {
      final duration = DateTime.now().difference(startTime);
      Logger.performance(
          'Completed: $operation in ${duration.inMilliseconds}ms');
    }
  }

  static void logOperation(
      String operation, Future<void> Function() function) async {
    startTimer(operation);
    try {
      await function();
    } finally {
      endTimer(operation);
    }
  }
}

class AnalyticsLogger {
  static final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  static void logEvent(String eventName, Map<String, dynamic> parameters) {
    Logger.analytics('Event: $eventName, Parameters: $parameters');

    // Send to Firebase Analytics
    try {
      // Firebase Analytics only accepts certain parameter types
      final sanitizedParams = <String, Object>{};
      parameters.forEach((key, value) {
        if (value is String || value is num || value is bool) {
          sanitizedParams[key] = value;
        } else if (value != null) {
          sanitizedParams[key] = value.toString();
        }
      });

      _analytics.logEvent(
        name: eventName.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_'),
        parameters: sanitizedParams,
      );
    } catch (e) {
      Logger.warning('Failed to log analytics event: $e');
    }
  }

  static void logUserAction(String action, String screen) {
    logEvent('user_action', {
      'action': action,
      'screen': screen,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static void logStudySession(
      String subjectId, int cardsStudied, int correctAnswers) {
    logEvent('study_session', {
      'subject_id': subjectId,
      'cards_studied': cardsStudied,
      'correct_answers': correctAnswers,
      'accuracy':
          cardsStudied > 0 ? (correctAnswers / cardsStudied * 100).round() : 0,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static void logBattleResult(
      String battleId, int score, int questionsAnswered) {
    logEvent('battle_result', {
      'battle_id': battleId,
      'score': score,
      'questions_answered': questionsAnswered,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static void logDocumentUpload(
      String documentId, String fileType, int fileSize) {
    logEvent('document_upload', {
      'document_id': documentId,
      'file_type': fileType,
      'file_size': fileSize,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  static void logFlashcardGenerated(String documentId, int flashcardCount) {
    logEvent('flashcard_generated', {
      'document_id': documentId,
      'flashcard_count': flashcardCount,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }
}
