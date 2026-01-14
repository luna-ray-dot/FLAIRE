import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/memory_model.dart';
import '../utils/logger.dart';

/// Metacognitive Reflection Service - Self-Awareness & Learning Strategy
///
/// Implements metacognitive practices to improve self-regulation and
/// learning effectiveness (Dunlosky et al., 2013; Zimmerman, 2002)
///
/// Key Features:
/// - Post-session reflection prompts
/// - "What was hardest?" analysis
/// - "What clicked?" insight tracking
/// - Strategy effectiveness measurement
/// - Learning pattern detection
/// - Personalized recommendations
///
/// Research Basis:
/// - Dunlosky et al. (2013): Metacognition improves self-regulated learning
/// - Zimmerman (2002): Self-reflection is key to mastery
/// - Schraw & Dennison (1994): Metacognitive awareness predicts achievement
class MetacognitiveReflectionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Start reflection session after study session
  Future<ReflectionSession> startReflection({
    required String userId,
    required String courseId,
    required String sessionId,
    required SessionType sessionType,
    required int questionsAnswered,
    required double accuracy,
    required int timeSpentMinutes,
  }) async {
    try {
      Logger.info('🤔 Starting metacognitive reflection...');

      final reflectionId = _firestore
          .collection('users')
          .doc(userId)
          .collection('reflections')
          .doc()
          .id;

      final session = ReflectionSession(
        id: reflectionId,
        userId: userId,
        courseId: courseId,
        studySessionId: sessionId,
        sessionType: sessionType,
        startedAt: DateTime.now(),
        questionsAnswered: questionsAnswered,
        accuracy: accuracy,
        timeSpentMinutes: timeSpentMinutes,
      );

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('reflections')
          .doc(reflectionId)
          .set(session.toJson());

      Logger.info('✅ Reflection session started: $reflectionId');

      return session;
    } catch (e, stackTrace) {
      Logger.error('Failed to start reflection: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Record difficulty reflection
  ///
  /// "What felt hardest?" - Identifies struggle points
  Future<void> recordDifficultyReflection({
    required String userId,
    required String reflectionId,
    required List<String> hardestTopics,
    required String hardestAspect,
    required int struggleLevel, // 1-5 scale
  }) async {
    try {
      Logger.info('📝 Recording difficulty reflection...');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('reflections')
          .doc(reflectionId)
          .update({
        'hardestTopics': hardestTopics,
        'hardestAspect': hardestAspect,
        'struggleLevel': struggleLevel,
        'difficultyRecordedAt': Timestamp.fromDate(DateTime.now()),
      });

      Logger.info('   Struggle level: $struggleLevel/5');
      Logger.info('   Hardest topics: ${hardestTopics.join(", ")}');
    } catch (e) {
      Logger.error('Failed to record difficulty: $e');
    }
  }

  /// Record insight reflection
  ///
  /// "What clicked?" - Tracks breakthrough moments
  Future<void> recordInsightReflection({
    required String userId,
    required String reflectionId,
    required List<String> topicsThatClicked,
    required String insightDescription,
    required int clarityLevel, // 1-5 scale
  }) async {
    try {
      Logger.info('💡 Recording insight reflection...');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('reflections')
          .doc(reflectionId)
          .update({
        'topicsThatClicked': topicsThatClicked,
        'insightDescription': insightDescription,
        'clarityLevel': clarityLevel,
        'insightRecordedAt': Timestamp.fromDate(DateTime.now()),
      });

      Logger.info('   Clarity level: $clarityLevel/5');
      Logger.info('   Topics that clicked: ${topicsThatClicked.join(", ")}');
    } catch (e) {
      Logger.error('Failed to record insight: $e');
    }
  }

  /// Record strategy reflection
  ///
  /// "What would help?" - Identifies needed improvements
  Future<void> recordStrategyReflection({
    required String userId,
    required String reflectionId,
    required List<StrategyPreference> preferences,
    required String additionalNotes,
  }) async {
    try {
      Logger.info('🎯 Recording strategy reflection...');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('reflections')
          .doc(reflectionId)
          .update({
        'strategyPreferences':
            preferences.map((p) => p.toString().split('.').last).toList(),
        'additionalNotes': additionalNotes,
        'strategyRecordedAt': Timestamp.fromDate(DateTime.now()),
      });

      Logger.info(
          '   Preferences: ${preferences.map((p) => p.toString().split('.').last).join(", ")}');
    } catch (e) {
      Logger.error('Failed to record strategy: $e');
    }
  }

  /// Complete reflection and generate insights
  Future<ReflectionInsights> completeReflection({
    required String userId,
    required String reflectionId,
  }) async {
    try {
      Logger.info('🎓 Completing reflection and generating insights...');

      // Get reflection data
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('reflections')
          .doc(reflectionId)
          .get();

      if (!doc.exists) {
        throw Exception('Reflection not found');
      }

      final data = doc.data()!;

      // Analyze patterns
      final patterns = await _analyzePatterns(userId, data);

      // Generate recommendations
      final recommendations = _generateRecommendations(data, patterns);

      // Calculate awareness score
      final awarenessScore = _calculateAwarenessScore(data);

      // Update reflection
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('reflections')
          .doc(reflectionId)
          .update({
        'completedAt': Timestamp.fromDate(DateTime.now()),
        'awarenessScore': awarenessScore,
        'recommendations': recommendations,
      });

      final insights = ReflectionInsights(
        awarenessScore: awarenessScore,
        patterns: patterns,
        recommendations: recommendations,
      );

      Logger.info('✅ Reflection completed');
      Logger.info('   Awareness score: ${awarenessScore.toInt()}%');
      Logger.info('   Recommendations: ${recommendations.length}');

      return insights;
    } catch (e, stackTrace) {
      Logger.error('Failed to complete reflection: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get reflection history and trends
  Future<ReflectionTrends> getTrends({
    required String userId,
    required String courseId,
  }) async {
    try {
      Logger.info('📈 Calculating reflection trends...');

      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('reflections')
          .where('courseId', isEqualTo: courseId)
          .where('completedAt', isNotEqualTo: null)
          .orderBy('completedAt', descending: true)
          .limit(20)
          .get();

      if (snapshot.docs.isEmpty) {
        return ReflectionTrends(
          totalReflections: 0,
          avgAwarenessScore: 0.0,
          awarenessGrowth: 0.0,
          commonStruggles: [],
          commonInsights: [],
        );
      }

      // Calculate metrics
      var totalAwareness = 0.0;
      final awarenessOverTime = <DateTime, double>{};
      final struggles = <String, int>{};
      final insights = <String, int>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final awareness = (data['awarenessScore'] as num?)?.toDouble() ?? 50.0;
        final completedAt = (data['completedAt'] as Timestamp?)?.toDate();
        final hardestTopics = List<String>.from(data['hardestTopics'] ?? []);
        final clickedTopics =
            List<String>.from(data['topicsThatClicked'] ?? []);

        totalAwareness += awareness;
        if (completedAt != null) {
          awarenessOverTime[completedAt] = awareness;
        }

        for (final topic in hardestTopics) {
          struggles[topic] = (struggles[topic] ?? 0) + 1;
        }

        for (final topic in clickedTopics) {
          insights[topic] = (insights[topic] ?? 0) + 1;
        }
      }

      final avgAwareness = totalAwareness / snapshot.docs.length;
      final growth = _calculateGrowthRate(awarenessOverTime);

      // Get top 5 struggles and insights
      final topStruggles = struggles.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topInsights = insights.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      Logger.info('✅ Trends calculated');
      Logger.info('   Total reflections: ${snapshot.docs.length}');
      Logger.info('   Avg awareness: ${avgAwareness.toInt()}%');
      Logger.info(
          '   Growth rate: ${growth.toStringAsFixed(2)} pts/reflection');

      return ReflectionTrends(
        totalReflections: snapshot.docs.length,
        avgAwarenessScore: avgAwareness,
        awarenessGrowth: growth,
        commonStruggles: topStruggles.take(5).map((e) => e.key).toList(),
        commonInsights: topInsights.take(5).map((e) => e.key).toList(),
      );
    } catch (e, stackTrace) {
      Logger.error('Failed to calculate trends: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ==========================================================================
  // ANALYSIS METHODS
  // ==========================================================================

  /// Analyze learning patterns
  Future<List<LearningPattern>> _analyzePatterns(
    String userId,
    Map<String, dynamic> reflectionData,
  ) async {
    final patterns = <LearningPattern>[];

    // Pattern 1: Accuracy-confidence mismatch
    final accuracy = (reflectionData['accuracy'] as num?)?.toDouble() ?? 0.7;
    final struggleLevel = reflectionData['struggleLevel'] as int? ?? 3;

    if (accuracy > 0.8 && struggleLevel >= 4) {
      patterns.add(LearningPattern(
        type: PatternType.accuracyConfidenceMismatch,
        description: 'High accuracy but felt difficult - may be underconfident',
        severity: 'moderate',
      ));
    }

    if (accuracy < 0.6 && struggleLevel <= 2) {
      patterns.add(LearningPattern(
        type: PatternType.accuracyConfidenceMismatch,
        description: 'Low accuracy but felt easy - may be overconfident',
        severity: 'high',
      ));
    }

    // Pattern 2: Time pressure
    final timeSpent = reflectionData['timeSpentMinutes'] as int? ?? 30;
    final questions = reflectionData['questionsAnswered'] as int? ?? 10;
    final avgTimePerQuestion = questions > 0 ? timeSpent / questions : 3;

    if (avgTimePerQuestion < 1.5) {
      patterns.add(LearningPattern(
        type: PatternType.rushing,
        description: 'Very fast answers - may be rushing without thinking',
        severity: 'moderate',
      ));
    }

    if (avgTimePerQuestion > 5) {
      patterns.add(LearningPattern(
        type: PatternType.overthinking,
        description:
            'Very slow answers - may be overthinking or need more practice',
        severity: 'low',
      ));
    }

    // Pattern 3: Consistent struggles
    final hardestTopics =
        List<String>.from(reflectionData['hardestTopics'] ?? []);
    if (hardestTopics.length >= 3) {
      patterns.add(LearningPattern(
        type: PatternType.multipleStruggles,
        description:
            'Struggling with ${hardestTopics.length} topics - consider focusing on one at a time',
        severity: 'high',
      ));
    }

    return patterns;
  }

  /// Generate personalized recommendations
  List<String> _generateRecommendations(
    Map<String, dynamic> reflectionData,
    List<LearningPattern> patterns,
  ) {
    final recommendations = <String>[];

    // Based on patterns
    for (final pattern in patterns) {
      switch (pattern.type) {
        case PatternType.accuracyConfidenceMismatch:
          if (pattern.description.contains('overconfident')) {
            recommendations
                .add('✅ Practice active recall to test actual understanding');
            recommendations
                .add('📊 Use confidence ratings to improve self-assessment');
          } else {
            recommendations
                .add('💪 You know more than you think! Trust your preparation');
            recommendations
                .add('🎯 Review correct answers to build confidence');
          }
          break;

        case PatternType.rushing:
          recommendations.add('⏱️ Slow down and read questions carefully');
          recommendations.add('🤔 Take time to think before answering');
          break;

        case PatternType.overthinking:
          recommendations
              .add('⚡ Trust your instincts - first answer often correct');
          recommendations.add('📝 Practice more to build automaticity');
          break;

        case PatternType.multipleStruggles:
          recommendations
              .add('🎯 Focus on one topic at a time for deeper mastery');
          recommendations.add('📚 Review prerequisites before advanced topics');
          break;
      }
    }

    // Based on struggle level
    final struggleLevel = reflectionData['struggleLevel'] as int? ?? 3;
    if (struggleLevel >= 4) {
      recommendations.add('💡 Consider breaking study into shorter sessions');
      recommendations
          .add('🔄 Use interleaved practice to mix easier and harder topics');
    }

    // Based on clarity level
    final clarityLevel = reflectionData['clarityLevel'] as int? ?? 3;
    if (clarityLevel <= 2) {
      recommendations.add('📖 Review fundamentals before advancing');
      recommendations.add('👥 Consider study group or tutoring');
    }

    // Based on strategy preferences
    final prefs = List<String>.from(
        (reflectionData['strategyPreferences'] as List?)?.cast<String>() ?? []);

    if (prefs.contains('moreExamples')) {
      recommendations
          .add('📝 Review worked examples before attempting problems');
    }
    if (prefs.contains('moreVisuals')) {
      recommendations.add('🎨 Create diagrams or mind maps for complex topics');
    }
    if (prefs.contains('shorterSessions')) {
      recommendations
          .add('⏰ Use Pomodoro technique (25 min study, 5 min break)');
    }

    return recommendations;
  }

  /// Calculate metacognitive awareness score
  double _calculateAwarenessScore(Map<String, dynamic> data) {
    var score = 50.0; // Base score

    // Bonus for completing all reflection sections
    if (data.containsKey('hardestTopics')) score += 15;
    if (data.containsKey('topicsThatClicked')) score += 15;
    if (data.containsKey('strategyPreferences')) score += 10;

    // Bonus for detailed responses
    final hardestAspect = data['hardestAspect'] as String? ?? '';
    if (hardestAspect.length > 20) score += 5;

    final insightDesc = data['insightDescription'] as String? ?? '';
    if (insightDesc.length > 20) score += 5;

    final notes = data['additionalNotes'] as String? ?? '';
    if (notes.length > 20) score += 5;

    // Bonus for realistic self-assessment
    final accuracy = (data['accuracy'] as num?)?.toDouble() ?? 0.7;
    final struggleLevel = data['struggleLevel'] as int? ?? 3;

    if (accuracy < 0.6 && struggleLevel >= 3) {
      score += 10; // Realistic about difficulty
    }
    if (accuracy > 0.8 && struggleLevel <= 2) {
      score += 10; // Realistic about success
    }

    return score.clamp(0.0, 100.0);
  }

  /// Calculate growth rate
  double _calculateGrowthRate(Map<DateTime, double> scoresOverTime) {
    if (scoresOverTime.length < 2) return 0.0;

    final entries = scoresOverTime.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    // Linear regression
    final n = entries.length;
    var sumX = 0.0;
    var sumY = 0.0;
    var sumXY = 0.0;
    var sumX2 = 0.0;

    for (int i = 0; i < n; i++) {
      final x = i.toDouble();
      final y = entries[i].value;
      sumX += x;
      sumY += y;
      sumXY += x * y;
      sumX2 += x * x;
    }

    final slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);
    return slope;
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

class ReflectionSession {
  final String id;
  final String userId;
  final String courseId;
  final String studySessionId;
  final SessionType sessionType;
  final DateTime startedAt;
  final int questionsAnswered;
  final double accuracy;
  final int timeSpentMinutes;

  ReflectionSession({
    required this.id,
    required this.userId,
    required this.courseId,
    required this.studySessionId,
    required this.sessionType,
    required this.startedAt,
    required this.questionsAnswered,
    required this.accuracy,
    required this.timeSpentMinutes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'courseId': courseId,
        'studySessionId': studySessionId,
        'sessionType': sessionType.toString().split('.').last,
        'startedAt': Timestamp.fromDate(startedAt),
        'questionsAnswered': questionsAnswered,
        'accuracy': accuracy,
        'timeSpentMinutes': timeSpentMinutes,
      };
}

enum StrategyPreference {
  moreExamples,
  moreVisuals,
  moreExplanations,
  shorterSessions,
  longerSessions,
  moreHints,
  fewerHints,
  differentDifficulty,
  peerLearning,
}

class ReflectionInsights {
  final double awarenessScore;
  final List<LearningPattern> patterns;
  final List<String> recommendations;

  ReflectionInsights({
    required this.awarenessScore,
    required this.patterns,
    required this.recommendations,
  });
}

class LearningPattern {
  final PatternType type;
  final String description;
  final String severity; // 'low', 'moderate', 'high'

  LearningPattern({
    required this.type,
    required this.description,
    required this.severity,
  });
}

enum PatternType {
  accuracyConfidenceMismatch,
  rushing,
  overthinking,
  multipleStruggles,
}

class ReflectionTrends {
  final int totalReflections;
  final double avgAwarenessScore;
  final double awarenessGrowth;
  final List<String> commonStruggles;
  final List<String> commonInsights;

  ReflectionTrends({
    required this.totalReflections,
    required this.avgAwarenessScore,
    required this.awarenessGrowth,
    required this.commonStruggles,
    required this.commonInsights,
  });
}
