import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:firebase_auth/firebase_auth.dart';
import '../models/learning_analytics.dart';
import '../utils/logger.dart';

/// Advanced analytics service for learning insights, performance prediction, and efficiency metrics
class AdvancedAnalyticsService {
  factory AdvancedAnalyticsService() => _instance;
  AdvancedAnalyticsService._internal();
  static final AdvancedAnalyticsService _instance =
      AdvancedAnalyticsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Removed unused FirebaseAuth field

  /// Get comprehensive learning analytics
  Future<LearningAnalytics> getLearningAnalytics({
    required String userId,
    String? subject,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final now = DateTime.now();
      final start = startDate ?? now.subtract(const Duration(days: 30));
      final end = endDate ?? now;

      // Get study sessions
      final studySessions =
          await _getStudySessions(userId, subject, start, end);

      // Get flashcard reviews
      final flashcardReviews =
          await _getFlashcardReviews(userId, subject, start, end);

      // Get battle results
      final battleResults =
          await _getBattleResults(userId, subject, start, end);

      // Get exam results
      final examResults = await _getExamResults(userId, subject, start, end);

      // Calculate analytics
      final analytics = LearningAnalytics(
        userId: userId,
        subject: subject ?? 'all',
        period: AnalyticsPeriod(
          startDate: start,
          endDate: end,
          duration: end.difference(start).inDays,
        ),
        studyTime: _calculateTotalStudyTime(studySessions),
        totalSessions: studySessions.length,
        averageSessionDuration: _calculateAverageSessionDuration(studySessions),
        flashcardsReviewed: flashcardReviews.length,
        flashcardAccuracy: _calculateFlashcardAccuracy(flashcardReviews),
        battlesParticipated: battleResults.length,
        battleWinRate: _calculateBattleWinRate(battleResults),
        examsTaken: examResults.length,
        averageExamScore: _calculateAverageExamScore(examResults),
        learningStreak: await _calculateLearningStreak(userId),
        weakAreas: await _identifyWeakAreas(userId, subject),
        strongAreas: await _identifyStrongAreas(userId, subject),
        learningVelocity:
            _calculateLearningVelocity(studySessions, flashcardReviews),
        retentionRate: _calculateRetentionRate(flashcardReviews),
        efficiencyScore: _calculateEfficiencyScore(
            studySessions, flashcardReviews, battleResults),
        recommendations: await getPersonalizedStudyRecommendations(
            userId: userId, subject: subject),
        performancePrediction: await generatePerformancePrediction(
            userId: userId, subject: subject),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Save analytics
      await _saveAnalytics(analytics);

      return analytics;
    } catch (e) {
      Logger.error('Error getting learning analytics: $e');
      rethrow;
    }
  }

  /// Generate performance prediction
  Future<PerformancePrediction> generatePerformancePrediction({
    required String userId,
    String? subject,
  }) async {
    try {
      // Get historical data
      final historicalData =
          await _getHistoricalPerformanceData(userId, subject);

      // Get current progress
      final currentProgress = await _getCurrentProgress(userId, subject);

      // Get learning patterns
      final learningPatterns = await _analyzeLearningPatterns(userId, subject);

      // Calculate prediction metrics
      final prediction = PerformancePrediction(
        userId: userId,
        subject: subject ?? 'all',
        predictedScore: _predictFutureScore(historicalData, currentProgress),
        confidenceLevel: _calculateConfidenceLevel(historicalData),
        timeToTarget: _calculateTimeToTarget(currentProgress, learningPatterns),
        recommendedStudyTime:
            _calculateRecommendedStudyTime(currentProgress, learningPatterns),
        riskFactors: _identifyRiskFactors(historicalData, learningPatterns),
        improvementAreas:
            _identifyImprovementAreas(historicalData, currentProgress),
        successProbability:
            _calculateSuccessProbability(historicalData, currentProgress),
        generatedAt: DateTime.now(),
      );

      return prediction;
    } catch (e) {
      Logger.error('Error generating performance prediction: $e');
      rethrow;
    }
  }

  /// Get learning efficiency metrics
  Future<LearningEfficiencyMetrics> getLearningEfficiencyMetrics({
    required String userId,
    String? subject,
  }) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 30));

      // Get study data
      final studySessions =
          await _getStudySessions(userId, subject, start, now);
      final flashcardReviews =
          await _getFlashcardReviews(userId, subject, start, now);
      final battleResults =
          await _getBattleResults(userId, subject, start, now);

      // Calculate efficiency metrics
      final metrics = LearningEfficiencyMetrics(
        userId: userId,
        subject: subject ?? 'all',
        studyTimeEfficiency:
            _calculateStudyTimeEfficiency(studySessions, flashcardReviews),
        retentionEfficiency: _calculateRetentionEfficiency(flashcardReviews),
        battleEfficiency: _calculateBattleEfficiency(battleResults),
        overallEfficiency: _calculateOverallEfficiency(
            studySessions, flashcardReviews, battleResults),
        timeWasted: _calculateTimeWasted(studySessions),
        optimalStudyTime: _calculateOptimalStudyTime(studySessions),
        focusScore: _calculateFocusScore(studySessions),
        distractionFactors: _identifyDistractionFactors(studySessions),
        improvementSuggestions:
            _generateEfficiencyImprovements(studySessions, flashcardReviews),
        calculatedAt: DateTime.now(),
      );

      return metrics;
    } catch (e) {
      Logger.error('Error getting learning efficiency metrics: $e');
      rethrow;
    }
  }

  /// Identify learning weaknesses
  Future<List<LearningWeakness>> identifyLearningWeaknesses({
    required String userId,
    String? subject,
  }) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 60));

      // Get performance data
      final flashcardReviews =
          await _getFlashcardReviews(userId, subject, start, now);
      final battleResults =
          await _getBattleResults(userId, subject, start, now);
      final examResults = await _getExamResults(userId, subject, start, now);

      final weaknesses = <LearningWeakness>[];

      // Analyze flashcard performance
      final flashcardWeaknesses = _analyzeFlashcardWeaknesses(flashcardReviews);
      weaknesses.addAll(flashcardWeaknesses);

      // Analyze battle performance
      final battleWeaknesses = _analyzeBattleWeaknesses(battleResults);
      weaknesses.addAll(battleWeaknesses);

      // Analyze exam performance
      final examWeaknesses = _analyzeExamWeaknesses(examResults);
      weaknesses.addAll(examWeaknesses);

      // Sort by severity
      weaknesses.sort((a, b) => b.severity.compareTo(a.severity));

      return weaknesses;
    } catch (e) {
      Logger.error('Error identifying learning weaknesses: $e');
      return [];
    }
  }

  /// Get personalized study recommendations
  Future<List<StudyRecommendation>> getPersonalizedStudyRecommendations({
    required String userId,
    String? subject,
  }) async {
    try {
      final recommendations = <StudyRecommendation>[];

      // Get user's learning style
      final learningStyle = await _getUserLearningStyle(userId);

      // Get weak areas
      final weakAreas = await _identifyWeakAreas(userId, subject);

      // Get learning patterns
      final learningPatterns = await _analyzeLearningPatterns(userId, subject);

      // Get current goals
      final goals = await _getUserGoals(userId, subject);

      // Generate recommendations based on weak areas
      for (final area in weakAreas) {
        recommendations.add(StudyRecommendation(
          id: 'rec_${DateTime.now().millisecondsSinceEpoch}_$area',
          type: 'weak_area_focus',
          title: 'Focus on $area',
          description: 'Spend extra time studying $area concepts',
          priority: 'high',
          estimatedTime: 45,
          resources: await _getResourcesForArea(area),
          reasoning: 'This area shows consistently low performance',
          expectedImprovement: 0.15,
        ));
      }

      // Generate recommendations based on learning style
      final styleRecommendations =
          _generateStyleBasedRecommendations(learningStyle);
      recommendations.addAll(styleRecommendations);

      // Generate recommendations based on learning patterns
      final patternRecommendations =
          _generatePatternBasedRecommendations(learningPatterns);
      recommendations.addAll(patternRecommendations);

      // Generate recommendations based on goals
      final goalRecommendations = _generateGoalBasedRecommendations(goals);
      recommendations.addAll(goalRecommendations);

      // Sort by priority and expected improvement
      recommendations.sort((a, b) {
        final priorityOrder = {'high': 3, 'medium': 2, 'low': 1};
        final aPriority = priorityOrder[a.priority] ?? 0;
        final bPriority = priorityOrder[b.priority] ?? 0;

        if (aPriority != bPriority) {
          return bPriority.compareTo(aPriority);
        }

        return b.expectedImprovement.compareTo(a.expectedImprovement);
      });

      return recommendations.take(10).toList(); // Return top 10 recommendations
    } catch (e) {
      Logger.error('Error getting personalized study recommendations: $e');
      return [];
    }
  }

  /// Track learning progress
  Future<void> trackLearningProgress({
    required String userId,
    required String activityType,
    required String subject,
    required Map<String, dynamic> data,
  }) async {
    try {
      final progressEntry = LearningProgressEntry(
        id: 'progress_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        activityType: activityType,
        subject: subject,
        data: data,
        timestamp: DateTime.now(),
      );

      await _firestore
          .collection('learning_progress')
          .add(progressEntry.toMap());
    } catch (e) {
      Logger.error('Error tracking learning progress: $e');
    }
  }

  /// Get learning insights
  Future<LearningInsights> getLearningInsights({
    required String userId,
    String? subject,
  }) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 30));

      // Get various data points
      final studySessions =
          await _getStudySessions(userId, subject, start, now);
      final flashcardReviews =
          await _getFlashcardReviews(userId, subject, start, now);
      final battleResults =
          await _getBattleResults(userId, subject, start, now);
      await _getExamResults(userId, subject, start, now);

      // Generate insights
      final insights = LearningInsights(
        userId: userId,
        subject: subject ?? 'all',
        keyInsights: _generateKeyInsights(
            studySessions, flashcardReviews, battleResults),
        trends: _analyzeTrends(studySessions, flashcardReviews, battleResults),
        patterns:
            _identifyPatterns(studySessions, flashcardReviews, battleResults),
        achievements: _identifyAchievements(
            studySessions, flashcardReviews, battleResults),
        challenges:
            _identifyChallenges(studySessions, flashcardReviews, battleResults),
        opportunities: _identifyOpportunities(
            studySessions, flashcardReviews, battleResults),
        generatedAt: DateTime.now(),
      );

      return insights;
    } catch (e) {
      Logger.error('Error getting learning insights: $e');
      rethrow;
    }
  }

  // Private helper methods
  Future<List<Map<String, dynamic>>> _getStudySessions(
    String userId,
    String? subject,
    DateTime start,
    DateTime end,
  ) async {
    try {
      Query query = _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(end));

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      Logger.error('Error getting study sessions: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _getFlashcardReviews(
    String userId,
    String? subject,
    DateTime start,
    DateTime end,
  ) async {
    try {
      Query query = _firestore
          .collection('flashcard_reviews')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end));

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      Logger.error('Error getting flashcard reviews: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _getBattleResults(
    String userId,
    String? subject,
    DateTime start,
    DateTime end,
  ) async {
    try {
      Query query = _firestore
          .collection('battle_results')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end));

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      Logger.error('Error getting battle results: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> _getExamResults(
    String userId,
    String? subject,
    DateTime start,
    DateTime end,
  ) async {
    try {
      Query query = _firestore
          .collection('exam_results')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end));

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      Logger.error('Error getting exam results: $e');
      return [];
    }
  }

  int _calculateTotalStudyTime(List<Map<String, dynamic>> sessions) {
    return sessions.fold<int>(
        0, (total, session) => total + ((session['duration'] ?? 0) as int));
  }

  double _calculateAverageSessionDuration(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) return 0.0;
    return _calculateTotalStudyTime(sessions) / sessions.length;
  }

  double _calculateFlashcardAccuracy(List<Map<String, dynamic>> reviews) {
    if (reviews.isEmpty) return 0.0;
    final correct =
        reviews.where((review) => review['isCorrect'] == true).length;
    return correct / reviews.length;
  }

  double _calculateBattleWinRate(List<Map<String, dynamic>> battles) {
    if (battles.isEmpty) return 0.0;
    final wins = battles.where((battle) => battle['result'] == 'win').length;
    return wins / battles.length;
  }

  double _calculateAverageExamScore(List<Map<String, dynamic>> exams) {
    if (exams.isEmpty) return 0.0;
    final totalScore =
        exams.fold(0.0, (total, exam) => total + (exam['score'] ?? 0.0));
    return totalScore / exams.length;
  }

  Future<int> _calculateLearningStreak(String userId) async {
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('startTime', descending: true)
          .get();

      int streak = 0;
      DateTime currentDate = now;

      for (final doc in snapshot.docs) {
        final session = doc.data();
        final sessionDate = (session['startTime'] as Timestamp).toDate();

        if (sessionDate.day == currentDate.day &&
            sessionDate.month == currentDate.month &&
            sessionDate.year == currentDate.year) {
          streak++;
          currentDate = currentDate.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }

      return streak;
    } catch (e) {
      Logger.error('Error calculating learning streak: $e');
      return 0;
    }
  }

  Future<List<String>> _identifyWeakAreas(
      String userId, String? subject) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 30));

      final flashcardReviews =
          await _getFlashcardReviews(userId, subject, start, now);

      final weakAreas = <String, double>{};

      // Analyze flashcard performance by topic
      for (final review in flashcardReviews) {
        final topic = review['topic'] ?? 'General';
        final isCorrect = review['isCorrect'] ?? false;

        if (!weakAreas.containsKey(topic)) {
          weakAreas[topic] = 0.0;
        }

        weakAreas[topic] = weakAreas[topic]! + (isCorrect ? 1.0 : 0.0);
      }

      // Calculate accuracy for each topic
      final topicAccuracy = <String, double>{};
      for (final entry in weakAreas.entries) {
        final topic = entry.key;
        final correctCount = entry.value;
        final totalCount =
            flashcardReviews.where((r) => r['topic'] == topic).length;
        topicAccuracy[topic] = totalCount > 0 ? correctCount / totalCount : 0.0;
      }

      // Return topics with accuracy below 60%
      return topicAccuracy.entries
          .where((entry) => entry.value < 0.6)
          .map((entry) => entry.key)
          .toList();
    } catch (e) {
      Logger.error('Error identifying weak areas: $e');
      return [];
    }
  }

  Future<List<String>> _identifyStrongAreas(
      String userId, String? subject) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 30));

      final flashcardReviews =
          await _getFlashcardReviews(userId, subject, start, now);
      await _getBattleResults(userId, subject, start, now);

      final strongAreas = <String, double>{};

      // Analyze flashcard performance by topic
      for (final review in flashcardReviews) {
        final topic = review['topic'] ?? 'General';
        final isCorrect = review['isCorrect'] ?? false;

        if (!strongAreas.containsKey(topic)) {
          strongAreas[topic] = 0.0;
        }

        strongAreas[topic] = strongAreas[topic]! + (isCorrect ? 1.0 : 0.0);
      }

      // Calculate accuracy for each topic
      final topicAccuracy = <String, double>{};
      for (final entry in strongAreas.entries) {
        final topic = entry.key;
        final correctCount = entry.value;
        final totalCount =
            flashcardReviews.where((r) => r['topic'] == topic).length;
        topicAccuracy[topic] = totalCount > 0 ? correctCount / totalCount : 0.0;
      }

      // Return topics with accuracy above 80%
      return topicAccuracy.entries
          .where((entry) => entry.value > 0.8)
          .map((entry) => entry.key)
          .toList();
    } catch (e) {
      Logger.error('Error identifying strong areas: $e');
      return [];
    }
  }

  double _calculateLearningVelocity(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
  ) {
    if (sessions.isEmpty) return 0.0;

    final totalStudyTime = _calculateTotalStudyTime(sessions);
    final totalReviews = reviews.length;

    return totalStudyTime > 0
        ? totalReviews / (totalStudyTime / 60)
        : 0.0; // Reviews per hour
  }

  /// Get detailed performance metrics by topic and difficulty for adaptive learning
  /// Returns comprehensive breakdown including accuracy, attempt counts, and time spent
  Future<Map<String, dynamic>> getDetailedPerformanceMetrics({
    required String userId,
    String? subject,
  }) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 30));

      final flashcardReviews =
          await _getFlashcardReviews(userId, subject, start, now);
      final battleResults =
          await _getBattleResults(userId, subject, start, now);
      final studySessions =
          await _getStudySessions(userId, subject, start, now);

      // Analyze by topic
      final topicMetrics = <String, Map<String, dynamic>>{};

      // Process flashcard reviews
      for (final review in flashcardReviews) {
        final topic = review['topic'] ?? 'General';
        if (!topicMetrics.containsKey(topic)) {
          topicMetrics[topic] = {
            'attempts': 0,
            'correct': 0,
            'totalTime': 0,
            'difficulties': <String, int>{},
          };
        }

        topicMetrics[topic]!['attempts'] =
            (topicMetrics[topic]!['attempts'] as int) + 1;

        if (review['isCorrect'] == true) {
          topicMetrics[topic]!['correct'] =
              (topicMetrics[topic]!['correct'] as int) + 1;
        }

        final difficulty = review['difficulty'] ?? 'medium';
        final diffMap =
            topicMetrics[topic]!['difficulties'] as Map<String, int>;
        diffMap[difficulty] = (diffMap[difficulty] ?? 0) + 1;
      }

      // Process battle results
      for (final battle in battleResults) {
        final topic = battle['subject'] ?? 'General';
        if (!topicMetrics.containsKey(topic)) {
          topicMetrics[topic] = {
            'attempts': 0,
            'correct': 0,
            'totalTime': 0,
            'difficulties': <String, int>{},
          };
        }

        final score = battle['score'] ?? 0;
        final totalQuestions = battle['totalQuestions'] ?? 1;

        topicMetrics[topic]!['attempts'] =
            (topicMetrics[topic]!['attempts'] as int) + totalQuestions;
        topicMetrics[topic]!['correct'] =
            (topicMetrics[topic]!['correct'] as int) + score;
      }

      // Calculate metrics for each topic
      final processedMetrics = <String, dynamic>{};
      for (final entry in topicMetrics.entries) {
        final topic = entry.key;
        final data = entry.value;
        final attempts = data['attempts'] as int;
        final correct = data['correct'] as int;

        processedMetrics[topic] = {
          'accuracy': attempts > 0 ? correct / attempts : 0.0,
          'attempts': attempts,
          'totalTime': data['totalTime'] ?? 0,
          'averageTimePerQuestion':
              attempts > 0 ? (data['totalTime'] ?? 0) / attempts : 0.0,
          'difficultiesAttempted': data['difficulties'],
          'isWeakArea': attempts > 5 && (correct / attempts) < 0.7,
          'needsReview': attempts > 5 && (correct / attempts) < 0.6,
        };
      }

      // Calculate overall metrics
      final learningVelocity =
          _calculateLearningVelocity(studySessions, flashcardReviews);
      final weakAreas = processedMetrics.entries
          .where((e) => e.value['isWeakArea'] == true)
          .map((e) => e.key)
          .toList();

      return {
        'topicMetrics': processedMetrics,
        'learningVelocity': learningVelocity,
        'weakAreas': weakAreas,
        'totalTopics': processedMetrics.length,
        'lastUpdated': now.toIso8601String(),
      };
    } catch (e) {
      Logger.error('Error getting detailed performance metrics: $e');
      rethrow;
    }
  }

  double _calculateRetentionRate(List<Map<String, dynamic>> reviews) {
    if (reviews.isEmpty) return 0.0;

    // Group reviews by flashcard ID
    final flashcardGroups = <String, List<Map<String, dynamic>>>{};
    for (final review in reviews) {
      final flashcardId = review['flashcardId'] ?? '';
      if (!flashcardGroups.containsKey(flashcardId)) {
        flashcardGroups[flashcardId] = [];
      }
      flashcardGroups[flashcardId]!.add(review);
    }

    // Calculate retention for each flashcard
    double totalRetention = 0.0;
    for (final group in flashcardGroups.values) {
      if (group.length > 1) {
        // Sort by timestamp
        group.sort((a, b) => (a['timestamp'] as Timestamp)
            .compareTo(b['timestamp'] as Timestamp));

        // Check if accuracy improved over time
        final firstAccuracy = group.first['isCorrect'] == true ? 1.0 : 0.0;
        final lastAccuracy = group.last['isCorrect'] == true ? 1.0 : 0.0;

        totalRetention += lastAccuracy - firstAccuracy;
      }
    }

    return flashcardGroups.isNotEmpty
        ? totalRetention / flashcardGroups.length
        : 0.0;
  }

  double _calculateEfficiencyScore(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final studyTimeEfficiency =
        _calculateStudyTimeEfficiency(sessions, reviews);
    final retentionEfficiency = _calculateRetentionEfficiency(reviews);
    final battleEfficiency = _calculateBattleEfficiency(battles);

    return (studyTimeEfficiency + retentionEfficiency + battleEfficiency) / 3.0;
  }

  double _calculateStudyTimeEfficiency(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
  ) {
    if (sessions.isEmpty) return 0.0;

    final totalStudyTime = _calculateTotalStudyTime(sessions);
    final totalReviews = reviews.length;
    final correctReviews = reviews.where((r) => r['isCorrect'] == true).length;

    if (totalStudyTime == 0) return 0.0;

    final reviewsPerHour = totalReviews / (totalStudyTime / 60);
    final accuracy = totalReviews > 0 ? correctReviews / totalReviews : 0.0;

    return reviewsPerHour * accuracy;
  }

  double _calculateRetentionEfficiency(List<Map<String, dynamic>> reviews) {
    return _calculateRetentionRate(reviews);
  }

  double _calculateBattleEfficiency(List<Map<String, dynamic>> battles) {
    if (battles.isEmpty) return 0.0;

    final wins = battles.where((b) => b['result'] == 'win').length;
    final totalBattles = battles.length;

    return totalBattles > 0 ? wins / totalBattles : 0.0;
  }

  double _calculateOverallEfficiency(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    return _calculateEfficiencyScore(sessions, reviews, battles);
  }

  int _calculateTimeWasted(List<Map<String, dynamic>> sessions) {
    // Calculate time spent in sessions with low productivity
    int wastedTime = 0;

    for (final session in sessions) {
      final int duration = (session['duration'] ?? 0) is int
          ? session['duration'] as int
          : ((session['duration'] ?? 0) as num).round();
      final double productivity = (session['productivity'] ?? 1.0).toDouble();

      if (productivity < 0.5) {
        wastedTime += (duration * (1.0 - productivity)).round();
      }
    }

    return wastedTime;
  }

  int _calculateOptimalStudyTime(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) return 45; // Default 45 minutes

    // Find sessions with highest productivity
    final productiveSessions =
        sessions.where((s) => (s['productivity'] ?? 1.0) > 0.8).toList();

    if (productiveSessions.isEmpty) return 45;

    final int totalDuration = productiveSessions.fold<int>(
        0, (total, s) => total + ((s['duration'] ?? 0) as int));
    return (totalDuration / productiveSessions.length).round();
  }

  double _calculateFocusScore(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) return 0.0;

    final totalFocus =
        sessions.fold(0.0, (total, s) => total + (s['focusScore'] ?? 0.0));
    return totalFocus / sessions.length;
  }

  List<String> _identifyDistractionFactors(
      List<Map<String, dynamic>> sessions) {
    final distractions = <String>[];

    for (final session in sessions) {
      final distractionFactors =
          session['distractionFactors'] as List<dynamic>? ?? [];
      distractions.addAll(distractionFactors.cast<String>());
    }

    // Count frequency of each distraction
    final distractionCounts = <String, int>{};
    for (final distraction in distractions) {
      distractionCounts[distraction] =
          (distractionCounts[distraction] ?? 0) + 1;
    }

    // Return top 5 distractions
    final sortedDistractions = distractionCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedDistractions.take(5).map((e) => e.key).toList();
  }

  List<String> _generateEfficiencyImprovements(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
  ) {
    final improvements = <String>[];

    // Analyze session patterns
    final shortSessions =
        sessions.where((s) => (s['duration'] ?? 0) < 20).length;
    final longSessions =
        sessions.where((s) => (s['duration'] ?? 0) > 120).length;

    if (shortSessions > sessions.length * 0.3) {
      improvements.add('Try longer study sessions for better focus');
    }

    if (longSessions > sessions.length * 0.2) {
      improvements.add('Consider shorter, more frequent study sessions');
    }

    // Analyze review patterns
    final lowAccuracyReviews =
        reviews.where((r) => r['isCorrect'] == false).length;
    if (lowAccuracyReviews > reviews.length * 0.4) {
      improvements.add('Review difficult concepts more thoroughly');
    }

    return improvements;
  }

  Future<void> _saveAnalytics(LearningAnalytics analytics) async {
    try {
      await _firestore.collection('learning_analytics').add(analytics.toMap());
    } catch (e) {
      Logger.error('Error saving analytics: $e');
    }
  }

  // Additional helper methods for predictions and recommendations
  Future<List<Map<String, dynamic>>> _getHistoricalPerformanceData(
    String userId,
    String? subject,
  ) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 90));

      final sessions = await _getStudySessions(userId, subject, start, now);
      final reviews = await _getFlashcardReviews(userId, subject, start, now);
      final battles = await _getBattleResults(userId, subject, start, now);
      final exams = await _getExamResults(userId, subject, start, now);

      return [
        {'type': 'sessions', 'data': sessions},
        {'type': 'reviews', 'data': reviews},
        {'type': 'battles', 'data': battles},
        {'type': 'exams', 'data': exams},
      ];
    } catch (e) {
      Logger.error('Error getting historical performance data: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> _getCurrentProgress(
      String userId, String? subject) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 7));

      final sessions = await _getStudySessions(userId, subject, start, now);
      final reviews = await _getFlashcardReviews(userId, subject, start, now);
      final battles = await _getBattleResults(userId, subject, start, now);

      return {
        'recentSessions': sessions.length,
        'recentReviews': reviews.length,
        'recentBattles': battles.length,
        'recentAccuracy': _calculateFlashcardAccuracy(reviews),
        'recentWinRate': _calculateBattleWinRate(battles),
      };
    } catch (e) {
      Logger.error('Error getting current progress: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>> _analyzeLearningPatterns(
      String userId, String? subject) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 30));

      final sessions = await _getStudySessions(userId, subject, start, now);
      final reviews = await _getFlashcardReviews(userId, subject, start, now);

      return {
        'averageSessionLength': _calculateAverageSessionDuration(sessions),
        'studyFrequency': sessions.length / 30, // Sessions per day
        'reviewFrequency': reviews.length / 30, // Reviews per day
        'learningVelocity': _calculateLearningVelocity(sessions, reviews),
        'retentionRate': _calculateRetentionRate(reviews),
      };
    } catch (e) {
      Logger.error('Error analyzing learning patterns: $e');
      return {};
    }
  }

  double _predictFutureScore(
    List<Map<String, dynamic>> historicalData,
    Map<String, dynamic> currentProgress,
  ) {
    // Simple prediction based on recent performance trends
    final recentAccuracy = currentProgress['recentAccuracy'] ?? 0.0;
    final recentWinRate = currentProgress['recentWinRate'] ?? 0.0;

    // Weighted average with slight improvement assumption
    return (recentAccuracy * 0.6 + recentWinRate * 0.4) * 1.05;
  }

  double _calculateConfidenceLevel(List<Map<String, dynamic>> historicalData) {
    // Confidence based on amount of data available
    final totalDataPoints = historicalData.fold(
        0, (total, data) => total + (data['data'] as List).length);

    if (totalDataPoints < 10) return 0.3;
    if (totalDataPoints < 50) return 0.6;
    if (totalDataPoints < 100) return 0.8;
    return 0.9;
  }

  int _calculateTimeToTarget(
    Map<String, dynamic> currentProgress,
    Map<String, dynamic> learningPatterns,
  ) {
    // Estimate time needed to reach target based on current progress
    final currentAccuracy = currentProgress['recentAccuracy'] ?? 0.0;
    const targetAccuracy = 0.85;

    if (currentAccuracy >= targetAccuracy) return 0;

    final improvementNeeded = targetAccuracy - currentAccuracy;
    final dailyImprovement = learningPatterns['learningVelocity'] ?? 0.01;

    return (improvementNeeded / dailyImprovement).ceil();
  }

  int _calculateRecommendedStudyTime(
    Map<String, dynamic> currentProgress,
    Map<String, dynamic> learningPatterns,
  ) {
    final currentStudyTime = learningPatterns['averageSessionLength'] ?? 45;
    final currentAccuracy = currentProgress['recentAccuracy'] ?? 0.0;

    if (currentAccuracy < 0.6) {
      return (currentStudyTime * 1.5).round(); // Increase study time
    } else if (currentAccuracy > 0.9) {
      return (currentStudyTime * 0.8).round(); // Decrease study time
    }

    return currentStudyTime;
  }

  List<String> _identifyRiskFactors(
    List<Map<String, dynamic>> historicalData,
    Map<String, dynamic> learningPatterns,
  ) {
    final riskFactors = <String>[];

    final studyFrequency = learningPatterns['studyFrequency'] ?? 0.0;
    if (studyFrequency < 0.5) {
      riskFactors.add('Low study frequency');
    }

    final retentionRate = learningPatterns['retentionRate'] ?? 0.0;
    if (retentionRate < 0.3) {
      riskFactors.add('Low retention rate');
    }

    final learningVelocity = learningPatterns['learningVelocity'] ?? 0.0;
    if (learningVelocity < 0.1) {
      riskFactors.add('Slow learning velocity');
    }

    return riskFactors;
  }

  List<String> _identifyImprovementAreas(
    List<Map<String, dynamic>> historicalData,
    Map<String, dynamic> currentProgress,
  ) {
    final improvements = <String>[];

    final recentAccuracy = currentProgress['recentAccuracy'] ?? 0.0;
    if (recentAccuracy < 0.7) {
      improvements.add('Focus on accuracy over speed');
    }

    final recentWinRate = currentProgress['recentWinRate'] ?? 0.0;
    if (recentWinRate < 0.5) {
      improvements.add('Practice more battle scenarios');
    }

    return improvements;
  }

  double _calculateSuccessProbability(
    List<Map<String, dynamic>> historicalData,
    Map<String, dynamic> currentProgress,
  ) {
    final recentAccuracy = currentProgress['recentAccuracy'] ?? 0.0;
    final recentWinRate = currentProgress['recentWinRate'] ?? 0.0;
    final recentSessions = currentProgress['recentSessions'] ?? 0;

    // Calculate success probability based on recent performance
    double probability = (recentAccuracy + recentWinRate) / 2.0;

    // Adjust based on study frequency
    if (recentSessions >= 5) {
      probability *= 1.1; // Bonus for consistent study
    } else if (recentSessions < 2) {
      probability *= 0.8; // Penalty for low study frequency
    }

    return probability.clamp(0.0, 1.0);
  }

  // Additional helper methods for recommendations and insights
  Future<Map<String, dynamic>> _getUserLearningStyle(String userId) async {
    try {
      final doc =
          await _firestore.collection('user_learning_styles').doc(userId).get();
      return doc.data() ?? {'style': 'mixed', 'confidence': 0.5};
    } catch (e) {
      Logger.error('Error getting user learning style: $e');
      return {'style': 'mixed', 'confidence': 0.5};
    }
  }

  Future<List<String>> _getUserGoals(String userId, String? subject) async {
    try {
      Query query = _firestore
          .collection('user_goals')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active');

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) =>
              (doc.data() as Map<String, dynamic>?)?['title'] as String?)
          .whereType<String>()
          .toList();
    } catch (e) {
      Logger.error('Error getting user goals: $e');
      return [];
    }
  }

  Future<List<String>> _getResourcesForArea(String area) async {
    // Return relevant resources for a specific area
    return [
      '${area}_practice_materials',
      '${area}_theory_guide',
      '${area}_video_tutorials',
      '${area}_practice_questions',
    ];
  }

  List<StudyRecommendation> _generateStyleBasedRecommendations(
      Map<String, dynamic> learningStyle) {
    final style = learningStyle['style'] ?? 'mixed';
    final recommendations = <StudyRecommendation>[];

    switch (style) {
      case 'visual':
        recommendations.add(StudyRecommendation(
          id: 'style_visual_1',
          type: 'learning_style',
          title: 'Use Visual Learning Tools',
          description: 'Create mind maps and diagrams for better understanding',
          priority: 'medium',
          estimatedTime: 30,
          resources: ['mind_mapping_tool', 'diagram_creator'],
          reasoning: 'Your learning style is visual',
          expectedImprovement: 0.1,
        ));
        break;
      case 'auditory':
        recommendations.add(StudyRecommendation(
          id: 'style_auditory_1',
          type: 'learning_style',
          title: 'Listen to Audio Content',
          description: 'Use text-to-speech and audio materials',
          priority: 'medium',
          estimatedTime: 25,
          resources: ['text_to_speech', 'audio_materials'],
          reasoning: 'Your learning style is auditory',
          expectedImprovement: 0.1,
        ));
        break;
      case 'kinesthetic':
        recommendations.add(StudyRecommendation(
          id: 'style_kinesthetic_1',
          type: 'learning_style',
          title: 'Hands-On Practice',
          description: 'Engage in practical exercises and simulations',
          priority: 'medium',
          estimatedTime: 40,
          resources: ['practice_exercises', 'simulations'],
          reasoning: 'Your learning style is kinesthetic',
          expectedImprovement: 0.1,
        ));
        break;
    }

    return recommendations;
  }

  List<StudyRecommendation> _generatePatternBasedRecommendations(
      Map<String, dynamic> patterns) {
    final recommendations = <StudyRecommendation>[];

    final studyFrequency = patterns['studyFrequency'] ?? 0.0;
    if (studyFrequency < 0.5) {
      recommendations.add(StudyRecommendation(
        id: 'pattern_frequency_1',
        type: 'study_pattern',
        title: 'Increase Study Frequency',
        description: 'Study more frequently for better retention',
        priority: 'high',
        estimatedTime: 20,
        resources: ['study_schedule', 'reminder_system'],
        reasoning: 'Low study frequency detected',
        expectedImprovement: 0.2,
      ));
    }

    final retentionRate = patterns['retentionRate'] ?? 0.0;
    if (retentionRate < 0.5) {
      recommendations.add(StudyRecommendation(
        id: 'pattern_retention_1',
        type: 'study_pattern',
        title: 'Improve Retention',
        description: 'Use spaced repetition techniques',
        priority: 'high',
        estimatedTime: 35,
        resources: ['spaced_repetition', 'review_schedule'],
        reasoning: 'Low retention rate detected',
        expectedImprovement: 0.25,
      ));
    }

    return recommendations;
  }

  List<StudyRecommendation> _generateGoalBasedRecommendations(
      List<String> goals) {
    final recommendations = <StudyRecommendation>[];

    for (final goal in goals) {
      recommendations.add(StudyRecommendation(
        id: 'goal_${goal.hashCode}',
        type: 'goal_focused',
        title: 'Work on $goal',
        description: 'Focus on achieving your goal: $goal',
        priority: 'medium',
        estimatedTime: 45,
        resources: ['goal_tracking', 'progress_monitoring'],
        reasoning: 'Based on your active goal',
        expectedImprovement: 0.15,
      ));
    }

    return recommendations;
  }

  List<String> _generateKeyInsights(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final insights = <String>[];

    if (sessions.isNotEmpty) {
      final totalStudyTime = _calculateTotalStudyTime(sessions);
      insights.add('You studied for $totalStudyTime minutes this period');
    }

    if (reviews.isNotEmpty) {
      final accuracy = _calculateFlashcardAccuracy(reviews);
      insights.add(
          'Your flashcard accuracy is ${(accuracy * 100).toStringAsFixed(1)}%');
    }

    if (battles.isNotEmpty) {
      final winRate = _calculateBattleWinRate(battles);
      insights.add(
          'Your battle win rate is ${(winRate * 100).toStringAsFixed(1)}%');
    }

    return insights;
  }

  List<String> _analyzeTrends(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final trends = <String>[];

    // Analyze study time trend
    if (sessions.length > 1) {
      final recentSessions = sessions.take(5).toList();
      final olderSessions = sessions.skip(5).take(5).toList();

      if (recentSessions.isNotEmpty && olderSessions.isNotEmpty) {
        final recentAvg = _calculateAverageSessionDuration(recentSessions);
        final olderAvg = _calculateAverageSessionDuration(olderSessions);

        if (recentAvg > olderAvg * 1.1) {
          trends.add('Study time is increasing');
        } else if (recentAvg < olderAvg * 0.9) {
          trends.add('Study time is decreasing');
        }
      }
    }

    return trends;
  }

  List<String> _identifyPatterns(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final patterns = <String>[];

    // Identify study time patterns
    final sessionTimes = sessions
        .map((s) => (s['startTime'] as Timestamp).toDate().hour)
        .toList();
    final mostCommonHour = _findMostCommon(sessionTimes);
    if (mostCommonHour != null) {
      patterns.add('You study most often at $mostCommonHour:00');
    }

    return patterns;
  }

  List<String> _identifyAchievements(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final achievements = <String>[];

    if (sessions.length >= 10) {
      achievements.add('Completed 10+ study sessions');
    }

    if (reviews.length >= 100) {
      achievements.add('Reviewed 100+ flashcards');
    }

    if (battles.isNotEmpty) {
      final winRate = _calculateBattleWinRate(battles);
      if (winRate >= 0.8) {
        achievements.add(
            'High battle win rate (${(winRate * 100).toStringAsFixed(1)}%)');
      }
    }

    return achievements;
  }

  List<String> _identifyChallenges(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final challenges = <String>[];

    if (sessions.isEmpty) {
      challenges.add('No study sessions recorded');
    }

    if (reviews.isNotEmpty) {
      final accuracy = _calculateFlashcardAccuracy(reviews);
      if (accuracy < 0.6) {
        challenges.add('Low flashcard accuracy');
      }
    }

    return challenges;
  }

  List<String> _identifyOpportunities(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final opportunities = <String>[];

    if (sessions.length < 5) {
      opportunities.add('Increase study frequency for better results');
    }

    if (reviews.length < 50) {
      opportunities.add('Review more flashcards to improve retention');
    }

    return opportunities;
  }

  int? _findMostCommon(List<int> list) {
    if (list.isEmpty) return null;

    final counts = <int, int>{};
    for (final item in list) {
      counts[item] = (counts[item] ?? 0) + 1;
    }

    return counts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  List<LearningWeakness> _analyzeFlashcardWeaknesses(
      List<Map<String, dynamic>> reviews) {
    final weaknesses = <LearningWeakness>[];

    // Group by topic
    final topicGroups = <String, List<Map<String, dynamic>>>{};
    for (final review in reviews) {
      final topic = review['topic'] ?? 'General';
      if (!topicGroups.containsKey(topic)) {
        topicGroups[topic] = [];
      }
      topicGroups[topic]!.add(review);
    }

    // Analyze each topic
    for (final entry in topicGroups.entries) {
      final topic = entry.key;
      final topicReviews = entry.value;

      final accuracy = _calculateFlashcardAccuracy(topicReviews);
      if (accuracy < 0.6) {
        weaknesses.add(LearningWeakness(
          id: 'weakness_${topic.hashCode}',
          area: topic,
          type: 'flashcard_accuracy',
          severity: (0.6 - accuracy) * 2, // Scale to 0-1
          description: 'Low accuracy in $topic flashcards',
          recommendations: [
            'Review $topic concepts',
            'Practice more $topic questions'
          ],
          lastOccurrence: DateTime.now(),
        ));
      }
    }

    return weaknesses;
  }

  List<LearningWeakness> _analyzeBattleWeaknesses(
      List<Map<String, dynamic>> battles) {
    final weaknesses = <LearningWeakness>[];

    // Group by subject
    final subjectGroups = <String, List<Map<String, dynamic>>>{};
    for (final battle in battles) {
      final subject = battle['subject'] ?? 'General';
      if (!subjectGroups.containsKey(subject)) {
        subjectGroups[subject] = [];
      }
      subjectGroups[subject]!.add(battle);
    }

    // Analyze each subject
    for (final entry in subjectGroups.entries) {
      final subject = entry.key;
      final subjectBattles = entry.value;

      final winRate = _calculateBattleWinRate(subjectBattles);
      if (winRate < 0.5) {
        weaknesses.add(LearningWeakness(
          id: 'weakness_${subject.hashCode}',
          area: subject,
          type: 'battle_performance',
          severity: (0.5 - winRate) * 2, // Scale to 0-1
          description: 'Low win rate in $subject battles',
          recommendations: [
            'Practice $subject concepts',
            'Review $subject materials'
          ],
          lastOccurrence: DateTime.now(),
        ));
      }
    }

    return weaknesses;
  }

  List<LearningWeakness> _analyzeExamWeaknesses(
      List<Map<String, dynamic>> exams) {
    final weaknesses = <LearningWeakness>[];

    // Group by subject
    final subjectGroups = <String, List<Map<String, dynamic>>>{};
    for (final exam in exams) {
      final subject = exam['subject'] ?? 'General';
      if (!subjectGroups.containsKey(subject)) {
        subjectGroups[subject] = [];
      }
      subjectGroups[subject]!.add(exam);
    }

    // Analyze each subject
    for (final entry in subjectGroups.entries) {
      final subject = entry.key;
      final subjectExams = entry.value;

      final averageScore = _calculateAverageExamScore(subjectExams);
      if (averageScore < 70) {
        weaknesses.add(LearningWeakness(
          id: 'weakness_${subject.hashCode}',
          area: subject,
          type: 'exam_performance',
          severity: (70 - averageScore) / 100, // Scale to 0-1
          description: 'Low exam scores in $subject',
          recommendations: [
            'Study $subject more thoroughly',
            'Take practice exams'
          ],
          lastOccurrence: DateTime.now(),
        ));
      }
    }

    return weaknesses;
  }
}
