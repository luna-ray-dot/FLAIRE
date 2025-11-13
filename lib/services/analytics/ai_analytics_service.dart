import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/analytics/learning_analytics.dart';
import '../../models/analytics/weak_spot_analysis.dart';
import '../../models/analytics/study_pattern.dart';
import '../../models/analytics/prediction_model.dart';
import '../ai/claude_service.dart';
import '../../utils/logger.dart';

/// AI-powered analytics service
///
/// Provides comprehensive learning analytics powered by Claude AI:
/// - Performance analysis and trends
/// - Weak spot detection
/// - Study pattern recognition
/// - Future performance predictions
/// - Personalized recommendations
class AIAnalyticsService {
  final FirebaseFirestore _firestore;
  final ClaudeService _claudeService;

  AIAnalyticsService({
    FirebaseFirestore? firestore,
    required ClaudeService claudeService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _claudeService = claudeService;

  /// Generate comprehensive learning analytics for a user
  Future<LearningAnalytics> analyzeStudentPerformance(
    String userId, {
    DateTime? periodStart,
    DateTime? periodEnd,
  }) async {
    try {
      final end = periodEnd ?? DateTime.now();
      final start = periodStart ?? end.subtract(const Duration(days: 30));

      Logger.info('Analyzing performance for user: $userId');

      // Fetch exam scores
      final examScores = await _fetchExamScores(userId, start, end);

      // Fetch study sessions
      final studySessions = await _fetchStudySessions(userId, start, end);

      // Calculate metrics
      final averageScore = _calculateAverageScore(examScores);
      final studyHours = _calculateStudyHours(studySessions);
      final topicMastery = _calculateTopicMastery(examScores, studySessions);
      final weakSpots = _identifyWeakSpots(topicMastery);
      final strongTopics = _identifyStrongTopics(topicMastery);
      final performanceTrend = _analyzePerformanceTrend(examScores);
      final consistency = _calculateConsistency(studySessions);
      final engagementLevel = _calculateEngagementLevel(
        studyHours: studyHours,
        sessionCount: studySessions.length,
        consistency: consistency,
      );

      // Generate AI insights
      final aiInsights = await _generateAIInsights(
        averageScore: averageScore,
        weakSpots: weakSpots,
        studyHours: studyHours,
        examScores: examScores,
        performanceTrend: performanceTrend,
      );

      // Generate predictions
      final predictions = await _generatePredictions(
        userId: userId,
        averageScore: averageScore,
        performanceTrend: performanceTrend,
        studyHours: studyHours,
      );

      // Create analytics object
      final analytics = LearningAnalytics(
        id: 'analytics_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        periodStart: start,
        periodEnd: end,
        averageScore: averageScore,
        examScores: examScores,
        studyHours: studyHours,
        sessionCount: studySessions.length,
        topicMastery: topicMastery,
        weakSpots: weakSpots,
        strongTopics: strongTopics,
        performanceTrend: performanceTrend,
        consistency: consistency,
        engagementLevel: engagementLevel,
        lastUpdated: DateTime.now(),
        aiInsights: aiInsights,
        predictions: predictions,
      );

      // Save to Firestore
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('analytics')
          .doc(analytics.id)
          .set(analytics.toFirestore());

      Logger.info('Analytics generated successfully');
      return analytics;
    } catch (e, stackTrace) {
      Logger.error('Error analyzing student performance: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Detect weak spots in student's learning
  Future<List<WeakSpotAnalysis>> detectWeakSpots(String userId) async {
    try {
      Logger.info('Detecting weak spots for user: $userId');

      // Get recent analytics
      final analytics = await analyzeStudentPerformance(userId);

      final weakSpots = <WeakSpotAnalysis>[];

      // Analyze each weak topic
      for (final topic in analytics.weakSpots) {
        final mastery = analytics.topicMastery[topic] ?? 0;
        final subject = _extractSubject(topic);

        // Get last exam score for this topic
        final lastScore = _getLastTopicScore(analytics.examScores, topic);

        // Calculate severity
        final severity = _calculateSeverity(mastery, lastScore);

        // Generate recommendations using AI
        final recommendations = await _generateWeakSpotRecommendations(
          topic: topic,
          subject: subject,
          mastery: mastery,
          lastScore: lastScore,
        );

        // Generate AI analysis
        final aiAnalysis = await _generateWeakSpotAnalysis(
          topic: topic,
          mastery: mastery,
          recommendations: recommendations,
        );

        // Calculate study time
        final studyTime = _calculateTopicStudyTime(analytics, topic);

        final weakSpot = WeakSpotAnalysis(
          id: 'weak_${DateTime.now().millisecondsSinceEpoch}_${topic.hashCode}',
          userId: userId,
          topic: topic,
          subject: subject,
          severity: severity,
          confidence: _calculateConfidence(analytics.sessionCount, mastery),
          indicators: _generateIndicators(mastery, lastScore),
          recommendations: recommendations,
          lastExamScore: lastScore,
          studyTimeInvested: studyTime,
          masteryLevel: mastery,
          detectedAt: DateTime.now(),
          aiAnalysis: aiAnalysis,
        );

        weakSpots.add(weakSpot);

        // Save to Firestore
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('weak_spots')
            .doc(weakSpot.id)
            .set(weakSpot.toFirestore());
      }

      Logger.info('Detected ${weakSpots.length} weak spots');
      return weakSpots;
    } catch (e, stackTrace) {
      Logger.error('Error detecting weak spots: $e\n$stackTrace');
      return [];
    }
  }

  /// Recommend study topics based on AI analysis
  Future<List<String>> recommendStudyTopics(String userId) async {
    try {
      Logger.info('Generating study recommendations for user: $userId');

      // Get weak spots
      final weakSpots = await detectWeakSpots(userId);

      // Sort by priority
      weakSpots.sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

      // Get top 5 topics
      final recommendations = weakSpots.take(5).map((w) => w.topic).toList();

      Logger.info('Recommended ${recommendations.length} topics');
      return recommendations;
    } catch (e) {
      Logger.error('Error generating recommendations: $e');
      return [];
    }
  }

  /// Predict exam performance
  Future<PredictionModel> predictExamPerformance(String userId) async {
    try {
      Logger.info('Predicting exam performance for user: $userId');

      // Get recent analytics
      final analytics = await analyzeStudentPerformance(userId);

      // Calculate predicted score using trend analysis
      final predictedScore = _predictNextExamScore(
        analytics.examScores,
        analytics.performanceTrend,
      );

      // Calculate confidence based on data points
      final confidence = _calculatePredictionConfidence(
        analytics.examScores.length,
        analytics.consistency,
      );

      // Generate factors
      final factors = _generatePredictionFactors(analytics);

      // Generate recommendations
      final recommendations = await _generatePredictionRecommendations(
        currentScore: analytics.averageScore,
        predictedScore: predictedScore,
        trend: analytics.performanceTrend,
      );

      final prediction = PredictionModel(
        id: 'pred_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        predictionType: 'exam_score',
        targetMetric: 'Next Exam Score',
        predictedValue: predictedScore,
        confidence: confidence,
        timeframe: 'next_week',
        basedOnDataPoints: analytics.examScores.length,
        createdAt: DateTime.now(),
        currentValue: analytics.averageScore,
        factors: factors,
        recommendations: recommendations,
        achievementProbability: _calculateAchievementProbability(
          analytics.performanceTrend,
          analytics.consistency,
        ),
      );

      // Save to Firestore
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('predictions')
          .doc(prediction.id)
          .set(prediction.toFirestore());

      Logger.info('Prediction generated successfully');
      return prediction;
    } catch (e, stackTrace) {
      Logger.error('Error predicting exam performance: $e\n$stackTrace');
      rethrow;
    }
  }

  /// Detect study patterns
  Future<List<StudyPattern>> detectStudyPatterns(String userId) async {
    try {
      Logger.info('Detecting study patterns for user: $userId');

      // Fetch study sessions (last 60 days)
      final end = DateTime.now();
      final start = end.subtract(const Duration(days: 60));
      final sessions = await _fetchStudySessions(userId, start, end);

      if (sessions.length < 5) {
        Logger.warning('Not enough data to detect patterns');
        return [];
      }

      final patterns = <StudyPattern>[];

      // Detect time preference pattern
      final timePattern = _detectTimePreferencePattern(sessions);
      if (timePattern != null) patterns.add(timePattern);

      // Detect session length pattern
      final lengthPattern = _detectSessionLengthPattern(sessions);
      if (lengthPattern != null) patterns.add(lengthPattern);

      // Detect subject rotation pattern
      final rotationPattern = _detectSubjectRotationPattern(sessions);
      if (rotationPattern != null) patterns.add(rotationPattern);

      // Save patterns
      for (final pattern in patterns) {
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('study_patterns')
            .doc(pattern.id)
            .set(pattern.toFirestore());
      }

      Logger.info('Detected ${patterns.length} study patterns');
      return patterns;
    } catch (e, stackTrace) {
      Logger.error('Error detecting study patterns: $e\n$stackTrace');
      return [];
    }
  }

  // ============================================================================
  // PRIVATE HELPER METHODS
  // ============================================================================

  /// Fetch exam scores for period
  Future<List<ExamScore>> _fetchExamScores(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final snapshot = await _firestore
        .collection('exams')
        .where('userId', isEqualTo: userId)
        .where('type', isEqualTo: 'weekly_auto_generated')
        .where('status', isEqualTo: 'completed')
        .where('endTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('endTime', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      return ExamScore(
        examId: doc.id,
        examTitle: data['title'] ?? '',
        subject: data['subject'] ?? '',
        score: (data['score'] ?? 0).toDouble(),
        maxScore: (data['totalPoints'] ?? 100).toDouble(),
        date: (data['endTime'] as Timestamp).toDate(),
        duration: data['timeSpent'] ?? 0,
        topics:
            data['topics'] != null ? List<String>.from(data['topics']) : null,
      );
    }).toList();
  }

  /// Fetch study sessions for period
  Future<List<StudySessionSummary>> _fetchStudySessions(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('study_sessions')
        .where('status', isEqualTo: 'completed')
        .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    return snapshot.docs.map((doc) {
      return StudySessionSummary.fromMap(doc.data());
    }).toList();
  }

  /// Calculate average score
  double _calculateAverageScore(List<ExamScore> scores) {
    if (scores.isEmpty) return 0;
    final total = scores.fold<double>(0, (sum, s) => sum + s.percentage);
    return total / scores.length;
  }

  /// Calculate study hours
  double _calculateStudyHours(List<StudySessionSummary> sessions) {
    final totalMinutes = sessions.fold<double>(
      0,
      (sum, s) => sum + s.durationMinutes,
    );
    return totalMinutes / 60;
  }

  /// Calculate topic mastery
  Map<String, double> _calculateTopicMastery(
    List<ExamScore> examScores,
    List<StudySessionSummary> sessions,
  ) {
    final topicScores = <String, List<double>>{};

    // Aggregate scores by topic
    for (final exam in examScores) {
      if (exam.topics != null) {
        for (final topic in exam.topics!) {
          topicScores.putIfAbsent(topic, () => []);
          topicScores[topic]!.add(exam.percentage);
        }
      }
    }

    // Calculate average mastery per topic
    final mastery = <String, double>{};
    topicScores.forEach((topic, scores) {
      final avg = scores.fold<double>(0, (sum, s) => sum + s) / scores.length;
      mastery[topic] = avg;
    });

    return mastery;
  }

  /// Identify weak spots (mastery < 70%)
  List<String> _identifyWeakSpots(Map<String, double> topicMastery) {
    return topicMastery.entries
        .where((e) => e.value < 70)
        .map((e) => e.key)
        .toList();
  }

  /// Identify strong topics (mastery >= 85%)
  List<String> _identifyStrongTopics(Map<String, double> topicMastery) {
    return topicMastery.entries
        .where((e) => e.value >= 85)
        .map((e) => e.key)
        .toList();
  }

  /// Analyze performance trend
  String _analyzePerformanceTrend(List<ExamScore> scores) {
    if (scores.length < 2) return 'stable';

    // Sort by date
    scores.sort((a, b) => a.date.compareTo(b.date));

    // Compare recent half vs. earlier half
    final mid = scores.length ~/ 2;
    final earlierAvg =
        scores.sublist(0, mid).fold<double>(0, (sum, s) => sum + s.percentage) /
            mid;
    final recentAvg =
        scores.sublist(mid).fold<double>(0, (sum, s) => sum + s.percentage) /
            (scores.length - mid);

    final diff = recentAvg - earlierAvg;

    if (diff > 5) return 'improving';
    if (diff < -5) return 'declining';
    return 'stable';
  }

  /// Calculate study consistency (0-100)
  double _calculateConsistency(List<StudySessionSummary> sessions) {
    if (sessions.isEmpty) return 0;

    // Check how many days have sessions
    final dates = sessions
        .map((s) => s.startTime.toLocal().toString().substring(0, 10))
        .toSet();
    final daysCovered = dates.length;

    // Calculate consistency as percentage of days covered
    const expectedDays = 30; // Last 30 days
    return (daysCovered / expectedDays) * 100;
  }

  /// Calculate engagement level
  String _calculateEngagementLevel({
    required double studyHours,
    required int sessionCount,
    required double consistency,
  }) {
    // High: >15 hours/month, >10 sessions, >60% consistency
    if (studyHours > 15 && sessionCount > 10 && consistency > 60) {
      return 'high';
    }

    // Low: <5 hours/month, <5 sessions, <30% consistency
    if (studyHours < 5 || sessionCount < 5 || consistency < 30) {
      return 'low';
    }

    return 'medium';
  }

  /// Generate AI insights using Claude
  Future<String> _generateAIInsights({
    required double averageScore,
    required List<String> weakSpots,
    required double studyHours,
    required List<ExamScore> examScores,
    required String performanceTrend,
  }) async {
    try {
      final prompt = """
Analyze this student's learning data and provide concise insights:

Performance: ${averageScore.toStringAsFixed(1)}%
Trend: $performanceTrend
Study Hours (30 days): ${studyHours.toStringAsFixed(1)}
Total Exams: ${examScores.length}
Weak Spots: ${weakSpots.join(', ')}

Provide (in 3-4 sentences):
1. Overall performance assessment
2. Main strength
3. Key improvement area
4. One actionable recommendation

Keep it encouraging and specific.
""";

      return await _claudeService.chat(prompt,
          temperature: 0.7, maxTokens: 200);
    } catch (e) {
      Logger.error('Error generating AI insights: $e');
      return 'Continue your great progress! Focus on consistent study habits.';
    }
  }

  /// Generate predictions map
  Future<Map<String, dynamic>> _generatePredictions({
    required String userId,
    required double averageScore,
    required String performanceTrend,
    required double studyHours,
  }) async {
    final nextExamScore = _predictNextExamScore([], performanceTrend);

    return {
      'nextExamScore': nextExamScore,
      'trend': performanceTrend,
      'confidence': 75.0,
      'generatedAt': Timestamp.fromDate(DateTime.now()),
    };
  }

  /// Calculate severity of weak spot
  String _calculateSeverity(double mastery, double? lastScore) {
    if (mastery < 40 || (lastScore != null && lastScore < 50))
      return 'critical';
    if (mastery < 55 || (lastScore != null && lastScore < 65)) return 'high';
    if (mastery < 70) return 'medium';
    return 'low';
  }

  /// Calculate confidence in detection
  double _calculateConfidence(int sessionCount, double mastery) {
    if (sessionCount < 3) return 40.0;
    if (sessionCount < 5) return 60.0;
    if (sessionCount < 10) return 75.0;
    return 90.0;
  }

  /// Generate indicators for weak spot
  List<String> _generateIndicators(double mastery, double? lastScore) {
    final indicators = <String>[];
    if (mastery < 60)
      indicators.add('Low mastery level (${mastery.toStringAsFixed(0)}%)');
    if (lastScore != null && lastScore < 70) {
      indicators.add('Recent exam score: ${lastScore.toStringAsFixed(0)}%');
    }
    if (indicators.isEmpty) indicators.add('Needs attention');
    return indicators;
  }

  /// Generate weak spot recommendations
  Future<List<String>> _generateWeakSpotRecommendations({
    required String topic,
    required String subject,
    required double mastery,
    double? lastScore,
  }) async {
    return [
      'Review $topic fundamentals',
      'Practice with focused flashcards',
      'Complete practice exam on this topic',
      'Spend ${((75 - mastery) / 10).ceil()} hours on $topic',
    ];
  }

  /// Generate weak spot AI analysis
  Future<String> _generateWeakSpotAnalysis({
    required String topic,
    required double mastery,
    required List<String> recommendations,
  }) async {
    try {
      final prompt = """
Analyze this learning weak spot:
Topic: $topic
Current Mastery: ${mastery.toStringAsFixed(1)}%

Provide a brief (2-3 sentences) analysis of why this is challenging and how to improve.
""";

      return await _claudeService.chat(prompt,
          temperature: 0.7, maxTokens: 150);
    } catch (e) {
      return 'Focus on building foundational understanding through regular practice.';
    }
  }

  /// Predict next exam score
  double _predictNextExamScore(List<ExamScore> scores, String trend) {
    if (scores.isEmpty) return 75.0;

    final avgScore =
        scores.fold<double>(0, (sum, s) => sum + s.percentage) / scores.length;

    switch (trend) {
      case 'improving':
        return (avgScore + 5).clamp(0, 100);
      case 'declining':
        return (avgScore - 5).clamp(0, 100);
      default:
        return avgScore;
    }
  }

  /// Calculate prediction confidence
  double _calculatePredictionConfidence(int dataPoints, double consistency) {
    if (dataPoints < 3) return 40.0;
    if (dataPoints < 5) return 60.0;
    return (70 + (consistency * 0.3)).clamp(0, 100);
  }

  /// Generate prediction factors
  List<String> _generatePredictionFactors(LearningAnalytics analytics) {
    return [
      'Performance trend: ${analytics.performanceTrend}',
      'Study consistency: ${analytics.consistency.toStringAsFixed(0)}%',
      'Engagement level: ${analytics.engagementLevel}',
    ];
  }

  /// Generate prediction recommendations
  Future<List<String>> _generatePredictionRecommendations({
    required double currentScore,
    required double predictedScore,
    required String trend,
  }) async {
    if (trend == 'declining') {
      return [
        'Increase study frequency',
        'Focus on weak spots',
        'Take practice exams',
      ];
    }
    return [
      'Maintain current study habits',
      'Continue focusing on weak areas',
    ];
  }

  /// Calculate achievement probability
  double _calculateAchievementProbability(String trend, double consistency) {
    double base = 70.0;
    if (trend == 'improving') base += 15;
    if (trend == 'declining') base -= 20;
    base += consistency * 0.2;
    return base.clamp(0, 100);
  }

  /// Detect time preference pattern
  StudyPattern? _detectTimePreferencePattern(
      List<StudySessionSummary> sessions) {
    final timePreferences = <String, int>{};
    for (final session in sessions) {
      final time = session.timeOfDay;
      timePreferences[time] = (timePreferences[time] ?? 0) + 1;
    }

    final mostCommon =
        timePreferences.entries.reduce((a, b) => a.value > b.value ? a : b);
    final strength = (mostCommon.value / sessions.length) * 100;

    if (strength < 40) return null; // Not a strong pattern

    return StudyPattern(
      id: 'pattern_time_${DateTime.now().millisecondsSinceEpoch}',
      userId: sessions.first.userId,
      patternType: 'time_preference',
      description: 'Prefers studying in the ${mostCommon.key}',
      frequency: strength > 70 ? 'daily' : 'weekly',
      strength: strength,
      detectedAt: DateTime.now(),
      sampleSize: sessions.length,
      impact: 'positive',
      recommendation:
          'Continue studying in the ${mostCommon.key} for optimal focus',
      timeOfDay: mostCommon.key,
    );
  }

  /// Detect session length pattern
  StudyPattern? _detectSessionLengthPattern(
      List<StudySessionSummary> sessions) {
    final avgDuration =
        sessions.fold<double>(0, (sum, s) => sum + s.durationMinutes) /
            sessions.length;

    String description;
    String? recommendation;
    String? impact;

    if (avgDuration < 20) {
      description =
          'Short study sessions (avg ${avgDuration.toStringAsFixed(0)} min)';
      recommendation =
          'Try extending sessions to 25-30 minutes for deeper focus';
      impact = 'negative';
    } else if (avgDuration > 90) {
      description =
          'Very long study sessions (avg ${avgDuration.toStringAsFixed(0)} min)';
      recommendation = 'Consider taking breaks every 45-60 minutes';
      impact = 'neutral';
    } else {
      description =
          'Optimal session length (avg ${avgDuration.toStringAsFixed(0)} min)';
      impact = 'positive';
    }

    return StudyPattern(
      id: 'pattern_length_${DateTime.now().millisecondsSinceEpoch}',
      userId: sessions.first.userId,
      patternType: 'session_length',
      description: description,
      frequency: 'daily',
      strength: 80.0,
      detectedAt: DateTime.now(),
      sampleSize: sessions.length,
      impact: impact,
      recommendation: recommendation,
      avgSessionDuration: avgDuration,
    );
  }

  /// Detect subject rotation pattern
  StudyPattern? _detectSubjectRotationPattern(
      List<StudySessionSummary> sessions) {
    if (sessions.length < 10) return null;

    // Check if subjects are rotated
    final subjects = sessions.map((s) => s.subject).toList();
    var rotations = 0;
    for (var i = 1; i < subjects.length; i++) {
      if (subjects[i] != subjects[i - 1]) rotations++;
    }

    final rotationRate = (rotations / subjects.length) * 100;

    if (rotationRate < 30) return null; // Not rotating much

    return StudyPattern(
      id: 'pattern_rotation_${DateTime.now().millisecondsSinceEpoch}',
      userId: sessions.first.userId,
      patternType: 'subject_rotation',
      description:
          'Rotates between subjects regularly (${rotationRate.toStringAsFixed(0)}% rotation)',
      frequency: 'weekly',
      strength: rotationRate,
      detectedAt: DateTime.now(),
      sampleSize: sessions.length,
      impact: 'positive',
      recommendation:
          'Good practice! Continue varying subjects to maintain engagement',
    );
  }

  // Helper methods
  String _extractSubject(String topic) {
    // Extract subject from topic string
    return topic.split(':').first;
  }

  double? _getLastTopicScore(List<ExamScore> scores, String topic) {
    for (final score in scores.reversed) {
      if (score.topics != null && score.topics!.contains(topic)) {
        return score.percentage;
      }
    }
    return null;
  }

  double _calculateTopicStudyTime(LearningAnalytics analytics, String topic) {
    // Estimate based on overall study time
    return analytics.studyHours / analytics.topicMastery.length.clamp(1, 100);
  }
}
