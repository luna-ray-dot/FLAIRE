import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/memory_model.dart';
import 'memory_model_service.dart';
import '../utils/logger.dart';

/// REVOLUTIONARY Adaptive Difficulty Service - Emotion-aware & Flow State Optimized
///
/// Goes beyond simple accuracy tracking to include:
/// - Emotion detection (frustration, confidence, fatigue, boredom)
/// - Time pressure analysis (rushing vs overthinking)
/// - Flow state optimization (keep in 80% success zone)
/// - Hint usage patterns
/// - Confidence tracking
/// - Real-time difficulty adjustment
class AdaptiveDifficultyService {
  factory AdaptiveDifficultyService() => _instance;
  AdaptiveDifficultyService._internal();
  static final AdaptiveDifficultyService _instance =
      AdaptiveDifficultyService._internal();

  final MemoryModelService _memoryService = MemoryModelService();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Rolling window size for tracking recent performance
  static const int _windowSize = 10;

  // Accuracy thresholds for difficulty adjustment
  static const double _increaseThreshold = 0.80; // 80%+
  static const double _decreaseThreshold = 0.50; // <50%

  /// Get current adaptive difficulty level for a user and topic
  Future<String> getAdaptiveDifficulty({
    required String userId,
    required String topic,
    String defaultDifficulty = 'medium',
  }) async {
    try {
      final doc = await _firestore
          .collection('adaptive_difficulty')
          .doc('${userId}_$topic')
          .get();

      if (!doc.exists) {
        return defaultDifficulty;
      }

      final data = doc.data()!;
      return data['currentDifficulty'] ?? defaultDifficulty;
    } catch (e) {
      Logger.error('Error getting adaptive difficulty: $e');
      return defaultDifficulty;
    }
  }

  /// Update difficulty based on recent performance
  Future<String> updateAdaptiveDifficulty({
    required String userId,
    required String topic,
    required bool wasCorrect,
  }) async {
    try {
      final docRef =
          _firestore.collection('adaptive_difficulty').doc('${userId}_$topic');

      final doc = await docRef.get();

      // Initialize if doesn't exist
      if (!doc.exists) {
        await docRef.set({
          'userId': userId,
          'topic': topic,
          'currentDifficulty': 'medium',
          'recentAnswers': [wasCorrect],
          'totalAttempts': 1,
          'totalCorrect': wasCorrect ? 1 : 0,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        return 'medium';
      }

      // Get current data
      final data = doc.data()!;
      final currentDifficulty = data['currentDifficulty'] ?? 'medium';
      final recentAnswers = List<bool>.from(data['recentAnswers'] ?? []);
      final totalAttempts = (data['totalAttempts'] ?? 0) as int;
      final totalCorrect = (data['totalCorrect'] ?? 0) as int;

      // Add new answer to rolling window
      recentAnswers.add(wasCorrect);
      if (recentAnswers.length > _windowSize) {
        recentAnswers.removeAt(0); // Keep only last 10
      }

      // Calculate accuracy for rolling window
      final windowCorrect = recentAnswers.where((answer) => answer).length;
      final windowAccuracy =
          recentAnswers.isEmpty ? 0.0 : windowCorrect / recentAnswers.length;

      // Determine new difficulty
      final newDifficulty = _calculateNewDifficulty(
        currentDifficulty: currentDifficulty,
        windowAccuracy: windowAccuracy,
        totalAttempts: totalAttempts + 1,
      );

      // Log difficulty change
      if (newDifficulty != currentDifficulty) {
        Logger.info(
            'Difficulty adjusted for $userId/$topic: $currentDifficulty → $newDifficulty (accuracy: ${(windowAccuracy * 100).toStringAsFixed(1)}%)');
      }

      // Update Firestore
      await docRef.update({
        'currentDifficulty': newDifficulty,
        'recentAnswers': recentAnswers,
        'totalAttempts': totalAttempts + 1,
        'totalCorrect': totalCorrect + (wasCorrect ? 1 : 0),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      return newDifficulty;
    } catch (e) {
      Logger.error('Error updating adaptive difficulty: $e');
      return 'medium'; // Fallback to medium
    }
  }

  /// Calculate new difficulty level based on performance
  String _calculateNewDifficulty({
    required String currentDifficulty,
    required double windowAccuracy,
    required int totalAttempts,
  }) {
    // Need at least 5 attempts before adjusting
    if (totalAttempts < 5) {
      return currentDifficulty;
    }

    // Get difficulty levels in order
    const difficulties = ['easy', 'medium', 'hard', 'expert'];
    final currentIndex = difficulties.indexOf(currentDifficulty);

    // If not found, default to medium
    if (currentIndex == -1) {
      return 'medium';
    }

    // Check if should increase difficulty
    if (windowAccuracy >= _increaseThreshold) {
      // Don't go beyond expert
      if (currentIndex < difficulties.length - 1) {
        return difficulties[currentIndex + 1];
      }
    }

    // Check if should decrease difficulty
    if (windowAccuracy < _decreaseThreshold) {
      // Don't go below easy
      if (currentIndex > 0) {
        return difficulties[currentIndex - 1];
      }
    }

    // No change needed
    return currentDifficulty;
  }

  /// Get all adaptive difficulty levels for a user
  Future<Map<String, String>> getAllAdaptiveDifficulties(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('adaptive_difficulty')
          .where('userId', isEqualTo: userId)
          .get();

      final difficulties = <String, String>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final topic = data['topic'] ?? '';
        final difficulty = data['currentDifficulty'] ?? 'medium';
        if (topic.isNotEmpty) {
          difficulties[topic] = difficulty;
        }
      }

      return difficulties;
    } catch (e) {
      Logger.error('Error getting all adaptive difficulties: $e');
      return {};
    }
  }

  /// Get performance stats for a topic
  Future<Map<String, dynamic>> getTopicPerformanceStats({
    required String userId,
    required String topic,
  }) async {
    try {
      final doc = await _firestore
          .collection('adaptive_difficulty')
          .doc('${userId}_$topic')
          .get();

      if (!doc.exists) {
        return {
          'currentDifficulty': 'medium',
          'totalAttempts': 0,
          'totalCorrect': 0,
          'accuracy': 0.0,
          'recentAccuracy': 0.0,
        };
      }

      final data = doc.data()!;
      final totalAttempts = (data['totalAttempts'] ?? 0) as int;
      final totalCorrect = (data['totalCorrect'] ?? 0) as int;
      final recentAnswers = List<bool>.from(data['recentAnswers'] ?? []);

      final overallAccuracy =
          totalAttempts > 0 ? totalCorrect / totalAttempts : 0.0;

      final recentCorrect = recentAnswers.where((answer) => answer).length;
      final recentAccuracy =
          recentAnswers.isEmpty ? 0.0 : recentCorrect / recentAnswers.length;

      return {
        'currentDifficulty': data['currentDifficulty'] ?? 'medium',
        'totalAttempts': totalAttempts,
        'totalCorrect': totalCorrect,
        'accuracy': overallAccuracy,
        'recentAccuracy': recentAccuracy,
        'recentAnswers': recentAnswers.length,
      };
    } catch (e) {
      Logger.error('Error getting topic performance stats: $e');
      return {
        'currentDifficulty': 'medium',
        'totalAttempts': 0,
        'totalCorrect': 0,
        'accuracy': 0.0,
        'recentAccuracy': 0.0,
      };
    }
  }

  /// Reset adaptive difficulty for a topic (useful for testing or user request)
  Future<void> resetTopicDifficulty({
    required String userId,
    required String topic,
    String newDifficulty = 'medium',
  }) async {
    try {
      final docRef =
          _firestore.collection('adaptive_difficulty').doc('${userId}_$topic');

      await docRef.set({
        'userId': userId,
        'topic': topic,
        'currentDifficulty': newDifficulty,
        'recentAnswers': [],
        'totalAttempts': 0,
        'totalCorrect': 0,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      Logger.info(
          'Reset adaptive difficulty for $userId/$topic to $newDifficulty');
    } catch (e) {
      Logger.error('Error resetting topic difficulty: $e');
    }
  }

  /// Alias for resetTopicDifficulty (for consistency)
  Future<void> resetDifficulty({
    required String userId,
    required String topic,
  }) async {
    return resetTopicDifficulty(userId: userId, topic: topic);
  }

  /// Set manual difficulty override for a topic
  Future<void> setManualDifficulty({
    required String userId,
    required String topic,
    required String difficulty,
  }) async {
    try {
      final docRef =
          _firestore.collection('adaptive_difficulty').doc('${userId}_$topic');

      final doc = await docRef.get();

      if (doc.exists) {
        await docRef.update({
          'currentDifficulty': difficulty,
          'manualOverride': true,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } else {
        await docRef.set({
          'userId': userId,
          'topic': topic,
          'currentDifficulty': difficulty,
          'manualOverride': true,
          'recentAnswers': [],
          'totalAttempts': 0,
          'totalCorrect': 0,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }

      Logger.info('Set manual difficulty for $userId/$topic to $difficulty');
    } catch (e) {
      Logger.error('Error setting manual difficulty: $e');
      rethrow;
    }
  }

  /// Get difficulty recommendation for next question
  /// This method can be used by flashcard or battle systems
  Future<String> getNextQuestionDifficulty({
    required String userId,
    required String topic,
  }) async {
    // Get current adaptive difficulty
    final difficulty = await getAdaptiveDifficulty(
      userId: userId,
      topic: topic,
    );

    // Could add more sophisticated logic here
    // For example, occasionally include easier/harder questions for variety
    return difficulty;
  }

  /// Record answer and get updated difficulty (convenience method)
  Future<Map<String, dynamic>> recordAnswerAndGetDifficulty({
    required String userId,
    required String topic,
    required bool wasCorrect,
  }) async {
    try {
      // Update difficulty
      final newDifficulty = await updateAdaptiveDifficulty(
        userId: userId,
        topic: topic,
        wasCorrect: wasCorrect,
      );

      // Get stats
      final stats = await getTopicPerformanceStats(
        userId: userId,
        topic: topic,
      );

      return {
        'newDifficulty': newDifficulty,
        'stats': stats,
        'difficultyChanged': stats['currentDifficulty'] != newDifficulty,
      };
    } catch (e) {
      Logger.error('Error recording answer and getting difficulty: $e');
      return {
        'newDifficulty': 'medium',
        'stats': {},
        'difficultyChanged': false,
      };
    }
  }

  // ==========================================================================
  // 🚀 REVOLUTIONARY EMOTION-AWARE DIFFICULTY ADJUSTMENT
  // ==========================================================================

  /// Detect emotional state from performance patterns
  ///
  /// Analyzes:
  /// - Accuracy trends
  /// - Response time patterns
  /// - Hint usage
  /// - Confidence levels
  EmotionalState detectEmotionalState(SessionPerformance perf) {
    // FRUSTRATED: Low accuracy + fast answers (rushing) or many hints
    if (perf.recentAccuracy < 0.5 &&
        (perf.avgTimePerQuestion < 10 || perf.hintsUsedRecently > 2)) {
      return EmotionalState.frustrated;
    }

    // CONFIDENT: High accuracy + fast answers + high confidence
    if (perf.recentAccuracy > 0.85 && perf.avgConfidence > 0.8) {
      return EmotionalState.confident;
    }

    // FATIGUED: Declining accuracy + slow answers
    if (perf.accuracyTrend < -0.1 && perf.avgTimePerQuestion > 60) {
      return EmotionalState.fatigued;
    }

    // STRUGGLING: Low accuracy + long time + low confidence
    if (perf.recentAccuracy < 0.6 &&
        perf.avgTimePerQuestion > 45 &&
        perf.avgConfidence < 0.5) {
      return EmotionalState.struggling;
    }

    // BORED: High accuracy + very fast answers
    if (perf.recentAccuracy > 0.9 && perf.avgTimePerQuestion < 15) {
      return EmotionalState.bored;
    }

    return EmotionalState.focused;
  }

  /// Calculate next question difficulty with emotion awareness
  ///
  /// Returns difficulty (0.0-1.0) that optimizes for flow state
  Future<DifficultyRecommendation> calculateNextDifficulty({
    required String userId,
    required String courseId,
    required String topicId,
  }) async {
    try {
      Logger.info('🎯 Calculating emotion-aware difficulty...');

      // Get recent session performance
      final sessionPerf = await _getSessionPerformance(userId, courseId);

      // Detect emotional state
      final emotionalState = detectEmotionalState(sessionPerf);

      // Get topic mastery
      final mastery = await _memoryService.getMasterySummary(
        userId: userId,
        courseId: courseId,
      );

      final topicMastery = mastery[topicId] ?? 50.0;

      // Calculate base difficulty from mastery (target 80% success)
      var difficulty = (topicMastery / 100) * 0.85;

      // Adjust for emotional state
      difficulty = _adjustForEmotion(difficulty, emotionalState, sessionPerf);

      // Adjust for time pressure
      difficulty = _adjustForTimePressure(difficulty, sessionPerf);

      // Clamp to reasonable bounds
      difficulty = difficulty.clamp(0.1, 1.0);

      Logger.info('   Emotion: ${emotionalState.toString().split('.').last}');
      Logger.info('   Difficulty: ${difficulty.toStringAsFixed(2)}');

      return DifficultyRecommendation(
        difficulty: difficulty,
        emotionalState: emotionalState,
        reasoning: _generateReasoning(
          difficulty,
          emotionalState,
          sessionPerf,
          topicMastery,
        ),
        confidenceLevel: _calculateConfidence(sessionPerf),
      );
    } catch (e, stackTrace) {
      Logger.error('Failed to calculate difficulty: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Record question response with emotion tracking
  Future<void> recordResponse({
    required String userId,
    required String courseId,
    required String topicId,
    required QuestionResponse response,
  }) async {
    try {
      // Save to session history
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('sessions')
          .doc('current')
          .collection('responses')
          .add({
        'courseId': courseId,
        'topicId': topicId,
        'correct': response.correct,
        'timeSpentSeconds': response.timeSpentSeconds,
        'difficulty': response.difficulty,
        'confidenceBefore': response.confidenceBefore,
        'confidenceAfter': response.confidenceAfter,
        'hintsUsed': response.hintsUsed,
        'timestamp': Timestamp.fromDate(DateTime.now()),
      });

      // Update memory model
      await _memoryService.recordInteraction(
        userId: userId,
        courseId: courseId,
        topicId: topicId,
        interaction: InteractionRecord(
          timestamp: DateTime.now(),
          activityType: 'quiz',
          scoreAchieved: response.correct ? 100.0 : 0.0,
          timeSpentSeconds: response.timeSpentSeconds,
          difficultyLevel: _difficultyToString(response.difficulty),
          confidenceRating: response.confidenceAfter,
        ),
      );
    } catch (e) {
      Logger.error('Failed to record response: $e');
    }
  }

  // ==========================================================================
  // EMOTION ADJUSTMENT ALGORITHMS
  // ==========================================================================

  double _adjustForEmotion(
    double baseDifficulty,
    EmotionalState emotion,
    SessionPerformance perf,
  ) {
    switch (emotion) {
      case EmotionalState.frustrated:
        return baseDifficulty * 0.6; // Drop significantly
      case EmotionalState.struggling:
        return baseDifficulty * 0.8; // Gentle reduction
      case EmotionalState.fatigued:
        return baseDifficulty * 0.7; // Reduce, suggest break
      case EmotionalState.bored:
        return baseDifficulty * 1.3; // Increase challenge
      case EmotionalState.confident:
        return baseDifficulty * 1.15; // Moderate increase
      case EmotionalState.anxious:
        return baseDifficulty * 0.85; // Slight reduction
      case EmotionalState.focused:
        return baseDifficulty; // Maintain
      case EmotionalState.flow:
        return baseDifficulty; // Optimal state, maintain
      case EmotionalState.neutral:
        return baseDifficulty; // Normal state, maintain
    }
  }

  double _adjustForTimePressure(double difficulty, SessionPerformance perf) {
    // Fast + incorrect = rushing (increase difficulty to force thinking)
    if (perf.avgTimePerQuestion < 15 && perf.recentAccuracy < 0.7) {
      return difficulty * 1.2;
    }

    // Slow + correct = overthinking (decrease slightly)
    if (perf.avgTimePerQuestion > 60 && perf.recentAccuracy > 0.8) {
      return difficulty * 0.95;
    }

    return difficulty;
  }

  String _generateReasoning(
    double difficulty,
    EmotionalState emotion,
    SessionPerformance perf,
    double mastery,
  ) {
    final parts = <String>[];

    if (mastery < 40) {
      parts.add('Building foundation');
    } else if (mastery < 70) {
      parts.add('Making progress');
    } else {
      parts.add('Strong mastery');
    }

    switch (emotion) {
      case EmotionalState.frustrated:
        parts.add('Easing up to rebuild confidence');
        break;
      case EmotionalState.struggling:
        parts.add('Slightly easier to consolidate');
        break;
      case EmotionalState.bored:
        parts.add('Adding challenge');
        break;
      case EmotionalState.confident:
        parts.add('Moderate challenge');
        break;
      case EmotionalState.fatigued:
        parts.add('Consider break soon');
        break;
      default:
        break;
    }

    if (perf.accuracyTrend > 0.1) {
      parts.add('Improving');
    } else if (perf.accuracyTrend < -0.1) {
      parts.add('Declining');
    }

    return parts.join('. ');
  }

  double _calculateConfidence(SessionPerformance perf) {
    if (perf.totalQuestions < 3) return 0.4;
    if (perf.totalQuestions < 5) return 0.6;
    if (perf.totalQuestions < 10) return 0.8;
    return 0.95;
  }

  String _difficultyToString(double difficulty) {
    if (difficulty < 0.3) return 'easy';
    if (difficulty < 0.6) return 'medium';
    if (difficulty < 0.8) return 'hard';
    return 'exam';
  }

  Future<SessionPerformance> _getSessionPerformance(
    String userId,
    String courseId,
  ) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('sessions')
        .doc('current')
        .collection('responses')
        .orderBy('timestamp', descending: true)
        .limit(10)
        .get();

    if (snapshot.docs.isEmpty) {
      return SessionPerformance(
        recentAccuracy: 0.7,
        avgTimePerQuestion: 30,
        avgConfidence: 0.6,
        accuracyTrend: 0.0,
        hintsUsedRecently: 0,
        totalQuestions: 0,
      );
    }

    final responses = snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'correct': data['correct'] as bool,
        'timeSpentSeconds': data['timeSpentSeconds'] as int,
        'confidenceBefore':
            (data['confidenceBefore'] as num?)?.toDouble() ?? 0.5,
        'confidenceAfter': (data['confidenceAfter'] as num?)?.toDouble() ?? 0.5,
        'hintsUsed': data['hintsUsed'] as int? ?? 0,
      };
    }).toList();

    final correctCount = responses.where((r) => r['correct'] as bool).length;
    final accuracy = correctCount / responses.length;

    final avgTime = responses
            .map((r) => r['timeSpentSeconds'] as int)
            .reduce((a, b) => a + b) /
        responses.length;

    final avgConf = responses
            .map((r) => r['confidenceAfter'] as double)
            .reduce((a, b) => a + b) /
        responses.length;

    final firstHalf = responses.sublist(responses.length ~/ 2);
    final secondHalf = responses.sublist(0, responses.length ~/ 2);

    final firstHalfAcc =
        firstHalf.where((r) => r['correct'] as bool).length / firstHalf.length;
    final secondHalfAcc = secondHalf.where((r) => r['correct'] as bool).length /
        secondHalf.length;

    final trend = secondHalfAcc - firstHalfAcc;

    final hintsUsed =
        responses.map((r) => r['hintsUsed'] as int).reduce((a, b) => a + b);

    return SessionPerformance(
      recentAccuracy: accuracy,
      avgTimePerQuestion: avgTime.toInt(),
      avgConfidence: avgConf,
      accuracyTrend: trend,
      hintsUsedRecently: hintsUsed,
      totalQuestions: responses.length,
    );
  }
}

// ==========================================================================
// DATA MODELS FOR EMOTION-AWARE DIFFICULTY
// ==========================================================================

class DifficultyRecommendation {
  final double difficulty;
  final EmotionalState emotionalState;
  final String reasoning;
  final double confidenceLevel;

  DifficultyRecommendation({
    required this.difficulty,
    required this.emotionalState,
    required this.reasoning,
    required this.confidenceLevel,
  });
}

class QuestionResponse {
  final bool correct;
  final int timeSpentSeconds;
  final double difficulty;
  final double confidenceBefore;
  final double confidenceAfter;
  final int hintsUsed;

  QuestionResponse({
    required this.correct,
    required this.timeSpentSeconds,
    required this.difficulty,
    required this.confidenceBefore,
    required this.confidenceAfter,
    required this.hintsUsed,
  });
}

class SessionPerformance {
  final double recentAccuracy;
  final int avgTimePerQuestion;
  final double avgConfidence;
  final double accuracyTrend;
  final int hintsUsedRecently;
  final int totalQuestions;

  SessionPerformance({
    required this.recentAccuracy,
    required this.avgTimePerQuestion,
    required this.avgConfidence,
    required this.accuracyTrend,
    required this.hintsUsedRecently,
    required this.totalQuestions,
  });
}
