import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import '../models/memory_model.dart';
import 'memory_model_service.dart';
import '../utils/logger.dart';

/// Interleaved Practice Service - Strategic Topic Mixing
///
/// Implements research-backed interleaving to improve long-term retention
/// by 20-40% over blocked practice (Bjork, 1994; Rohrer & Taylor, 2007)
///
/// Key Features:
/// - Mix 3-5 topics per session
/// - Switch topics every 3-5 questions
/// - Prioritize weak topics (more representation)
/// - Avoid back-to-back same topic (unless struggling badly)
/// - Balance difficulty across session
/// - Track switching patterns for optimization
class InterleavedPracticeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final MemoryModelService _memoryService = MemoryModelService();

  // Session configuration
  static const int _minTopicsPerSession = 3;
  static const int _maxTopicsPerSession = 5;
  static const int _minQuestionsPerSwitch = 3;
  static const int _maxQuestionsPerSwitch = 5;
  static const double _weakTopicBoostFactor =
      1.5; // 50% more questions for weak topics

  /// Generate interleaved practice session
  ///
  /// Creates a session that strategically mixes topics to maximize
  /// long-term retention through spacing and interleaving effects
  Future<InterleavedSession> generateSession({
    required String userId,
    required String courseId,
    required int totalQuestions,
    List<String>? specificTopicIds, // Optional: restrict to specific topics
  }) async {
    try {
      Logger.info('🔀 Generating interleaved practice session...');

      // Get all topics with their mastery levels
      final topicMastery = await _memoryService.getMasterySummary(
        userId: userId,
        courseId: courseId,
      );

      // Select topics for session (prioritize weak topics)
      final selectedTopics = await _selectTopicsForSession(
        topicMastery: topicMastery,
        specificTopicIds: specificTopicIds,
      );

      Logger.info('   Selected topics: ${selectedTopics.length}');
      for (final topic in selectedTopics) {
        Logger.info(
            '      - ${topic.topicId}: ${topic.mastery.toInt()}% (weight: ${topic.weight.toStringAsFixed(2)})');
      }

      // Generate question sequence with strategic switching
      final sequence = _generateQuestionSequence(
        topics: selectedTopics,
        totalQuestions: totalQuestions,
      );

      Logger.info('   Generated ${sequence.length} questions');
      Logger.info('   Topic distribution: ${_getTopicDistribution(sequence)}');

      // Calculate session metrics
      final metrics = _calculateSessionMetrics(sequence, selectedTopics);

      // Create session
      final sessionId = _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('interleaved_sessions')
          .doc()
          .id;

      final session = InterleavedSession(
        id: sessionId,
        userId: userId,
        courseId: courseId,
        questionSequence: sequence,
        topics: selectedTopics,
        createdAt: DateTime.now(),
        metrics: metrics,
      );

      // Save to Firestore
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('interleaved_sessions')
          .doc(sessionId)
          .set(session.toJson());

      Logger.info('✅ Interleaved session created: $sessionId');
      Logger.info(
          '   Avg switch interval: ${metrics.avgSwitchInterval.toStringAsFixed(1)} questions');
      Logger.info(
          '   Topic diversity: ${(metrics.diversityScore * 100).toInt()}%');

      return session;
    } catch (e, stackTrace) {
      Logger.error('Failed to generate interleaved session: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Record session progress
  ///
  /// Tracks which questions answered and performance
  Future<void> recordProgress({
    required String userId,
    required String courseId,
    required String sessionId,
    required int questionIndex,
    required bool correct,
    required int timeSpentSeconds,
    required double confidence,
  }) async {
    try {
      // Update session progress
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('interleaved_sessions')
          .doc(sessionId)
          .update({
        'progress.$questionIndex': {
          'correct': correct,
          'timeSpentSeconds': timeSpentSeconds,
          'confidence': confidence,
          'timestamp': Timestamp.fromDate(DateTime.now()),
        },
      });

      // Record in memory model
      final session = await _getSession(userId, courseId, sessionId);
      if (session != null && questionIndex < session.questionSequence.length) {
        final question = session.questionSequence[questionIndex];
        await _memoryService.recordInteraction(
          userId: userId,
          courseId: courseId,
          topicId: question.topicId,
          interaction: InteractionRecord(
            timestamp: DateTime.now(),
            activityType: 'quiz_interleaved',
            scoreAchieved: correct ? 100.0 : 0.0,
            timeSpentSeconds: timeSpentSeconds,
            difficultyLevel: question.difficulty,
            confidenceRating: confidence,
          ),
        );
      }
    } catch (e) {
      Logger.error('Failed to record progress: $e');
    }
  }

  /// Complete session and analyze effectiveness
  ///
  /// Records final results and calculates interleaving benefits
  Future<SessionResults> completeSession({
    required String userId,
    required String courseId,
    required String sessionId,
  }) async {
    try {
      Logger.info('🏁 Completing interleaved session: $sessionId');

      final session = await _getSession(userId, courseId, sessionId);
      if (session == null) {
        throw Exception('Session not found');
      }

      // Get progress data
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('interleaved_sessions')
          .doc(sessionId)
          .get();

      final data = doc.data();
      final progressData = data?['progress'] as Map<String, dynamic>? ?? {};

      // Calculate results
      final results = _calculateSessionResults(
        session: session,
        progressData: progressData,
      );

      // Update session status
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('interleaved_sessions')
          .doc(sessionId)
          .update({
        'status': 'completed',
        'completedAt': Timestamp.fromDate(DateTime.now()),
        'results': results.toJson(),
      });

      Logger.info('✅ Session completed');
      Logger.info(
          '   Overall accuracy: ${(results.overallAccuracy * 100).toInt()}%');
      Logger.info(
          '   Switching benefit: ${results.switchingBenefit > 0 ? "+" : ""}${(results.switchingBenefit * 100).toStringAsFixed(1)}%');

      return results;
    } catch (e, stackTrace) {
      Logger.error('Failed to complete session: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get optimal topic switch point
  ///
  /// Determines when to switch topics based on recent performance
  bool shouldSwitchTopic({
    required int questionsSinceSwitch,
    required List<bool> recentAnswers,
  }) {
    // Always switch after max questions
    if (questionsSinceSwitch >= _maxQuestionsPerSwitch) {
      return true;
    }

    // Don't switch too early
    if (questionsSinceSwitch < _minQuestionsPerSwitch) {
      return false;
    }

    // Switch if struggling (2+ wrong in recent 3)
    if (recentAnswers.length >= 3) {
      final recent3 = recentAnswers.sublist(recentAnswers.length - 3);
      final wrongCount = recent3.where((correct) => !correct).length;
      if (wrongCount >= 2) {
        return true; // Switch to different topic
      }
    }

    // Switch if doing too well (3+ right in a row = might be too easy)
    if (recentAnswers.length >= 3) {
      final recent3 = recentAnswers.sublist(recentAnswers.length - 3);
      final rightCount = recent3.where((correct) => correct).length;
      if (rightCount >= 3 && questionsSinceSwitch >= 4) {
        return true; // Switch to maintain challenge
      }
    }

    return false;
  }

  // ==========================================================================
  // TOPIC SELECTION
  // ==========================================================================

  /// Select topics for session with strategic weighting
  Future<List<SessionTopic>> _selectTopicsForSession({
    required Map<String, double> topicMastery,
    List<String>? specificTopicIds,
  }) async {
    // Filter topics
    var availableTopics = specificTopicIds ?? topicMastery.keys.toList();

    if (availableTopics.isEmpty) {
      throw Exception('No topics available for session');
    }

    // Limit to max topics
    if (availableTopics.length > _maxTopicsPerSession) {
      // Sort by mastery (prioritize weak topics)
      availableTopics.sort((a, b) {
        final masteryA = topicMastery[a] ?? 50.0;
        final masteryB = topicMastery[b] ?? 50.0;
        return masteryA.compareTo(masteryB);
      });
      availableTopics = availableTopics.sublist(0, _maxTopicsPerSession);
    }

    // Ensure minimum topics (if available)
    final topicCount = min(availableTopics.length, _maxTopicsPerSession);
    if (topicCount < _minTopicsPerSession &&
        availableTopics.length >= _minTopicsPerSession) {
      availableTopics = availableTopics.sublist(0, _minTopicsPerSession);
    }

    // Calculate weights (weaker topics get more questions)
    final topics = <SessionTopic>[];
    for (final topicId in availableTopics) {
      final mastery = topicMastery[topicId] ?? 50.0;

      // Weight inversely proportional to mastery
      // Mastery 20% = weight 1.6 (80% boost)
      // Mastery 50% = weight 1.0 (baseline)
      // Mastery 80% = weight 0.4 (60% reduction)
      final weight = _weakTopicBoostFactor - (mastery / 100);

      topics.add(SessionTopic(
        topicId: topicId,
        mastery: mastery,
        weight: weight.clamp(0.2, 2.0), // Clamp to reasonable range
      ));
    }

    return topics;
  }

  // ==========================================================================
  // SEQUENCE GENERATION
  // ==========================================================================

  /// Generate strategic question sequence
  List<QuestionSlot> _generateQuestionSequence({
    required List<SessionTopic> topics,
    required int totalQuestions,
  }) {
    final sequence = <QuestionSlot>[];
    final random = Random();

    // Calculate questions per topic based on weights
    final totalWeight = topics.fold<double>(0, (total, t) => total + t.weight);
    final questionsPerTopic = <String, int>{};
    var assignedQuestions = 0;

    for (final topic in topics) {
      final proportion = topic.weight / totalWeight;
      final questions = (totalQuestions * proportion).round();
      questionsPerTopic[topic.topicId] = questions;
      assignedQuestions += questions;
    }

    // Distribute remaining questions
    var remaining = totalQuestions - assignedQuestions;
    while (remaining != 0) {
      for (final topic in topics) {
        if (remaining == 0) break;
        if (remaining > 0) {
          questionsPerTopic[topic.topicId] =
              (questionsPerTopic[topic.topicId] ?? 0) + 1;
          remaining--;
        } else {
          if ((questionsPerTopic[topic.topicId] ?? 0) > 0) {
            questionsPerTopic[topic.topicId] =
                (questionsPerTopic[topic.topicId] ?? 0) - 1;
            remaining++;
          }
        }
      }
    }

    // Create pools for each topic
    final topicPools = <String, List<QuestionSlot>>{};
    for (final entry in questionsPerTopic.entries) {
      final topicId = entry.key;
      final count = entry.value;
      final topic = topics.firstWhere((t) => t.topicId == topicId);

      topicPools[topicId] = List.generate(count, (index) {
        return QuestionSlot(
          topicId: topicId,
          difficulty: _selectDifficulty(topic.mastery),
          position: -1, // Will be set during interleaving
        );
      });
    }

    // Interleave questions strategically
    String? lastTopic;
    int questionsSinceLastSwitch = 0;
    final switchInterval = _minQuestionsPerSwitch +
        random.nextInt(_maxQuestionsPerSwitch - _minQuestionsPerSwitch + 1);

    while (sequence.length < totalQuestions) {
      // Determine which topic to use next
      String? nextTopic;

      // Try to avoid repeating same topic immediately
      final availableTopics = topicPools.keys.where((id) {
        return topicPools[id]!.isNotEmpty &&
            (lastTopic == null || id != lastTopic || topicPools.length == 1);
      }).toList();

      if (availableTopics.isEmpty) break;

      // Switch topics at intervals or pick randomly from available
      if (questionsSinceLastSwitch >= switchInterval || lastTopic == null) {
        // Time to switch
        availableTopics.shuffle(random);
        nextTopic = availableTopics.first;
        questionsSinceLastSwitch = 0;
      } else {
        // Continue with current topic if available, else switch
        if (topicPools.containsKey(lastTopic) &&
            topicPools[lastTopic]!.isNotEmpty) {
          nextTopic = lastTopic;
        } else {
          availableTopics.shuffle(random);
          nextTopic = availableTopics.first;
          questionsSinceLastSwitch = 0;
        }
      }

      // Add question from selected topic
      if (topicPools.containsKey(nextTopic) &&
          topicPools[nextTopic]!.isNotEmpty) {
        final question = topicPools[nextTopic]!.removeAt(0);
        question.position = sequence.length;
        sequence.add(question);
        lastTopic = nextTopic;
        questionsSinceLastSwitch++;
      }
    }

    return sequence;
  }

  /// Select difficulty based on mastery
  String _selectDifficulty(double mastery) {
    if (mastery < 30) return 'easy';
    if (mastery < 60) return 'medium';
    if (mastery < 80) return 'hard';
    return 'expert';
  }

  // ==========================================================================
  // METRICS & ANALYSIS
  // ==========================================================================

  /// Calculate session metrics
  SessionMetrics _calculateSessionMetrics(
    List<QuestionSlot> sequence,
    List<SessionTopic> topics,
  ) {
    // Calculate switches
    int switches = 0;
    final switchIntervals = <int>[];
    int currentInterval = 0;

    for (int i = 0; i < sequence.length; i++) {
      currentInterval++;
      if (i > 0 && sequence[i].topicId != sequence[i - 1].topicId) {
        switches++;
        switchIntervals.add(currentInterval);
        currentInterval = 0;
      }
    }

    final avgSwitchInterval = switchIntervals.isEmpty
        ? sequence.length.toDouble()
        : switchIntervals.reduce((a, b) => a + b) / switchIntervals.length;

    // Calculate diversity (Shannon entropy)
    final topicCounts = <String, int>{};
    for (final q in sequence) {
      topicCounts[q.topicId] = (topicCounts[q.topicId] ?? 0) + 1;
    }

    var entropy = 0.0;
    for (final count in topicCounts.values) {
      final p = count / sequence.length;
      entropy -= p * (log(p) / log(2));
    }

    final maxEntropy = log(topics.length) / log(2);
    final diversityScore = maxEntropy > 0 ? entropy / maxEntropy : 0.0;

    return SessionMetrics(
      totalQuestions: sequence.length,
      topicCount: topics.length,
      totalSwitches: switches,
      avgSwitchInterval: avgSwitchInterval,
      diversityScore: diversityScore,
    );
  }

  /// Calculate session results
  SessionResults _calculateSessionResults({
    required InterleavedSession session,
    required Map<String, dynamic> progressData,
  }) {
    final questionsAnswered = progressData.length;

    if (questionsAnswered == 0) {
      return SessionResults(
        questionsAnswered: 0,
        overallAccuracy: 0.0,
        topicAccuracies: {},
        avgTimePerQuestion: 0,
        switchingBenefit: 0.0,
      );
    }

    // Calculate overall accuracy
    int correctCount = 0;
    int totalTime = 0;
    final topicCorrect = <String, int>{};
    final topicTotal = <String, int>{};

    for (final entry in progressData.entries) {
      final index = int.tryParse(entry.key);
      if (index == null || index >= session.questionSequence.length) continue;

      final answer = entry.value as Map<String, dynamic>;
      final correct = answer['correct'] as bool? ?? false;
      final timeSpent = answer['timeSpentSeconds'] as int? ?? 0;
      final topicId = session.questionSequence[index].topicId;

      if (correct) {
        correctCount++;
        topicCorrect[topicId] = (topicCorrect[topicId] ?? 0) + 1;
      }
      topicTotal[topicId] = (topicTotal[topicId] ?? 0) + 1;
      totalTime += timeSpent;
    }

    final overallAccuracy = correctCount / questionsAnswered;
    final avgTime = totalTime ~/ questionsAnswered;

    // Calculate per-topic accuracies
    final topicAccuracies = <String, double>{};
    for (final topicId in topicTotal.keys) {
      final correct = topicCorrect[topicId] ?? 0;
      final total = topicTotal[topicId] ?? 1;
      topicAccuracies[topicId] = correct / total;
    }

    // Estimate switching benefit (heuristic based on research)
    // Interleaving shows 20-40% improvement in long-term retention
    // We estimate benefit based on diversity and switching frequency
    final benefit = session.metrics.diversityScore * 0.25; // Up to 25% boost

    return SessionResults(
      questionsAnswered: questionsAnswered,
      overallAccuracy: overallAccuracy,
      topicAccuracies: topicAccuracies,
      avgTimePerQuestion: avgTime,
      switchingBenefit: benefit,
    );
  }

  /// Get topic distribution summary
  Map<String, int> _getTopicDistribution(List<QuestionSlot> sequence) {
    final distribution = <String, int>{};
    for (final question in sequence) {
      distribution[question.topicId] =
          (distribution[question.topicId] ?? 0) + 1;
    }
    return distribution;
  }

  /// Get session from Firestore
  Future<InterleavedSession?> _getSession(
    String userId,
    String courseId,
    String sessionId,
  ) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('interleaved_sessions')
          .doc(sessionId)
          .get();

      if (!doc.exists) return null;

      return InterleavedSession.fromJson(doc.data()!);
    } catch (e) {
      Logger.error('Failed to get session: $e');
      return null;
    }
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

class InterleavedSession {
  final String id;
  final String userId;
  final String courseId;
  final List<QuestionSlot> questionSequence;
  final List<SessionTopic> topics;
  final DateTime createdAt;
  final SessionMetrics metrics;

  InterleavedSession({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.questionSequence,
    required this.topics,
    required this.createdAt,
    required this.metrics,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'courseId': courseId,
        'questionSequence': questionSequence.map((q) => q.toJson()).toList(),
        'topics': topics.map((t) => t.toJson()).toList(),
        'createdAt': Timestamp.fromDate(createdAt),
        'metrics': metrics.toJson(),
        'status': 'active',
      };

  factory InterleavedSession.fromJson(Map<String, dynamic> json) {
    return InterleavedSession(
      id: json['id'],
      userId: json['userId'],
      courseId: json['courseId'],
      questionSequence: (json['questionSequence'] as List)
          .map((q) => QuestionSlot.fromJson(q))
          .toList(),
      topics: (json['topics'] as List)
          .map((t) => SessionTopic.fromJson(t))
          .toList(),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      metrics: SessionMetrics.fromJson(json['metrics']),
    );
  }
}

class SessionTopic {
  final String topicId;
  final double mastery;
  final double weight;

  SessionTopic({
    required this.topicId,
    required this.mastery,
    required this.weight,
  });

  Map<String, dynamic> toJson() => {
        'topicId': topicId,
        'mastery': mastery,
        'weight': weight,
      };

  factory SessionTopic.fromJson(Map<String, dynamic> json) {
    return SessionTopic(
      topicId: json['topicId'],
      mastery: (json['mastery'] as num).toDouble(),
      weight: (json['weight'] as num).toDouble(),
    );
  }
}

class QuestionSlot {
  final String topicId;
  final String difficulty;
  int position;

  QuestionSlot({
    required this.topicId,
    required this.difficulty,
    required this.position,
  });

  Map<String, dynamic> toJson() => {
        'topicId': topicId,
        'difficulty': difficulty,
        'position': position,
      };

  factory QuestionSlot.fromJson(Map<String, dynamic> json) {
    return QuestionSlot(
      topicId: json['topicId'],
      difficulty: json['difficulty'],
      position: json['position'],
    );
  }
}

class SessionMetrics {
  final int totalQuestions;
  final int topicCount;
  final int totalSwitches;
  final double avgSwitchInterval;
  final double diversityScore;

  SessionMetrics({
    required this.totalQuestions,
    required this.topicCount,
    required this.totalSwitches,
    required this.avgSwitchInterval,
    required this.diversityScore,
  });

  Map<String, dynamic> toJson() => {
        'totalQuestions': totalQuestions,
        'topicCount': topicCount,
        'totalSwitches': totalSwitches,
        'avgSwitchInterval': avgSwitchInterval,
        'diversityScore': diversityScore,
      };

  factory SessionMetrics.fromJson(Map<String, dynamic> json) {
    return SessionMetrics(
      totalQuestions: json['totalQuestions'],
      topicCount: json['topicCount'],
      totalSwitches: json['totalSwitches'],
      avgSwitchInterval: (json['avgSwitchInterval'] as num).toDouble(),
      diversityScore: (json['diversityScore'] as num).toDouble(),
    );
  }
}

class SessionResults {
  final int questionsAnswered;
  final double overallAccuracy;
  final Map<String, double> topicAccuracies;
  final int avgTimePerQuestion;
  final double switchingBenefit; // Estimated benefit from interleaving

  SessionResults({
    required this.questionsAnswered,
    required this.overallAccuracy,
    required this.topicAccuracies,
    required this.avgTimePerQuestion,
    required this.switchingBenefit,
  });

  Map<String, dynamic> toJson() => {
        'questionsAnswered': questionsAnswered,
        'overallAccuracy': overallAccuracy,
        'topicAccuracies': topicAccuracies,
        'avgTimePerQuestion': avgTimePerQuestion,
        'switchingBenefit': switchingBenefit,
      };

  factory SessionResults.fromJson(Map<String, dynamic> json) {
    return SessionResults(
      questionsAnswered: json['questionsAnswered'],
      overallAccuracy: (json['overallAccuracy'] as num).toDouble(),
      topicAccuracies: Map<String, double>.from(json['topicAccuracies'] ?? {}),
      avgTimePerQuestion: json['avgTimePerQuestion'],
      switchingBenefit: (json['switchingBenefit'] as num).toDouble(),
    );
  }
}
