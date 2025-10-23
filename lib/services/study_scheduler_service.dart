import 'dart:math';
import 'package:flutter/foundation.dart';

/// AI-Powered Study Scheduler using forgetting curve algorithm
///
/// Features:
/// - Spaced repetition algorithm (SM-2 variant)
/// - Forgetting curve calculation
/// - Performance-based scheduling
/// - Difficulty adjustment
/// - Optimal review timing
/// - Study session planning

/// Card difficulty level
enum DifficultyLevel {
  again, // Completely forgot (< 60%)
  hard, // Difficult to remember (60-79%)
  good, // Remembered correctly (80-89%)
  easy, // Very easy (90-100%)
}

/// Study card performance data
class CardPerformance {
  final String cardId;
  final DateTime lastReviewed;
  final DateTime nextReview;
  final int repetitions;
  final double easeFactor;
  final int intervalDays;
  final DifficultyLevel lastDifficulty;
  final double retentionRate;

  CardPerformance({
    required this.cardId,
    required this.lastReviewed,
    required this.nextReview,
    this.repetitions = 0,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.lastDifficulty = DifficultyLevel.good,
    this.retentionRate = 0.0,
  });

  CardPerformance copyWith({
    DateTime? lastReviewed,
    DateTime? nextReview,
    int? repetitions,
    double? easeFactor,
    int? intervalDays,
    DifficultyLevel? lastDifficulty,
    double? retentionRate,
  }) {
    return CardPerformance(
      cardId: cardId,
      lastReviewed: lastReviewed ?? this.lastReviewed,
      nextReview: nextReview ?? this.nextReview,
      repetitions: repetitions ?? this.repetitions,
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      lastDifficulty: lastDifficulty ?? this.lastDifficulty,
      retentionRate: retentionRate ?? this.retentionRate,
    );
  }

  Map<String, dynamic> toJson() => {
        'cardId': cardId,
        'lastReviewed': lastReviewed.toIso8601String(),
        'nextReview': nextReview.toIso8601String(),
        'repetitions': repetitions,
        'easeFactor': easeFactor,
        'intervalDays': intervalDays,
        'lastDifficulty': lastDifficulty.name,
        'retentionRate': retentionRate,
      };

  factory CardPerformance.fromJson(Map<String, dynamic> json) =>
      CardPerformance(
        cardId: json['cardId'],
        lastReviewed: DateTime.parse(json['lastReviewed']),
        nextReview: DateTime.parse(json['nextReview']),
        repetitions: json['repetitions'] ?? 0,
        easeFactor: json['easeFactor']?.toDouble() ?? 2.5,
        intervalDays: json['intervalDays'] ?? 0,
        lastDifficulty: DifficultyLevel.values.firstWhere(
          (e) => e.name == json['lastDifficulty'],
          orElse: () => DifficultyLevel.good,
        ),
        retentionRate: json['retentionRate']?.toDouble() ?? 0.0,
      );
}

/// Study session recommendation
class StudySession {
  final List<String> cardIds;
  final DateTime scheduledTime;
  final int estimatedMinutes;
  final String sessionType;
  final int priority;

  StudySession({
    required this.cardIds,
    required this.scheduledTime,
    required this.estimatedMinutes,
    required this.sessionType,
    this.priority = 0,
  });
}

/// Study scheduler service
class StudySchedulerService extends ChangeNotifier {
  final Map<String, CardPerformance> _performances = {};

  // SM-2 Algorithm constants
  static const double _minEaseFactor = 1.3;
  static const double _initialEaseFactor = 2.5;
  static const int _easyBonusDays = 4;
  static const int _hardPenaltyDays = 0;

  /// Calculate next review based on performance
  CardPerformance calculateNextReview(
    String cardId,
    DifficultyLevel difficulty, {
    CardPerformance? currentPerformance,
  }) {
    final now = DateTime.now();
    final current = currentPerformance ?? _getDefaultPerformance(cardId);

    // Update ease factor based on difficulty
    double newEaseFactor = _updateEaseFactor(current.easeFactor, difficulty);

    // Calculate interval based on SM-2 algorithm
    int newInterval;
    int newRepetitions;

    if (difficulty == DifficultyLevel.again) {
      // Reset progress for forgotten cards
      newInterval = 0;
      newRepetitions = 0;
      newEaseFactor = max(_minEaseFactor, newEaseFactor - 0.2);
    } else {
      newRepetitions = current.repetitions + 1;

      if (newRepetitions == 1) {
        newInterval = 1; // First review: 1 day
      } else if (newRepetitions == 2) {
        newInterval = 6; // Second review: 6 days
      } else {
        // Subsequent reviews: multiply previous interval by ease factor
        newInterval = (current.intervalDays * newEaseFactor).round();

        // Apply difficulty modifiers
        if (difficulty == DifficultyLevel.easy) {
          newInterval += _easyBonusDays;
        } else if (difficulty == DifficultyLevel.hard) {
          newInterval = max(1, newInterval - _hardPenaltyDays);
        }
      }
    }

    // Calculate retention rate using forgetting curve
    final retentionRate = _calculateRetentionRate(
      daysSinceLastReview: newInterval,
      easeFactor: newEaseFactor,
    );

    final nextReview = now.add(Duration(days: newInterval));

    final performance = CardPerformance(
      cardId: cardId,
      lastReviewed: now,
      nextReview: nextReview,
      repetitions: newRepetitions,
      easeFactor: newEaseFactor,
      intervalDays: newInterval,
      lastDifficulty: difficulty,
      retentionRate: retentionRate,
    );

    _performances[cardId] = performance;
    notifyListeners();

    return performance;
  }

  /// Update ease factor based on difficulty
  double _updateEaseFactor(double currentEF, DifficultyLevel difficulty) {
    double modifier;

    switch (difficulty) {
      case DifficultyLevel.again:
        modifier = -0.2;
        break;
      case DifficultyLevel.hard:
        modifier = -0.15;
        break;
      case DifficultyLevel.good:
        modifier = 0.0;
        break;
      case DifficultyLevel.easy:
        modifier = 0.15;
        break;
    }

    return max(_minEaseFactor, currentEF + modifier);
  }

  /// Calculate retention rate using forgetting curve
  /// R(t) = e^(-t/S)
  /// where t = time since learning, S = memory strength (based on ease factor)
  double _calculateRetentionRate({
    required int daysSinceLastReview,
    required double easeFactor,
  }) {
    if (daysSinceLastReview == 0) return 1.0;

    // Memory strength increases with ease factor
    final memoryStrength = easeFactor * 2.0;

    // Forgetting curve: exponential decay
    final retention = exp(-daysSinceLastReview / memoryStrength);

    return max(0.0, min(1.0, retention));
  }

  /// Get cards due for review
  List<CardPerformance> getDueCards() {
    final now = DateTime.now();
    return _performances.values
        .where((p) => p.nextReview.isBefore(now))
        .toList()
      ..sort((a, b) => a.nextReview.compareTo(b.nextReview));
  }

  /// Get cards due within specified hours
  List<CardPerformance> getUpcomingCards(int hours) {
    final now = DateTime.now();
    final deadline = now.add(Duration(hours: hours));
    return _performances.values
        .where(
            (p) => p.nextReview.isAfter(now) && p.nextReview.isBefore(deadline))
        .toList()
      ..sort((a, b) => a.nextReview.compareTo(b.nextReview));
  }

  /// Generate optimal study schedule for the day
  List<StudySession> generateDailySchedule({
    int maxSessionsPerDay = 3,
    int cardsPerSession = 10,
    int minutesPerCard = 2,
  }) {
    final sessions = <StudySession>[];
    final dueCards = getDueCards();
    final upcomingCards = getUpcomingCards(24);

    if (dueCards.isEmpty && upcomingCards.isEmpty) {
      return sessions;
    }

    // Session 1: Overdue cards (highest priority)
    final overdueCards = dueCards.where((c) {
      final hoursSinceReview = DateTime.now().difference(c.nextReview).inHours;
      return hoursSinceReview > 24;
    }).toList();

    if (overdueCards.isNotEmpty) {
      sessions.add(StudySession(
        cardIds:
            overdueCards.take(cardsPerSession).map((c) => c.cardId).toList(),
        scheduledTime: DateTime.now(),
        estimatedMinutes:
            min(overdueCards.length, cardsPerSession) * minutesPerCard,
        sessionType: 'Overdue Review',
        priority: 3,
      ));
    }

    // Session 2: Due today
    final dueTodayCards = dueCards.where((c) {
      final hoursSinceReview = DateTime.now().difference(c.nextReview).inHours;
      return hoursSinceReview <= 24;
    }).toList();

    if (dueTodayCards.isNotEmpty && sessions.length < maxSessionsPerDay) {
      sessions.add(StudySession(
        cardIds:
            dueTodayCards.take(cardsPerSession).map((c) => c.cardId).toList(),
        scheduledTime: DateTime.now().add(const Duration(hours: 2)),
        estimatedMinutes:
            min(dueTodayCards.length, cardsPerSession) * minutesPerCard,
        sessionType: 'Daily Review',
        priority: 2,
      ));
    }

    // Session 3: Preview upcoming
    if (upcomingCards.isNotEmpty && sessions.length < maxSessionsPerDay) {
      sessions.add(StudySession(
        cardIds:
            upcomingCards.take(cardsPerSession).map((c) => c.cardId).toList(),
        scheduledTime: DateTime.now().add(const Duration(hours: 6)),
        estimatedMinutes:
            min(upcomingCards.length, cardsPerSession) * minutesPerCard,
        sessionType: 'Preview',
        priority: 1,
      ));
    }

    return sessions;
  }

  /// Get study statistics
  Map<String, dynamic> getStudyStats() {
    final dueCards = getDueCards();
    final performances = _performances.values.toList();

    final averageEaseFactor = performances.isEmpty
        ? _initialEaseFactor
        : performances.map((p) => p.easeFactor).reduce((a, b) => a + b) /
            performances.length;

    final averageRetention = performances.isEmpty
        ? 0.0
        : performances.map((p) => p.retentionRate).reduce((a, b) => a + b) /
            performances.length;

    final totalRepetitions =
        performances.fold<int>(0, (total, p) => total + p.repetitions);

    return {
      'totalCards': performances.length,
      'dueCards': dueCards.length,
      'averageEaseFactor': averageEaseFactor,
      'averageRetention': averageRetention,
      'totalRepetitions': totalRepetitions,
      'upcomingToday': getUpcomingCards(24).length,
    };
  }

  /// Get recommended study time
  String getRecommendedStudyTime() {
    final dueCards = getDueCards();

    if (dueCards.isEmpty) {
      return 'No cards due now';
    }

    final overdueCount = dueCards.where((c) {
      return DateTime.now().difference(c.nextReview).inHours > 24;
    }).length;

    if (overdueCount > 0) {
      return 'Study now ($overdueCount overdue)';
    }

    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Morning (9-11 AM)';
    } else if (hour < 17) {
      return 'Afternoon (2-4 PM)';
    } else {
      return 'Evening (7-9 PM)';
    }
  }

  /// Get performance for a card
  CardPerformance? getPerformance(String cardId) => _performances[cardId];

  /// Get default performance for new card
  CardPerformance _getDefaultPerformance(String cardId) {
    return CardPerformance(
      cardId: cardId,
      lastReviewed: DateTime.now(),
      nextReview: DateTime.now(),
      repetitions: 0,
      easeFactor: _initialEaseFactor,
      intervalDays: 0,
      retentionRate: 1.0,
    );
  }

  /// Load performances from storage
  void loadPerformances(Map<String, dynamic> data) {
    _performances.clear();
    data.forEach((cardId, json) {
      _performances[cardId] = CardPerformance.fromJson(json);
    });
    notifyListeners();
  }

  /// Save performances to storage
  Map<String, dynamic> savePerformances() {
    return _performances
        .map((cardId, performance) => MapEntry(cardId, performance.toJson()));
  }
}
