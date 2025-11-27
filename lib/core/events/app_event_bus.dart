import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../utils/logger.dart';

/// Base class for all application events
/// Enterprise-grade event system for cross-feature communication
abstract class AppEvent {
  AppEvent({
    DateTime? timestamp,
    this.metadata = const {},
  }) : timestamp = timestamp ?? DateTime.now();

  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  /// Event type identifier for logging and filtering
  String get eventType => runtimeType.toString();

  Map<String, dynamic> toJson() => {
        'eventType': eventType,
        'timestamp': timestamp.toIso8601String(),
        'metadata': metadata,
      };

  @override
  String toString() => '$eventType@${timestamp.toIso8601String()}';
}

// ============================================================================
// STUDY EVENTS
// ============================================================================

/// Fired when a study session is started
class StudySessionStartedEvent extends AppEvent {
  StudySessionStartedEvent({
    required this.userId,
    required this.sessionId,
    required this.subject,
    required this.topic,
    super.metadata,
  });

  final String userId;
  final String sessionId;
  final String subject;
  final String topic;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'sessionId': sessionId,
        'subject': subject,
        'topic': topic,
      };
}

/// Fired when a study session is completed
class StudySessionCompletedEvent extends AppEvent {
  StudySessionCompletedEvent({
    required this.userId,
    required this.sessionId,
    required this.subject,
    required this.topic,
    required this.cardsStudied,
    required this.correctAnswers,
    required this.duration,
    this.masteryScore,
    this.timetableEventId,
    super.metadata,
  });

  final String userId;
  final String sessionId;
  final String subject;
  final String topic;
  final int cardsStudied;
  final int correctAnswers;
  final Duration duration;
  final double? masteryScore;
  final String? timetableEventId;

  double get accuracy =>
      cardsStudied > 0 ? (correctAnswers / cardsStudied) * 100 : 0.0;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'sessionId': sessionId,
        'subject': subject,
        'topic': topic,
        'cardsStudied': cardsStudied,
        'correctAnswers': correctAnswers,
        'duration': duration.inMinutes,
        'accuracy': accuracy,
        'masteryScore': masteryScore,
        'timetableEventId': timetableEventId,
      };
}

/// Fired when a flashcard is reviewed
class FlashcardReviewedEvent extends AppEvent {
  FlashcardReviewedEvent({
    required this.userId,
    required this.flashcardId,
    required this.subject,
    required this.topic,
    required this.rating,
    required this.wasCorrect,
    this.responseTime,
    super.metadata,
  });

  final String userId;
  final String flashcardId;
  final String subject;
  final String topic;
  final String rating;
  final bool wasCorrect;
  final Duration? responseTime;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'flashcardId': flashcardId,
        'subject': subject,
        'topic': topic,
        'rating': rating,
        'wasCorrect': wasCorrect,
        'responseTime': responseTime?.inMilliseconds,
      };
}

// ============================================================================
// EXAM EVENTS
// ============================================================================

/// Fired when an exam is started
class ExamStartedEvent extends AppEvent {
  ExamStartedEvent({
    required this.userId,
    required this.examId,
    required this.examTitle,
    required this.subject,
    this.timetableEventId,
    super.metadata,
  });

  final String userId;
  final String examId;
  final String examTitle;
  final String subject;
  final String? timetableEventId;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'examId': examId,
        'examTitle': examTitle,
        'subject': subject,
        'timetableEventId': timetableEventId,
      };
}

/// Fired when an exam is completed
class ExamCompletedEvent extends AppEvent {
  ExamCompletedEvent({
    required this.userId,
    required this.examId,
    required this.examTitle,
    required this.subject,
    required this.score,
    required this.totalQuestions,
    required this.correctAnswers,
    required this.duration,
    this.timetableEventId,
    this.passed,
    super.metadata,
  });

  final String userId;
  final String examId;
  final String examTitle;
  final String subject;
  final double score;
  final int totalQuestions;
  final int correctAnswers;
  final Duration duration;
  final String? timetableEventId;
  final bool? passed;

  double get percentage =>
      totalQuestions > 0 ? (correctAnswers / totalQuestions) * 100 : 0.0;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'examId': examId,
        'examTitle': examTitle,
        'subject': subject,
        'score': score,
        'totalQuestions': totalQuestions,
        'correctAnswers': correctAnswers,
        'percentage': percentage,
        'duration': duration.inMinutes,
        'passed': passed,
        'timetableEventId': timetableEventId,
      };
}

// ============================================================================
// TIMETABLE EVENTS
// ============================================================================

/// Fired when a timetable event is completed
class TimetableEventCompletedEvent extends AppEvent {
  TimetableEventCompletedEvent({
    required this.userId,
    required this.eventId,
    required this.eventTitle,
    required this.timetableEventCategory,
    required this.scheduledTime,
    required this.completedAt,
    required this.actualDuration,
    this.performanceScore,
    super.metadata,
  });

  final String userId;
  final String eventId;
  final String eventTitle;
  final String timetableEventCategory; // 'study', 'exam', 'review', 'break'
  final DateTime scheduledTime;
  final DateTime completedAt;
  final Duration actualDuration;
  final double? performanceScore;

  bool get wasOnTime =>
      completedAt.difference(scheduledTime).inMinutes.abs() <= 15;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'eventId': eventId,
        'eventTitle': eventTitle,
        'timetableEventCategory': timetableEventCategory,
        'scheduledTime': scheduledTime.toIso8601String(),
        'completedAt': completedAt.toIso8601String(),
        'actualDuration': actualDuration.inMinutes,
        'wasOnTime': wasOnTime,
        'performanceScore': performanceScore,
      };
}

/// Fired when timetable adaptations are suggested
class TimetableAdaptationSuggestedEvent extends AppEvent {
  TimetableAdaptationSuggestedEvent({
    required this.userId,
    required this.adaptations,
    super.metadata,
  });

  final String userId;
  final List<Map<String, dynamic>> adaptations;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'adaptationCount': adaptations.length,
      };
}

// ============================================================================
// MARKETPLACE EVENTS
// ============================================================================

/// Fired when a deck is purchased from marketplace
class DeckPurchasedEvent extends AppEvent {
  DeckPurchasedEvent({
    required this.userId,
    required this.deckId,
    required this.deckTitle,
    required this.sellerId,
    required this.price,
    super.metadata,
  });

  final String userId;
  final String deckId;
  final String deckTitle;
  final String sellerId;
  final int price;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'deckId': deckId,
        'deckTitle': deckTitle,
        'sellerId': sellerId,
        'price': price,
      };
}

/// Fired when a purchased deck is imported to user's collection
class DeckImportedEvent extends AppEvent {
  DeckImportedEvent({
    required this.userId,
    required this.deckId,
    required this.importedDeckId,
    required this.cardCount,
    super.metadata,
  });

  final String userId;
  final String deckId;
  final String importedDeckId;
  final int cardCount;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'originalDeckId': deckId,
        'importedDeckId': importedDeckId,
        'cardCount': cardCount,
      };
}

// ============================================================================
// GAMIFICATION EVENTS
// ============================================================================

/// Fired when XP is awarded
class XPAwardedEvent extends AppEvent {
  XPAwardedEvent({
    required this.userId,
    required this.amount,
    required this.reason,
    this.sourceEventType,
    super.metadata,
  });

  final String userId;
  final int amount;
  final String reason;
  final String? sourceEventType;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'amount': amount,
        'reason': reason,
        'sourceEventType': sourceEventType,
      };
}

/// Fired when a quest is completed
class QuestCompletedEvent extends AppEvent {
  QuestCompletedEvent({
    required this.userId,
    required this.questId,
    required this.questTitle,
    required this.xpReward,
    super.metadata,
  });

  final String userId;
  final String questId;
  final String questTitle;
  final int xpReward;

  @override
  Map<String, dynamic> toJson() => {
        ...super.toJson(),
        'userId': userId,
        'questId': questId,
        'questTitle': questTitle,
        'xpReward': xpReward,
      };
}

// ============================================================================
// EVENT BUS SINGLETON
// ============================================================================

/// Central event bus for cross-feature communication
///
/// Usage:
/// ```dart
/// // Subscribe to events
/// AppEventBus.instance.on<StudySessionCompletedEvent>().listen((event) {
///   // Handle event
/// });
///
/// // Emit events
/// AppEventBus.instance.emit(StudySessionCompletedEvent(...));
/// ```
class AppEventBus {
  // Private constructor
  AppEventBus._internal();

  // Singleton instance
  static final AppEventBus _instance = AppEventBus._internal();
  static AppEventBus get instance => _instance;

  // Stream controller for all events
  final StreamController<AppEvent> _controller =
      StreamController<AppEvent>.broadcast();

  // Event history for debugging (limited to last 100 events)
  final List<AppEvent> _eventHistory = [];
  static const int _maxHistorySize = 100;

  // Subscription tracking for cleanup
  final Map<String, List<StreamSubscription<dynamic>>> _subscriptions = {};

  /// Whether verbose logging is enabled
  bool verboseLogging = kDebugMode;

  /// Stream of all events
  Stream<AppEvent> get stream => _controller.stream;

  /// Emit an event to all listeners
  void emit(AppEvent event) {
    if (verboseLogging) {
      Logger.debug('📢 AppEventBus: Emitting ${event.eventType}');
    }

    // Add to history
    _eventHistory.add(event);
    if (_eventHistory.length > _maxHistorySize) {
      _eventHistory.removeAt(0);
    }

    // Broadcast event
    _controller.add(event);
  }

  /// Listen to events of a specific type
  Stream<T> on<T extends AppEvent>() {
    return _controller.stream.where((event) => event is T).cast<T>();
  }

  /// Subscribe with automatic cleanup tracking
  StreamSubscription<T> subscribe<T extends AppEvent>(
    void Function(T event) handler, {
    String? subscriptionGroup,
  }) {
    final subscription = on<T>().listen(handler);

    if (subscriptionGroup != null) {
      _subscriptions.putIfAbsent(subscriptionGroup, () => []).add(subscription);
    }

    return subscription;
  }

  /// Cancel all subscriptions in a group
  void cancelGroup(String group) {
    final subs = _subscriptions[group];
    if (subs != null) {
      for (final sub in subs) {
        sub.cancel();
      }
      _subscriptions.remove(group);
      if (verboseLogging) {
        Logger.debug('📢 AppEventBus: Cancelled subscription group: $group');
      }
    }
  }

  /// Get recent event history (for debugging)
  List<AppEvent> getEventHistory({int? limit, String? eventType}) {
    var history = _eventHistory.toList();

    if (eventType != null) {
      history = history.where((e) => e.eventType == eventType).toList();
    }

    if (limit != null && history.length > limit) {
      history = history.sublist(history.length - limit);
    }

    return history;
  }

  /// Clear event history
  void clearHistory() {
    _eventHistory.clear();
  }

  /// Dispose of the event bus (call on app termination)
  void dispose() {
    // Cancel all tracked subscriptions
    for (final group in _subscriptions.keys.toList()) {
      cancelGroup(group);
    }

    _controller.close();
    _eventHistory.clear();
  }
}

// ============================================================================
// CONVENIENCE EXTENSION
// ============================================================================

/// Extension for easy event emission from BuildContext
extension AppEventBusExtension on AppEvent {
  /// Emit this event to the global event bus
  void emit() {
    AppEventBus.instance.emit(this);
  }
}
