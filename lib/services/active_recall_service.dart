import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/memory_model.dart';
import 'memory_model_service.dart';
import '../utils/logger.dart';

/// Active Recall Service - Question-First Learning with Progressive Hints
///
/// Implements research-backed active recall to improve memory by 50%
/// over passive re-reading (Karpicke & Blunt, 2011)
///
/// Key Features:
/// - Question displayed FIRST (answer hidden)
/// - 3-level progressive hint system
/// - Confidence rating BEFORE answer reveal
/// - Self-assessment AFTER answer reveal
/// - Hint penalty tracking
/// - Retrieval strength calculation
///
/// Research Basis:
/// - Testing effect (Roediger & Karpicke, 2006): Retrieval practice > re-reading
/// - Generation effect (Slamecka & Graf, 1978): Self-generated > recognition
/// - Hypercorrection effect (Butterfield & Metcalfe, 2001): High-confidence errors fixed better
class ActiveRecallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MemoryModelService _memoryService = MemoryModelService();

  // Scoring penalties for hint usage
  static const double _hint1Penalty = 0.10; // -10% for first hint
  static const double _hint2Penalty = 0.25; // -25% for second hint
  static const double _hint3Penalty = 0.45; // -45% for third hint

  /// Start active recall session
  ///
  /// Creates a question-first learning session where answer is hidden
  /// until student attempts retrieval
  Future<ActiveRecallSession> startSession({
    required String userId,
    required String courseId,
    required String topicId,
    required String questionId,
    required String questionText,
    required List<String> hints,
  }) async {
    try {
      Logger.info('🧠 Starting active recall session...');

      final sessionId = _firestore
          .collection('users')
          .doc(userId)
          .collection('active_recall_sessions')
          .doc()
          .id;

      final session = ActiveRecallSession(
        id: sessionId,
        userId: userId,
        courseId: courseId,
        topicId: topicId,
        questionId: questionId,
        questionText: questionText,
        hints: hints,
        startedAt: DateTime.now(),
        state: RecallState.questionDisplayed,
        hintsUsed: 0,
        confidenceBeforeReveal: null,
        confidenceAfterReveal: null,
      );

      // Save to Firestore
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('active_recall_sessions')
          .doc(sessionId)
          .set(session.toJson());

      Logger.info('✅ Active recall session started: $sessionId');

      return session;
    } catch (e, stackTrace) {
      Logger.error('Failed to start active recall session: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Request hint (progressive disclosure)
  ///
  /// Reveals hints progressively, tracking usage for scoring
  Future<HintResponse> requestHint({
    required String userId,
    required String sessionId,
  }) async {
    try {
      Logger.info('💡 Hint requested for session: $sessionId');

      final session = await _getSession(userId, sessionId);
      if (session == null) {
        throw Exception('Session not found');
      }

      // Check if hints available
      if (session.hintsUsed >= session.hints.length) {
        return HintResponse(
          hintText: 'No more hints available',
          hintLevel: session.hintsUsed,
          hintsRemaining: 0,
          penalty: _calculateTotalPenalty(session.hintsUsed),
        );
      }

      // Get next hint
      final hintLevel = session.hintsUsed;
      final hintText = session.hints[hintLevel];
      final hintsRemaining = session.hints.length - (hintLevel + 1);

      // Update session
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('active_recall_sessions')
          .doc(sessionId)
          .update({
        'hintsUsed': hintLevel + 1,
        'hintRequestedAt.$hintLevel': Timestamp.fromDate(DateTime.now()),
      });

      final penalty = _calculateTotalPenalty(hintLevel + 1);

      Logger.info('   Hint level ${hintLevel + 1} revealed');
      Logger.info('   Current penalty: ${(penalty * 100).toInt()}%');

      return HintResponse(
        hintText: hintText,
        hintLevel: hintLevel + 1,
        hintsRemaining: hintsRemaining,
        penalty: penalty,
      );
    } catch (e, stackTrace) {
      Logger.error('Failed to request hint: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Record confidence BEFORE answer reveal
  ///
  /// Critical for hypercorrection effect - high confidence errors
  /// are remembered better when corrected
  Future<void> recordConfidenceBeforeReveal({
    required String userId,
    required String sessionId,
    required double confidence,
  }) async {
    try {
      Logger.info(
          '📊 Recording pre-reveal confidence: ${(confidence * 100).toInt()}%');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('active_recall_sessions')
          .doc(sessionId)
          .update({
        'confidenceBeforeReveal': confidence,
        'confidenceRecordedAt': Timestamp.fromDate(DateTime.now()),
        'state': RecallState.confidenceRecorded.toString().split('.').last,
      });

      Logger.info('✅ Pre-reveal confidence recorded');
    } catch (e) {
      Logger.error('Failed to record confidence: $e');
    }
  }

  /// Reveal answer and record self-assessment
  ///
  /// Shows answer and asks student to self-assess correctness
  Future<RecallResult> revealAnswerAndAssess({
    required String userId,
    required String sessionId,
    required bool selfAssessedCorrect,
    required double confidenceAfterReveal,
    required int timeSpentSeconds,
  }) async {
    try {
      Logger.info('🎯 Revealing answer and recording assessment...');

      final session = await _getSession(userId, sessionId);
      if (session == null) {
        throw Exception('Session not found');
      }

      // Calculate score with hint penalty
      final baseScore = selfAssessedCorrect ? 100.0 : 0.0;
      final penalty = _calculateTotalPenalty(session.hintsUsed);
      final finalScore = baseScore * (1.0 - penalty);

      // Calculate retrieval strength (0-100)
      // Factors: correctness, confidence match, time, hints used
      final retrievalStrength = _calculateRetrievalStrength(
        correct: selfAssessedCorrect,
        confidenceBefore: session.confidenceBeforeReveal ?? 0.5,
        confidenceAfter: confidenceAfterReveal,
        hintsUsed: session.hintsUsed,
        timeSpentSeconds: timeSpentSeconds,
      );

      // Detect confidence calibration
      final calibration = _assessConfidenceCalibration(
        correct: selfAssessedCorrect,
        confidenceBefore: session.confidenceBeforeReveal ?? 0.5,
      );

      // Update session
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('active_recall_sessions')
          .doc(sessionId)
          .update({
        'selfAssessedCorrect': selfAssessedCorrect,
        'confidenceAfterReveal': confidenceAfterReveal,
        'finalScore': finalScore,
        'retrievalStrength': retrievalStrength,
        'calibration': calibration.toString().split('.').last,
        'completedAt': Timestamp.fromDate(DateTime.now()),
        'timeSpentSeconds': timeSpentSeconds,
        'state': RecallState.completed.toString().split('.').last,
      });

      // Record in memory model
      await _memoryService.recordInteraction(
        userId: userId,
        courseId: session.courseId,
        topicId: session.topicId,
        interaction: InteractionRecord(
          timestamp: DateTime.now(),
          activityType: 'active_recall',
          scoreAchieved: finalScore,
          timeSpentSeconds: timeSpentSeconds,
          difficultyLevel: 'medium',
          confidenceRating: confidenceAfterReveal,
        ),
      );

      final result = RecallResult(
        correct: selfAssessedCorrect,
        baseScore: baseScore,
        penalty: penalty,
        finalScore: finalScore,
        retrievalStrength: retrievalStrength,
        calibration: calibration,
        hintsUsed: session.hintsUsed,
        confidenceBeforeReveal: session.confidenceBeforeReveal ?? 0.5,
        confidenceAfterReveal: confidenceAfterReveal,
      );

      Logger.info('✅ Recall session completed');
      Logger.info('   Base score: ${baseScore.toInt()}%');
      Logger.info('   Penalty: ${(penalty * 100).toInt()}%');
      Logger.info('   Final score: ${finalScore.toInt()}%');
      Logger.info('   Retrieval strength: ${retrievalStrength.toInt()}%');
      Logger.info('   Calibration: ${calibration.toString().split('.').last}');

      return result;
    } catch (e, stackTrace) {
      Logger.error('Failed to complete recall session: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get session statistics
  ///
  /// Analyzes effectiveness of active recall for this student
  Future<RecallStatistics> getStatistics({
    required String userId,
    required String courseId,
    String? topicId,
  }) async {
    try {
      Logger.info('📈 Calculating active recall statistics...');

      var query = _firestore
          .collection('users')
          .doc(userId)
          .collection('active_recall_sessions')
          .where('courseId', isEqualTo: courseId)
          .where('state',
              isEqualTo: RecallState.completed.toString().split('.').last);

      if (topicId != null) {
        query = query.where('topicId', isEqualTo: topicId);
      }

      final snapshot = await query.get();

      if (snapshot.docs.isEmpty) {
        return RecallStatistics(
          totalSessions: 0,
          avgRetrievalStrength: 0.0,
          avgHintsUsed: 0.0,
          calibrationAccuracy: 0.0,
          improvementRate: 0.0,
        );
      }

      // Calculate metrics
      var totalStrength = 0.0;
      var totalHints = 0;
      var wellCalibratedCount = 0;
      final strengthOverTime = <DateTime, double>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final strength =
            (data['retrievalStrength'] as num?)?.toDouble() ?? 50.0;
        final hints = data['hintsUsed'] as int? ?? 0;
        final calibration = data['calibration'] as String?;
        final completedAt = (data['completedAt'] as Timestamp?)?.toDate();

        totalStrength += strength;
        totalHints += hints;

        if (calibration == 'wellCalibrated') {
          wellCalibratedCount++;
        }

        if (completedAt != null) {
          strengthOverTime[completedAt] = strength;
        }
      }

      final avgStrength = totalStrength / snapshot.docs.length;
      final avgHints = totalHints / snapshot.docs.length;
      final calibrationAccuracy = wellCalibratedCount / snapshot.docs.length;

      // Calculate improvement rate (linear regression on strength over time)
      final improvementRate = _calculateImprovementRate(strengthOverTime);

      Logger.info('✅ Statistics calculated');
      Logger.info('   Total sessions: ${snapshot.docs.length}');
      Logger.info('   Avg retrieval strength: ${avgStrength.toInt()}%');
      Logger.info('   Avg hints used: ${avgHints.toStringAsFixed(1)}');
      Logger.info(
          '   Calibration accuracy: ${(calibrationAccuracy * 100).toInt()}%');

      return RecallStatistics(
        totalSessions: snapshot.docs.length,
        avgRetrievalStrength: avgStrength,
        avgHintsUsed: avgHints,
        calibrationAccuracy: calibrationAccuracy,
        improvementRate: improvementRate,
      );
    } catch (e, stackTrace) {
      Logger.error('Failed to calculate statistics: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ==========================================================================
  // CALCULATION METHODS
  // ==========================================================================

  /// Calculate total penalty from hints used
  double _calculateTotalPenalty(int hintsUsed) {
    var penalty = 0.0;
    if (hintsUsed >= 1) penalty += _hint1Penalty;
    if (hintsUsed >= 2) penalty += _hint2Penalty;
    if (hintsUsed >= 3) penalty += _hint3Penalty;
    return penalty.clamp(0.0, 0.8); // Max 80% penalty
  }

  /// Calculate retrieval strength (0-100)
  ///
  /// Measures how strong the memory retrieval was
  /// Higher strength = better long-term retention
  double _calculateRetrievalStrength({
    required bool correct,
    required double confidenceBefore,
    required double confidenceAfter,
    required int hintsUsed,
    required int timeSpentSeconds,
  }) {
    if (!correct) {
      // Incorrect retrieval has low strength
      return 20.0;
    }

    var strength = 100.0;

    // Penalty for hints used
    strength -= hintsUsed * 15; // -15% per hint

    // Penalty for low pre-reveal confidence (lucky guess)
    if (confidenceBefore < 0.5) {
      strength -= (0.5 - confidenceBefore) * 40; // Up to -20%
    }

    // Bonus for high pre-reveal confidence (strong memory)
    if (confidenceBefore > 0.7) {
      strength += (confidenceBefore - 0.7) * 20; // Up to +6%
    }

    // Penalty for very long time (struggled to retrieve)
    if (timeSpentSeconds > 60) {
      strength -=
          ((timeSpentSeconds - 60) / 60) * 10; // -10% per minute over 1 min
    }

    // Bonus for fast retrieval (< 30 seconds)
    if (timeSpentSeconds < 30) {
      strength += (30 - timeSpentSeconds) / 30 * 10; // Up to +10%
    }

    return strength.clamp(20.0, 100.0);
  }

  /// Assess confidence calibration
  ///
  /// How well does student's confidence match actual correctness?
  ConfidenceCalibration _assessConfidenceCalibration({
    required bool correct,
    required double confidenceBefore,
  }) {
    if (correct && confidenceBefore >= 0.7) {
      return ConfidenceCalibration.wellCalibrated; // Correct + confident
    } else if (!correct && confidenceBefore < 0.5) {
      return ConfidenceCalibration.wellCalibrated; // Incorrect + uncertain
    } else if (!correct && confidenceBefore >= 0.7) {
      return ConfidenceCalibration
          .overconfident; // Wrong but confident (hypercorrection!)
    } else if (correct && confidenceBefore < 0.5) {
      return ConfidenceCalibration.underconfident; // Right but uncertain
    } else {
      return ConfidenceCalibration.moderate;
    }
  }

  /// Calculate improvement rate over time
  double _calculateImprovementRate(Map<DateTime, double> strengthOverTime) {
    if (strengthOverTime.length < 2) return 0.0;

    final sortedEntries = strengthOverTime.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    // Simple linear regression
    var n = sortedEntries.length;
    var sumX = 0.0;
    var sumY = 0.0;
    var sumXY = 0.0;
    var sumX2 = 0.0;

    for (int i = 0; i < n; i++) {
      final x = i.toDouble();
      final y = sortedEntries[i].value;
      sumX += x;
      sumY += y;
      sumXY += x * y;
      sumX2 += x * x;
    }

    final slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);
    return slope; // Points of improvement per session
  }

  /// Get session from Firestore
  Future<ActiveRecallSession?> _getSession(
      String userId, String sessionId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('active_recall_sessions')
          .doc(sessionId)
          .get();

      if (!doc.exists) return null;

      return ActiveRecallSession.fromJson(doc.data()!);
    } catch (e) {
      Logger.error('Failed to get session: $e');
      return null;
    }
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

class ActiveRecallSession {
  final String id;
  final String userId;
  final String courseId;
  final String topicId;
  final String questionId;
  final String questionText;
  final List<String> hints;
  final DateTime startedAt;
  final RecallState state;
  final int hintsUsed;
  final double? confidenceBeforeReveal;
  final double? confidenceAfterReveal;

  ActiveRecallSession({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.topicId,
    required this.questionId,
    required this.questionText,
    required this.hints,
    required this.startedAt,
    required this.state,
    required this.hintsUsed,
    this.confidenceBeforeReveal,
    this.confidenceAfterReveal,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'courseId': courseId,
        'topicId': topicId,
        'questionId': questionId,
        'questionText': questionText,
        'hints': hints,
        'startedAt': Timestamp.fromDate(startedAt),
        'state': state.toString().split('.').last,
        'hintsUsed': hintsUsed,
        'confidenceBeforeReveal': confidenceBeforeReveal,
        'confidenceAfterReveal': confidenceAfterReveal,
      };

  factory ActiveRecallSession.fromJson(Map<String, dynamic> json) {
    return ActiveRecallSession(
      id: json['id'],
      userId: json['userId'],
      courseId: json['courseId'],
      topicId: json['topicId'],
      questionId: json['questionId'],
      questionText: json['questionText'],
      hints: List<String>.from(json['hints'] ?? []),
      startedAt: (json['startedAt'] as Timestamp).toDate(),
      state: RecallState.values.firstWhere(
        (e) => e.toString().split('.').last == json['state'],
        orElse: () => RecallState.questionDisplayed,
      ),
      hintsUsed: json['hintsUsed'] ?? 0,
      confidenceBeforeReveal:
          (json['confidenceBeforeReveal'] as num?)?.toDouble(),
      confidenceAfterReveal:
          (json['confidenceAfterReveal'] as num?)?.toDouble(),
    );
  }
}

enum RecallState {
  questionDisplayed, // Question shown, answer hidden
  confidenceRecorded, // Student rated confidence
  completed, // Answer revealed, self-assessed
}

class HintResponse {
  final String hintText;
  final int hintLevel;
  final int hintsRemaining;
  final double penalty;

  HintResponse({
    required this.hintText,
    required this.hintLevel,
    required this.hintsRemaining,
    required this.penalty,
  });
}

class RecallResult {
  final bool correct;
  final double baseScore;
  final double penalty;
  final double finalScore;
  final double retrievalStrength;
  final ConfidenceCalibration calibration;
  final int hintsUsed;
  final double confidenceBeforeReveal;
  final double confidenceAfterReveal;

  RecallResult({
    required this.correct,
    required this.baseScore,
    required this.penalty,
    required this.finalScore,
    required this.retrievalStrength,
    required this.calibration,
    required this.hintsUsed,
    required this.confidenceBeforeReveal,
    required this.confidenceAfterReveal,
  });
}

enum ConfidenceCalibration {
  wellCalibrated, // Confidence matches correctness
  overconfident, // Wrong but confident (best for learning!)
  underconfident, // Right but uncertain
  moderate, // In between
}

class RecallStatistics {
  final int totalSessions;
  final double avgRetrievalStrength;
  final double avgHintsUsed;
  final double calibrationAccuracy;
  final double improvementRate;

  RecallStatistics({
    required this.totalSessions,
    required this.avgRetrievalStrength,
    required this.avgHintsUsed,
    required this.calibrationAccuracy,
    required this.improvementRate,
  });
}
