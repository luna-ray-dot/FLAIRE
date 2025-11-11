import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/enhanced_battle.dart';
import '../utils/logger.dart';

/// Service for battle security and anti-cheat measures
/// Validates answers, detects suspicious patterns, and prevents cheating
class BattleSecurityService {
  factory BattleSecurityService() => _instance;
  BattleSecurityService._internal();
  static final BattleSecurityService _instance =
      BattleSecurityService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Answer timing tracking
  final Map<String, List<AnswerTiming>> _answerHistory = {};

  // Suspicious activity tracking
  final Map<String, List<SuspiciousActivity>> _suspiciousActivities = {};

  // Flagged players
  final Set<String> _flaggedPlayers = {};

  // Constants
  static const Duration minimumAnswerTime = Duration(milliseconds: 500);
  static const Duration suspiciouslyFastTime = Duration(seconds: 1);
  static const double suspiciousAccuracyThreshold = 0.95; // 95%+
  static const int suspiciousStreakLength = 8; // 8+ correct in a row
  static const int maxSuspiciousActivities =
      3; // Flag after 3 suspicious activities

  /// Validate answer submission with security checks
  Future<ValidationResult> validateAnswer({
    required String battleId,
    required String userId,
    required int questionIndex,
    required String answer,
    required DateTime questionStartTime,
    required DateTime answerSubmitTime,
  }) async {
    try {
      Logger.info(
          'Validating answer for user: $userId, question: $questionIndex');

      // 1. Time validation
      final timeValidation = _validateAnswerTiming(
        questionStartTime: questionStartTime,
        answerSubmitTime: answerSubmitTime,
        userId: userId,
      );

      if (!timeValidation.isValid) {
        return timeValidation;
      }

      // 2. Get battle data
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) {
        return ValidationResult(
          isValid: false,
          reason: 'Battle not found',
          severity: ViolationSeverity.critical,
        );
      }

      final battle = EnhancedBattle.fromMap(battleDoc.data()!);

      // 3. Validate question exists
      if (questionIndex >= battle.questions.length) {
        return ValidationResult(
          isValid: false,
          reason: 'Invalid question index',
          severity: ViolationSeverity.critical,
        );
      }

      // 4. Validate user is participant
      if (!battle.participants.any((p) => p.userId == userId)) {
        return ValidationResult(
          isValid: false,
          reason: 'User not in battle',
          severity: ViolationSeverity.critical,
        );
      }

      // 5. Validate answer format
      final question = battle.questions[questionIndex];
      if (!_validateAnswerFormat(answer, question.questionType)) {
        return ValidationResult(
          isValid: false,
          reason: 'Invalid answer format',
          severity: ViolationSeverity.medium,
        );
      }

      // 6. Check for duplicate submission
      final isDuplicate = await _checkDuplicateSubmission(
        battleId: battleId,
        userId: userId,
        questionIndex: questionIndex,
      );

      if (isDuplicate) {
        return ValidationResult(
          isValid: false,
          reason: 'Duplicate answer submission',
          severity: ViolationSeverity.high,
        );
      }

      // 7. Record answer timing
      final responseTime = answerSubmitTime.difference(questionStartTime);
      _recordAnswerTiming(
        userId: userId,
        questionIndex: questionIndex,
        responseTime: responseTime,
        isCorrect: answer == question.correctAnswer,
      );

      // 8. Check for suspicious patterns
      await _detectSuspiciousPatterns(
        battleId: battleId,
        userId: userId,
      );

      // All validations passed
      return ValidationResult(
        isValid: true,
        reason: 'Answer validated successfully',
      );
    } catch (e) {
      Logger.error('Error validating answer: $e');
      return ValidationResult(
        isValid: false,
        reason: 'Validation error: $e',
        severity: ViolationSeverity.critical,
      );
    }
  }

  /// Validate answer timing to prevent suspiciously fast responses
  ValidationResult _validateAnswerTiming({
    required DateTime questionStartTime,
    required DateTime answerSubmitTime,
    required String userId,
  }) {
    final responseTime = answerSubmitTime.difference(questionStartTime);

    // Check minimum time (prevent instant answers)
    if (responseTime < minimumAnswerTime) {
      Logger.warning('Answer too fast: $responseTime for user: $userId');
      _recordSuspiciousActivity(
        userId: userId,
        type: SuspiciousActivityType.tooFastAnswer,
        details: 'Answer submitted in ${responseTime.inMilliseconds}ms',
      );

      return ValidationResult(
        isValid: false,
        reason:
            'Answer submitted too quickly (${responseTime.inMilliseconds}ms)',
        severity: ViolationSeverity.high,
      );
    }

    // Check suspiciously fast (flag but don't reject)
    if (responseTime < suspiciouslyFastTime) {
      Logger.warning(
          'Suspiciously fast answer: $responseTime for user: $userId');
      _recordSuspiciousActivity(
        userId: userId,
        type: SuspiciousActivityType.suspiciouslyFast,
        details: 'Answer submitted in ${responseTime.inMilliseconds}ms',
      );
    }

    return ValidationResult(isValid: true);
  }

  /// Validate answer format based on question type
  bool _validateAnswerFormat(String answer, QuestionType type) {
    switch (type) {
      case QuestionType.multipleChoice:
        // Should be A, B, C, or D (or option text)
        return answer.isNotEmpty;

      case QuestionType.shortAnswer:
        // Should be non-empty text
        return answer.trim().isNotEmpty;

      case QuestionType.essay:
        // Should be at least 10 characters
        return answer.trim().length >= 10;
    }
  }

  /// Check for duplicate answer submission
  Future<bool> _checkDuplicateSubmission({
    required String battleId,
    required String userId,
    required int questionIndex,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('battles')
          .doc(battleId)
          .collection('answers')
          .where('userId', isEqualTo: userId)
          .where('questionIndex', isEqualTo: questionIndex)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      Logger.error('Error checking duplicate submission: $e');
      return false;
    }
  }

  /// Record answer timing for pattern analysis
  void _recordAnswerTiming({
    required String userId,
    required int questionIndex,
    required Duration responseTime,
    required bool isCorrect,
  }) {
    _answerHistory.putIfAbsent(userId, () => []);
    _answerHistory[userId]!.add(AnswerTiming(
      questionIndex: questionIndex,
      responseTime: responseTime,
      isCorrect: isCorrect,
      timestamp: DateTime.now(),
    ));

    // Keep only last 20 answers
    if (_answerHistory[userId]!.length > 20) {
      _answerHistory[userId]!.removeAt(0);
    }
  }

  /// Record suspicious activity
  void _recordSuspiciousActivity({
    required String userId,
    required SuspiciousActivityType type,
    required String details,
  }) {
    _suspiciousActivities.putIfAbsent(userId, () => []);
    _suspiciousActivities[userId]!.add(SuspiciousActivity(
      type: type,
      details: details,
      timestamp: DateTime.now(),
    ));

    Logger.warning(
        'Suspicious activity detected for $userId: $type - $details');

    // Check if should flag player
    if (_suspiciousActivities[userId]!.length >= maxSuspiciousActivities) {
      _flagPlayer(userId, 'Multiple suspicious activities detected');
    }
  }

  /// Detect suspicious answer patterns
  Future<void> _detectSuspiciousPatterns({
    required String battleId,
    required String userId,
  }) async {
    final history = _answerHistory[userId];
    if (history == null || history.length < 5) return;

    // Pattern 1: Consistently fast answers
    final recentAnswers = history.take(5).toList();
    final avgResponseTime = recentAnswers
            .map((a) => a.responseTime.inMilliseconds)
            .reduce((a, b) => a + b) /
        recentAnswers.length;

    if (avgResponseTime < suspiciouslyFastTime.inMilliseconds) {
      _recordSuspiciousActivity(
        userId: userId,
        type: SuspiciousActivityType.consistentlyFast,
        details:
            'Average response time: ${avgResponseTime}ms over last 5 answers',
      );
    }

    // Pattern 2: Perfect accuracy with fast answers
    final correctCount = recentAnswers.where((a) => a.isCorrect).length;
    final accuracy = correctCount / recentAnswers.length;

    if (accuracy >= suspiciousAccuracyThreshold && avgResponseTime < 3000) {
      _recordSuspiciousActivity(
        userId: userId,
        type: SuspiciousActivityType.perfectAccuracyWithSpeed,
        details:
            'Accuracy: ${(accuracy * 100).toStringAsFixed(1)}% with avg ${avgResponseTime}ms',
      );
    }

    // Pattern 3: Long correct streak with fast answers
    final correctStreak = _calculateCorrectStreak(history);
    if (correctStreak >= suspiciousStreakLength) {
      final streakAnswers = history.reversed.take(correctStreak).toList();
      final streakAvgTime = streakAnswers
              .map((a) => a.responseTime.inMilliseconds)
              .reduce((a, b) => a + b) /
          streakAnswers.length;

      if (streakAvgTime < 5000) {
        _recordSuspiciousActivity(
          userId: userId,
          type: SuspiciousActivityType.impossibleStreak,
          details:
              '$correctStreak correct answers in a row with avg ${streakAvgTime}ms',
        );
      }
    }

    // Pattern 4: Identical response times (possible automation)
    final responseTimes =
        recentAnswers.map((a) => a.responseTime.inMilliseconds).toList();
    if (_hasIdenticalValues(responseTimes, tolerance: 100)) {
      _recordSuspiciousActivity(
        userId: userId,
        type: SuspiciousActivityType.roboticTiming,
        details: 'Nearly identical response times detected',
      );
    }
  }

  /// Calculate current correct answer streak
  int _calculateCorrectStreak(List<AnswerTiming> history) {
    int streak = 0;
    for (final answer in history.reversed) {
      if (answer.isCorrect) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  /// Check if list has suspiciously identical values
  bool _hasIdenticalValues(List<int> values, {int tolerance = 100}) {
    if (values.length < 3) return false;

    final first = values.first;
    return values.every((v) => (v - first).abs() <= tolerance);
  }

  /// Flag player for suspicious activity
  Future<void> _flagPlayer(String userId, String reason) async {
    if (_flaggedPlayers.contains(userId)) return;

    _flaggedPlayers.add(userId);
    Logger.warning('FLAGGED PLAYER: $userId - Reason: $reason');

    try {
      // Record flag in Firestore
      await _firestore.collection('flaggedPlayers').doc(userId).set({
        'userId': userId,
        'reason': reason,
        'suspiciousActivities': _suspiciousActivities[userId]
                ?.map((a) => {
                      'type': a.type.name,
                      'details': a.details,
                      'timestamp': a.timestamp.toIso8601String(),
                    })
                .toList() ??
            [],
        'flaggedAt': FieldValue.serverTimestamp(),
        'status': 'under_review',
      });
    } catch (e) {
      Logger.error('Error flagging player: $e');
    }
  }

  /// Check if player is flagged
  bool isPlayerFlagged(String userId) {
    return _flaggedPlayers.contains(userId);
  }

  /// Get player's suspicious activity count
  int getSuspiciousActivityCount(String userId) {
    return _suspiciousActivities[userId]?.length ?? 0;
  }

  /// Get player's answer history
  List<AnswerTiming>? getAnswerHistory(String userId) {
    return _answerHistory[userId];
  }

  /// Clear player data (when battle ends)
  void clearPlayerData(String userId) {
    _answerHistory.remove(userId);
    _suspiciousActivities.remove(userId);
  }

  /// Generate security report for battle
  Future<SecurityReport> generateSecurityReport(String battleId) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) {
        throw Exception('Battle not found');
      }

      final battle = EnhancedBattle.fromMap(battleDoc.data()!);
      final reports = <PlayerSecurityReport>[];

      for (final participant in battle.participants) {
        final userId = participant.userId;
        final history = _answerHistory[userId];
        final suspicious = _suspiciousActivities[userId];
        final isFlagged = _flaggedPlayers.contains(userId);

        if (history != null) {
          final avgResponseTime = history
                  .map((a) => a.responseTime.inMilliseconds)
                  .reduce((a, b) => a + b) /
              history.length;

          final accuracy =
              history.where((a) => a.isCorrect).length / history.length;

          reports.add(PlayerSecurityReport(
            userId: userId,
            username: participant.username,
            totalAnswers: history.length,
            averageResponseTime:
                Duration(milliseconds: avgResponseTime.round()),
            accuracy: accuracy,
            suspiciousActivityCount: suspicious?.length ?? 0,
            isFlagged: isFlagged,
            suspiciousActivities: suspicious ?? [],
          ));
        }
      }

      return SecurityReport(
        battleId: battleId,
        playerReports: reports,
        totalFlaggedPlayers: reports.where((r) => r.isFlagged).length,
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error generating security report: $e');
      rethrow;
    }
  }

  /// Dispose and clean up
  void dispose() {
    _answerHistory.clear();
    _suspiciousActivities.clear();
    _flaggedPlayers.clear();
  }
}

// Supporting classes

class ValidationResult {
  final bool isValid;
  final String? reason;
  final ViolationSeverity? severity;

  ValidationResult({
    required this.isValid,
    this.reason,
    this.severity,
  });
}

enum ViolationSeverity {
  low,
  medium,
  high,
  critical,
}

class AnswerTiming {
  final int questionIndex;
  final Duration responseTime;
  final bool isCorrect;
  final DateTime timestamp;

  AnswerTiming({
    required this.questionIndex,
    required this.responseTime,
    required this.isCorrect,
    required this.timestamp,
  });
}

class SuspiciousActivity {
  final SuspiciousActivityType type;
  final String details;
  final DateTime timestamp;

  SuspiciousActivity({
    required this.type,
    required this.details,
    required this.timestamp,
  });
}

enum SuspiciousActivityType {
  tooFastAnswer, // < 500ms
  suspiciouslyFast, // < 1s
  consistentlyFast, // Avg < 1s over multiple answers
  perfectAccuracyWithSpeed, // 95%+ accuracy with fast answers
  impossibleStreak, // Long streak with fast answers
  roboticTiming, // Nearly identical response times
  duplicateSubmission, // Same answer submitted twice
  invalidAnswerFormat, // Malformed answer
}

class SecurityReport {
  final String battleId;
  final List<PlayerSecurityReport> playerReports;
  final int totalFlaggedPlayers;
  final DateTime generatedAt;

  SecurityReport({
    required this.battleId,
    required this.playerReports,
    required this.totalFlaggedPlayers,
    required this.generatedAt,
  });
}

class PlayerSecurityReport {
  final String userId;
  final String username;
  final int totalAnswers;
  final Duration averageResponseTime;
  final double accuracy;
  final int suspiciousActivityCount;
  final bool isFlagged;
  final List<SuspiciousActivity> suspiciousActivities;

  PlayerSecurityReport({
    required this.userId,
    required this.username,
    required this.totalAnswers,
    required this.averageResponseTime,
    required this.accuracy,
    required this.suspiciousActivityCount,
    required this.isFlagged,
    required this.suspiciousActivities,
  });
}
