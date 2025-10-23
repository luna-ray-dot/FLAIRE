import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/personalized_reports.dart';
import '../utils/logger.dart';

/// Personalized reports service for weekly reports, habit analysis, and goal tracking
class PersonalizedReportsService {
  factory PersonalizedReportsService() => _instance;
  PersonalizedReportsService._internal();
  static final PersonalizedReportsService _instance =
      PersonalizedReportsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Removed unused auth field

  /// Generate weekly learning report
  Future<WeeklyLearningReport> generateWeeklyReport({
    required String userId,
    DateTime? weekStart,
  }) async {
    try {
      final now = DateTime.now();
      final start = weekStart ?? _getWeekStart(now);
      final end = start.add(const Duration(days: 7));

      // Get data for the week
      final studySessions = await _getStudySessions(userId, start, end);
      final flashcardReviews = await _getFlashcardReviews(userId, start, end);
      final battleResults = await _getBattleResults(userId, start, end);
      final examResults = await _getExamResults(userId, start, end);

      // Calculate metrics
      final totalStudyTime = _calculateTotalStudyTime(studySessions);
      final averageSessionDuration =
          _calculateAverageSessionDuration(studySessions);
      final flashcardAccuracy = _calculateFlashcardAccuracy(flashcardReviews);
      final battleWinRate = _calculateBattleWinRate(battleResults);
      final averageExamScore = _calculateAverageExamScore(examResults);

      // Analyze habits
      final studyHabits = _analyzeStudyHabits(studySessions);
      final learningPatterns =
          _analyzeLearningPatterns(studySessions, flashcardReviews);

      // Generate insights
      final insights = _generateWeeklyInsights(
        studySessions,
        flashcardReviews,
        battleResults,
        examResults,
      );

      // Generate recommendations
      final recommendations = _generateWeeklyRecommendations(
        studyHabits,
        learningPatterns,
        flashcardAccuracy,
        battleWinRate,
      );

      // Compare with previous week
      final previousWeekStart = start.subtract(const Duration(days: 7));
      final previousWeekEnd = start;
      final previousWeekData = await _getPreviousWeekData(
          userId, previousWeekStart, previousWeekEnd);
      final comparison = _compareWithPreviousWeek(
        totalStudyTime,
        flashcardAccuracy,
        battleWinRate,
        previousWeekData,
      );

      final report = WeeklyLearningReport(
        id: 'weekly_report_${start.millisecondsSinceEpoch}',
        userId: userId,
        weekStart: start,
        weekEnd: end,
        totalStudyTime: totalStudyTime,
        totalSessions: studySessions.length,
        averageSessionDuration: averageSessionDuration,
        flashcardsReviewed: flashcardReviews.length,
        flashcardAccuracy: flashcardAccuracy,
        battlesParticipated: battleResults.length,
        battleWinRate: battleWinRate,
        examsTaken: examResults.length,
        averageExamScore: averageExamScore,
        studyHabits: studyHabits,
        learningPatterns: learningPatterns,
        insights: insights,
        recommendations: recommendations,
        comparison: comparison,
        achievements: _identifyWeeklyAchievements(
            studySessions, flashcardReviews, battleResults),
        challenges: _identifyWeeklyChallenges(
            studySessions, flashcardReviews, battleResults),
        goalsProgress: await _getGoalsProgress(userId, start, end),
        generatedAt: DateTime.now(),
      );

      // Save report
      await _saveWeeklyReport(report);

      return report;
    } catch (e) {
      Logger.error('Error generating weekly report: $e');
      rethrow;
    }
  }

  /// Analyze study habits
  Future<StudyHabitsAnalysis> analyzeStudyHabits({
    required String userId,
    int days = 30,
  }) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(Duration(days: days));

      final studySessions = await _getStudySessions(userId, start, now);
      final flashcardReviews = await _getFlashcardReviews(userId, start, now);

      // Analyze consistency
      final consistency = _analyzeConsistency(studySessions);

      // Analyze timing patterns
      final timingPatterns = _analyzeTimingPatterns(studySessions);

      // Analyze duration patterns
      final durationPatterns = _analyzeDurationPatterns(studySessions);

      // Analyze subject preferences
      final subjectPreferences = _analyzeSubjectPreferences(studySessions);

      // Analyze productivity patterns
      final productivityPatterns =
          _analyzeProductivityPatterns(studySessions, flashcardReviews);

      final analysis = StudyHabitsAnalysis(
        userId: userId,
        period: AnalysisPeriod(start: start, end: now, duration: days),
        consistency: consistency,
        timingPatterns: timingPatterns,
        durationPatterns: durationPatterns,
        subjectPreferences: subjectPreferences,
        productivityPatterns: productivityPatterns,
        habitStrengths: _identifyHabitStrengths(
            consistency, timingPatterns, durationPatterns),
        habitWeaknesses: _identifyHabitWeaknesses(
            consistency, timingPatterns, durationPatterns),
        improvementSuggestions: _generateHabitImprovements(
            consistency, timingPatterns, durationPatterns),
        analyzedAt: DateTime.now(),
      );

      return analysis;
    } catch (e) {
      Logger.error('Error analyzing study habits: $e');
      rethrow;
    }
  }

  /// Track and update goals
  Future<void> updateGoalProgress({
    required String goalId,
    required double progress,
    String? note,
  }) async {
    try {
      final goalRef = _firestore.collection('learning_goals').doc(goalId);

      await _firestore.runTransaction((transaction) async {
        final goalDoc = await transaction.get(goalRef);
        if (!goalDoc.exists) return;

        final goalData = goalDoc.data()!;
        final currentProgress = goalData['currentProgress'] ?? 0.0;
        final newProgress = (currentProgress + progress).clamp(0.0, 1.0);

        // Update goal progress
        transaction.update(goalRef, {
          'currentProgress': newProgress,
          'lastUpdated': FieldValue.serverTimestamp(),
          'status': newProgress >= 1.0 ? 'completed' : goalData['status'],
        });

        // Log progress update
        await _logGoalProgress(goalId, progress, note);
      });
    } catch (e) {
      Logger.error('Error updating goal progress: $e');
    }
  }

  /// Get personalized recommendations
  Future<List<PersonalizedRecommendation>> getPersonalizedRecommendations({
    required String userId,
    int limit = 10,
  }) async {
    try {
      final recommendations = <PersonalizedRecommendation>[];

      // Get user's learning data
      final now = DateTime.now();
      final start = now.subtract(const Duration(days: 30));

      final studySessions = await _getStudySessions(userId, start, now);
      final flashcardReviews = await _getFlashcardReviews(userId, start, now);
      final battleResults = await _getBattleResults(userId, start, now);
      final examResults = await _getExamResults(userId, start, now);

      // Get user's goals
      final goals = await _getUserGoals(userId);

      // Get user's learning style
      final learningStyle = await _getUserLearningStyle(userId);

      // Generate recommendations based on different factors
      recommendations.addAll(_generatePerformanceBasedRecommendations(
        studySessions,
        flashcardReviews,
        battleResults,
        examResults,
      ));

      recommendations.addAll(_generateGoalBasedRecommendations(goals));

      recommendations.addAll(_generateStyleBasedRecommendations(learningStyle));

      recommendations.addAll(_generateHabitBasedRecommendations(studySessions));

      // Sort by priority and relevance
      recommendations.sort((a, b) {
        final priorityOrder = {'high': 3, 'medium': 2, 'low': 1};
        final aPriority = priorityOrder[a.priority] ?? 0;
        final bPriority = priorityOrder[b.priority] ?? 0;

        if (aPriority != bPriority) {
          return bPriority.compareTo(aPriority);
        }

        return b.relevanceScore.compareTo(a.relevanceScore);
      });

      return recommendations.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting personalized recommendations: $e');
      return [];
    }
  }

  /// Generate habit tracking report
  Future<HabitTrackingReport> generateHabitTrackingReport({
    required String userId,
    int days = 30,
  }) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(Duration(days: days));

      final studySessions = await _getStudySessions(userId, start, now);
      final flashcardReviews = await _getFlashcardReviews(userId, start, now);

      // Track daily habits
      final dailyHabits =
          _trackDailyHabits(studySessions, flashcardReviews, start, now);

      // Calculate habit streaks
      final habitStreaks = _calculateHabitStreaks(dailyHabits);

      // Identify habit trends
      final habitTrends = _identifyHabitTrends(dailyHabits);

      // Generate habit insights
      final habitInsights =
          _generateHabitInsights(dailyHabits, habitStreaks, habitTrends);

      final report = HabitTrackingReport(
        userId: userId,
        period: AnalysisPeriod(start: start, end: now, duration: days),
        dailyHabits: dailyHabits,
        habitStreaks: habitStreaks,
        habitTrends: habitTrends,
        habitInsights: habitInsights,
        overallHabitScore: _calculateOverallHabitScore(dailyHabits),
        mostConsistentHabit: _getMostConsistentHabit(dailyHabits),
        mostImprovedHabit: _getMostImprovedHabit(habitTrends),
        habitRecommendations:
            _generateHabitRecommendations(dailyHabits, habitStreaks),
        generatedAt: DateTime.now(),
      );

      return report;
    } catch (e) {
      Logger.error('Error generating habit tracking report: $e');
      rethrow;
    }
  }

  /// Generate progress summary
  Future<ProgressSummary> generateProgressSummary({
    required String userId,
    String? subject,
    int days = 30,
  }) async {
    try {
      final now = DateTime.now();
      final start = now.subtract(Duration(days: days));

      final studySessions =
          await _getStudySessions(userId, start, now, subject);
      final flashcardReviews =
          await _getFlashcardReviews(userId, start, now, subject);
      final battleResults =
          await _getBattleResults(userId, start, now, subject);
      final examResults = await _getExamResults(userId, start, now, subject);

      // Calculate progress metrics
      final totalStudyTime = _calculateTotalStudyTime(studySessions);
      final averageAccuracy = _calculateFlashcardAccuracy(flashcardReviews);
      final battleWinRate = _calculateBattleWinRate(battleResults);
      final averageExamScore = _calculateAverageExamScore(examResults);

      // Calculate progress trends
      final studyTimeTrend = _calculateTrend(studySessions, 'duration');
      final accuracyTrend = _calculateTrend(flashcardReviews, 'isCorrect');
      final winRateTrend = _calculateTrend(battleResults, 'result');

      // Get goals progress
      final goalsProgress =
          await _getGoalsProgress(userId, start, now, subject);

      // Generate summary insights
      final insights = _generateProgressInsights(
        totalStudyTime,
        averageAccuracy,
        battleWinRate,
        averageExamScore,
        studyTimeTrend,
        accuracyTrend,
        winRateTrend,
      );

      final summary = ProgressSummary(
        userId: userId,
        subject: subject ?? 'all',
        period: AnalysisPeriod(start: start, end: now, duration: days),
        totalStudyTime: totalStudyTime,
        averageAccuracy: averageAccuracy,
        battleWinRate: battleWinRate,
        averageExamScore: averageExamScore,
        studyTimeTrend: studyTimeTrend,
        accuracyTrend: accuracyTrend,
        winRateTrend: winRateTrend,
        goalsProgress: goalsProgress,
        insights: insights,
        achievements: _identifyProgressAchievements(
            studySessions, flashcardReviews, battleResults),
        areasForImprovement: _identifyAreasForImprovement(
            flashcardReviews, battleResults, examResults),
        nextSteps: _generateNextSteps(insights, goalsProgress),
        generatedAt: DateTime.now(),
      );

      return summary;
    } catch (e) {
      Logger.error('Error generating progress summary: $e');
      rethrow;
    }
  }

  // Private helper methods
  DateTime _getWeekStart(DateTime date) {
    final weekday = date.weekday;
    return date.subtract(Duration(days: weekday - 1));
  }

  Future<List<Map<String, dynamic>>> _getStudySessions(
    String userId,
    DateTime start,
    DateTime end, [
    String? subject,
  ]) async {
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
    DateTime start,
    DateTime end, [
    String? subject,
  ]) async {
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
    DateTime start,
    DateTime end, [
    String? subject,
  ]) async {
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
    DateTime start,
    DateTime end, [
    String? subject,
  ]) async {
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
    return sessions.fold<int>(0, (total, session) {
      final dynamic d = session['duration'];
      if (d is num) return total + d.toInt();
      return total;
    });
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

  StudyHabits _analyzeStudyHabits(List<Map<String, dynamic>> sessions) {
    return StudyHabits(
      consistency: _analyzeConsistency(sessions),
      preferredTimes: _analyzePreferredTimes(sessions),
      averageDuration: _calculateAverageSessionDuration(sessions),
      frequency: sessions.length / 7, // Sessions per day
      productivity: _calculateProductivity(sessions),
    );
  }

  LearningPatterns _analyzeLearningPatterns(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
  ) {
    return LearningPatterns(
      studyTimeDistribution: _analyzeStudyTimeDistribution(sessions),
      accuracyTrends: _analyzeAccuracyTrends(reviews),
      retentionPatterns: _analyzeRetentionPatterns(reviews),
      learningVelocity: _calculateLearningVelocity(sessions, reviews),
      focusPatterns: _analyzeFocusPatterns(sessions),
    );
  }

  List<String> _generateWeeklyInsights(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
    List<Map<String, dynamic>> exams,
  ) {
    final insights = <String>[];

    if (sessions.isNotEmpty) {
      final totalTime = _calculateTotalStudyTime(sessions);
      insights.add('You studied for $totalTime minutes this week');
    }

    if (reviews.isNotEmpty) {
      final accuracy = _calculateFlashcardAccuracy(reviews);
      insights.add(
          'Your flashcard accuracy was ${(accuracy * 100).toStringAsFixed(1)}%');
    }

    if (battles.isNotEmpty) {
      final winRate = _calculateBattleWinRate(battles);
      insights.add(
          'You won ${(winRate * 100).toStringAsFixed(1)}% of your battles');
    }

    return insights;
  }

  List<String> _generateWeeklyRecommendations(
    StudyHabits habits,
    LearningPatterns patterns,
    double accuracy,
    double winRate,
  ) {
    final recommendations = <String>[];

    if (habits.consistency < 0.5) {
      recommendations.add('Try to study more consistently throughout the week');
    }

    if (accuracy < 0.7) {
      recommendations.add('Focus on improving your flashcard accuracy');
    }

    if (winRate < 0.5) {
      recommendations
          .add('Practice more battle scenarios to improve your win rate');
    }

    return recommendations;
  }

  Future<Map<String, dynamic>> _getPreviousWeekData(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    try {
      final sessions = await _getStudySessions(userId, start, end);
      final reviews = await _getFlashcardReviews(userId, start, end);
      final battles = await _getBattleResults(userId, start, end);

      return {
        'totalStudyTime': _calculateTotalStudyTime(sessions),
        'flashcardAccuracy': _calculateFlashcardAccuracy(reviews),
        'battleWinRate': _calculateBattleWinRate(battles),
      };
    } catch (e) {
      Logger.error('Error getting previous week data: $e');
      return {};
    }
  }

  WeekComparison _compareWithPreviousWeek(
    int currentStudyTime,
    double currentAccuracy,
    double currentWinRate,
    Map<String, dynamic> previousData,
  ) {
    final previousStudyTime = previousData['totalStudyTime'] ?? 0;
    final previousAccuracy = previousData['flashcardAccuracy'] ?? 0.0;
    final previousWinRate = previousData['battleWinRate'] ?? 0.0;

    return WeekComparison(
      studyTimeChange: _calculatePercentageChange(
        currentStudyTime.toDouble(),
        (previousStudyTime as num).toDouble(),
      ),
      accuracyChange:
          _calculatePercentageChange(currentAccuracy, previousAccuracy),
      winRateChange:
          _calculatePercentageChange(currentWinRate, previousWinRate),
      overallTrend: _calculateOverallTrend(
        _calculatePercentageChange(
            currentStudyTime.toDouble(), previousStudyTime.toDouble()),
        _calculatePercentageChange(currentAccuracy, previousAccuracy),
        _calculatePercentageChange(currentWinRate, previousWinRate),
      ),
    );
  }

  double _calculatePercentageChange(double current, double previous) {
    if (previous == 0) return current > 0 ? 100.0 : 0.0;
    return ((current - previous) / previous) * 100;
  }

  String _calculateOverallTrend(
      double studyTimeChange, double accuracyChange, double winRateChange) {
    final averageChange =
        (studyTimeChange + accuracyChange + winRateChange) / 3;

    if (averageChange > 10) return 'improving';
    if (averageChange < -10) return 'declining';
    return 'stable';
  }

  List<String> _identifyWeeklyAchievements(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final achievements = <String>[];

    if (sessions.length >= 5) {
      achievements.add('Completed 5+ study sessions');
    }

    if (reviews.length >= 50) {
      achievements.add('Reviewed 50+ flashcards');
    }

    if (battles.isNotEmpty) {
      final winRate = _calculateBattleWinRate(battles);
      if (winRate >= 0.8) {
        achievements.add('High battle win rate');
      }
    }

    return achievements;
  }

  List<String> _identifyWeeklyChallenges(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
  ) {
    final challenges = <String>[];

    if (sessions.isEmpty) {
      challenges.add('No study sessions completed');
    }

    if (reviews.isNotEmpty) {
      final accuracy = _calculateFlashcardAccuracy(reviews);
      if (accuracy < 0.6) {
        challenges.add('Low flashcard accuracy');
      }
    }

    return challenges;
  }

  Future<List<GoalProgress>> _getGoalsProgress(
    String userId,
    DateTime start,
    DateTime end, [
    String? subject,
  ]) async {
    try {
      Query query = _firestore
          .collection('learning_goals')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active');

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();
      final goals = <GoalProgress>[];

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final goalId = doc.id;

        // Calculate progress for this goal
        final progress = await _calculateGoalProgress(goalId, start, end);

        goals.add(GoalProgress(
          goalId: goalId,
          title: data['title'] ?? '',
          targetValue: (data['targetValue'] ?? 0.0).toDouble(),
          currentValue: progress,
          progressPercentage: (progress / (data['targetValue'] ?? 1.0)) * 100,
          status: data['status'] ?? 'active',
        ));
      }

      return goals;
    } catch (e) {
      Logger.error('Error getting goals progress: $e');
      return [];
    }
  }

  Future<double> _calculateGoalProgress(
      String goalId, DateTime start, DateTime end) async {
    try {
      // Get the goal to determine its type
      final goalDoc = await _firestore.collection('goals').doc(goalId).get();
      if (!goalDoc.exists) {
        return 0.0;
      }

      final goalData = goalDoc.data()!;
      final goalType = goalData['type'] ?? 'study_time';
      final targetValue = (goalData['targetValue'] ?? 100.0).toDouble();

      // Calculate progress based on goal type
      double currentValue = 0.0;

      switch (goalType) {
        case 'study_time':
          // Sum up study session durations
          final sessions = await _firestore
              .collection('study_sessions')
              .where('userId', isEqualTo: goalData['userId'])
              .where('startTime',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(start))
              .where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(end))
              .get();

          currentValue = sessions.docs.fold(0.0, (total, doc) {
            final data = doc.data();
            return total + ((data['duration'] ?? 0) as num).toDouble();
          });
          break;

        case 'flashcards':
          // Count reviewed flashcards
          final reviews = await _firestore
              .collection('flashcard_reviews')
              .where('userId', isEqualTo: goalData['userId'])
              .where('reviewedAt',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(start))
              .where('reviewedAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
              .get();

          currentValue = reviews.docs.length.toDouble();
          break;

        case 'battles':
          // Count completed battles
          final battles = await _firestore
              .collection('battles')
              .where('participants', arrayContains: goalData['userId'])
              .where('completedAt',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(start))
              .where('completedAt',
                  isLessThanOrEqualTo: Timestamp.fromDate(end))
              .get();

          currentValue = battles.docs.length.toDouble();
          break;

        default:
          currentValue = 0.0;
      }

      // Calculate percentage progress
      return targetValue > 0
          ? (currentValue / targetValue).clamp(0.0, 1.0)
          : 0.0;
    } catch (e) {
      Logger.error('Error calculating goal progress: $e');
      return 0.0;
    }
  }

  Future<void> _saveWeeklyReport(WeeklyLearningReport report) async {
    try {
      await _firestore
          .collection('weekly_reports')
          .doc(report.id)
          .set(report.toMap());
    } catch (e) {
      Logger.error('Error saving weekly report: $e');
    }
  }

  Future<void> _logGoalProgress(
      String goalId, double progress, String? note) async {
    try {
      await _firestore.collection('goal_progress_logs').add({
        'goalId': goalId,
        'progress': progress,
        'note': note,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error logging goal progress: $e');
    }
  }

  // Additional helper methods for habit analysis
  double _analyzeConsistency(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) return 0.0;

    // Group sessions by day
    final dailySessions = <DateTime, int>{};
    for (final session in sessions) {
      final date = (session['startTime'] as Timestamp).toDate();
      final day = DateTime(date.year, date.month, date.day);
      dailySessions[day] = (dailySessions[day] ?? 0) + 1;
    }

    // Calculate consistency as percentage of days with at least one session
    final totalDays = dailySessions.keys.length;
    final daysWithSessions = dailySessions.values.where((v) => v > 0).length;

    return totalDays > 0 ? daysWithSessions / totalDays : 0.0;
  }

  List<int> _analyzeTimingPatterns(List<Map<String, dynamic>> sessions) {
    final hourlyCounts = List<int>.filled(24, 0);

    for (final session in sessions) {
      final date = (session['startTime'] as Timestamp).toDate();
      final hour = date.hour;
      hourlyCounts[hour]++;
    }

    return hourlyCounts;
  }

  Map<String, int> _analyzeDurationPatterns(
      List<Map<String, dynamic>> sessions) {
    final durationRanges = <String, int>{
      'short': 0, // < 30 minutes
      'medium': 0, // 30-60 minutes
      'long': 0, // > 60 minutes
    };

    for (final session in sessions) {
      final duration = session['duration'] ?? 0;
      if (duration < 30) {
        durationRanges['short'] = durationRanges['short']! + 1;
      } else if (duration <= 60) {
        durationRanges['medium'] = durationRanges['medium']! + 1;
      } else {
        durationRanges['long'] = durationRanges['long']! + 1;
      }
    }

    return durationRanges;
  }

  Map<String, int> _analyzeSubjectPreferences(
      List<Map<String, dynamic>> sessions) {
    final subjectCounts = <String, int>{};

    for (final session in sessions) {
      final subject = session['subject'] ?? 'Unknown';
      subjectCounts[subject] = (subjectCounts[subject] ?? 0) + 1;
    }

    return subjectCounts;
  }

  double _analyzeProductivityPatterns(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
  ) {
    if (sessions.isEmpty) return 0.0;

    final totalStudyTime = _calculateTotalStudyTime(sessions);
    final totalReviews = reviews.length;

    return totalStudyTime > 0 ? totalReviews / (totalStudyTime / 60) : 0.0;
  }

  List<String> _identifyHabitStrengths(
    double consistency,
    List<int> timingPatterns,
    Map<String, int> durationPatterns,
  ) {
    final strengths = <String>[];

    if (consistency > 0.7) {
      strengths.add('High study consistency');
    }

    final mostProductiveHour = _findMostProductiveHour(timingPatterns);
    if (mostProductiveHour != null) {
      strengths.add('Consistent study time at $mostProductiveHour:00');
    }

    final mediumSessions = durationPatterns['medium'] ?? 0;
    final totalSessions = durationPatterns.values.fold(0, (a, b) => a + b);
    if (totalSessions > 0 && mediumSessions / totalSessions > 0.5) {
      strengths.add('Optimal session duration');
    }

    return strengths;
  }

  List<String> _identifyHabitWeaknesses(
    double consistency,
    List<int> timingPatterns,
    Map<String, int> durationPatterns,
  ) {
    final weaknesses = <String>[];

    if (consistency < 0.5) {
      weaknesses.add('Low study consistency');
    }

    final shortSessions = durationPatterns['short'] ?? 0;
    final totalSessions = durationPatterns.values.fold(0, (a, b) => a + b);
    if (totalSessions > 0 && shortSessions / totalSessions > 0.6) {
      weaknesses.add('Too many short study sessions');
    }

    return weaknesses;
  }

  List<String> _generateHabitImprovements(
    double consistency,
    List<int> timingPatterns,
    Map<String, int> durationPatterns,
  ) {
    final improvements = <String>[];

    if (consistency < 0.5) {
      improvements.add('Set a daily study schedule');
    }

    final shortSessions = durationPatterns['short'] ?? 0;
    final totalSessions = durationPatterns.values.fold(0, (a, b) => a + b);
    if (totalSessions > 0 && shortSessions / totalSessions > 0.6) {
      improvements.add('Try longer, more focused study sessions');
    }

    return improvements;
  }

  int? _findMostProductiveHour(List<int> hourlyCounts) {
    if (hourlyCounts.isEmpty) return null;

    int maxCount = 0;
    int maxHour = 0;

    for (int i = 0; i < hourlyCounts.length; i++) {
      if (hourlyCounts[i] > maxCount) {
        maxCount = hourlyCounts[i];
        maxHour = i;
      }
    }

    return maxCount > 0 ? maxHour : null;
  }

  // Additional helper methods for recommendations
  Future<List<Map<String, dynamic>>> _getUserGoals(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('learning_goals')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting user goals: $e');
      return [];
    }
  }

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

  List<PersonalizedRecommendation> _generatePerformanceBasedRecommendations(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
    List<Map<String, dynamic>> exams,
  ) {
    final recommendations = <PersonalizedRecommendation>[];

    if (sessions.isEmpty) {
      recommendations.add(PersonalizedRecommendation(
        id: 'rec_perf_1',
        type: 'performance',
        title: 'Start Studying',
        description: 'Begin your learning journey with regular study sessions',
        priority: 'high',
        relevanceScore: 0.9,
        estimatedTime: 30,
        resources: ['study_guide', 'beginner_materials'],
        reasoning: 'No study sessions recorded',
        expectedImpact: 0.8,
      ));
    }

    if (reviews.isNotEmpty) {
      final accuracy = _calculateFlashcardAccuracy(reviews);
      if (accuracy < 0.7) {
        recommendations.add(PersonalizedRecommendation(
          id: 'rec_perf_2',
          type: 'performance',
          title: 'Improve Flashcard Accuracy',
          description:
              'Focus on understanding concepts before moving to next cards',
          priority: 'high',
          relevanceScore: 0.8,
          estimatedTime: 25,
          resources: ['accuracy_tips', 'concept_review'],
          reasoning: 'Low flashcard accuracy detected',
          expectedImpact: 0.6,
        ));
      }
    }

    return recommendations;
  }

  List<PersonalizedRecommendation> _generateGoalBasedRecommendations(
    List<Map<String, dynamic>> goals,
  ) {
    final recommendations = <PersonalizedRecommendation>[];

    for (final goal in goals) {
      final title = goal['title'] ?? '';
      final progress = goal['currentProgress'] ?? 0.0;

      if (progress < 0.3) {
        recommendations.add(PersonalizedRecommendation(
          id: 'rec_goal_${goal.hashCode}',
          type: 'goal',
          title: 'Focus on $title',
          description: 'Make progress on your goal: $title',
          priority: 'medium',
          relevanceScore: 0.7,
          estimatedTime: 45,
          resources: ['goal_tracking', 'progress_tools'],
          reasoning: 'Goal progress is low',
          expectedImpact: 0.5,
        ));
      }
    }

    return recommendations;
  }

  List<PersonalizedRecommendation> _generateStyleBasedRecommendations(
    Map<String, dynamic> learningStyle,
  ) {
    final recommendations = <PersonalizedRecommendation>[];
    final style = learningStyle['style'] ?? 'mixed';

    switch (style) {
      case 'visual':
        recommendations.add(PersonalizedRecommendation(
          id: 'rec_style_visual',
          type: 'learning_style',
          title: 'Use Visual Learning Tools',
          description: 'Create mind maps and diagrams for better understanding',
          priority: 'medium',
          relevanceScore: 0.6,
          estimatedTime: 30,
          resources: ['mind_mapping', 'diagram_tools'],
          reasoning: 'Your learning style is visual',
          expectedImpact: 0.4,
        ));
        break;
      case 'auditory':
        recommendations.add(PersonalizedRecommendation(
          id: 'rec_style_auditory',
          type: 'learning_style',
          title: 'Listen to Audio Content',
          description: 'Use text-to-speech and audio materials',
          priority: 'medium',
          relevanceScore: 0.6,
          estimatedTime: 25,
          resources: ['text_to_speech', 'audio_materials'],
          reasoning: 'Your learning style is auditory',
          expectedImpact: 0.4,
        ));
        break;
    }

    return recommendations;
  }

  List<PersonalizedRecommendation> _generateHabitBasedRecommendations(
    List<Map<String, dynamic>> sessions,
  ) {
    final recommendations = <PersonalizedRecommendation>[];

    if (sessions.length < 3) {
      recommendations.add(PersonalizedRecommendation(
        id: 'rec_habit_frequency',
        type: 'habit',
        title: 'Increase Study Frequency',
        description: 'Study more regularly for better retention',
        priority: 'high',
        relevanceScore: 0.8,
        estimatedTime: 20,
        resources: ['study_schedule', 'reminder_system'],
        reasoning: 'Low study frequency detected',
        expectedImpact: 0.7,
      ));
    }

    return recommendations;
  }

  // Additional helper methods for habit tracking
  List<DailyHabit> _trackDailyHabits(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
    DateTime start,
    DateTime end,
  ) {
    final dailyHabits = <DailyHabit>[];
    var current = start;

    while (current.isBefore(end)) {
      final dayStart = DateTime(current.year, current.month, current.day);
      final dayEnd = dayStart.add(const Duration(days: 1));

      // Count sessions for this day
      final daySessions = sessions.where((session) {
        final sessionTime = (session['startTime'] as Timestamp).toDate();
        return sessionTime.isAfter(dayStart) && sessionTime.isBefore(dayEnd);
      }).toList();

      // Count reviews for this day
      final dayReviews = reviews.where((review) {
        final reviewTime = (review['timestamp'] as Timestamp).toDate();
        return reviewTime.isAfter(dayStart) && reviewTime.isBefore(dayEnd);
      }).toList();

      dailyHabits.add(DailyHabit(
        date: dayStart,
        studySessions: daySessions.length,
        flashcardReviews: dayReviews.length,
        studyTime: _calculateTotalStudyTime(daySessions),
        accuracy: _calculateFlashcardAccuracy(dayReviews),
        completed: daySessions.isNotEmpty || dayReviews.isNotEmpty,
      ));

      current = current.add(const Duration(days: 1));
    }

    return dailyHabits;
  }

  Map<String, int> _calculateHabitStreaks(List<DailyHabit> dailyHabits) {
    final streaks = <String, int>{
      'study': 0,
      'flashcards': 0,
      'accuracy': 0,
    };

    int currentStudyStreak = 0;
    int currentFlashcardStreak = 0;
    int currentAccuracyStreak = 0;

    for (final habit in dailyHabits.reversed) {
      if (habit.studySessions > 0) {
        currentStudyStreak++;
      } else {
        break;
      }
    }

    for (final habit in dailyHabits.reversed) {
      if (habit.flashcardReviews > 0) {
        currentFlashcardStreak++;
      } else {
        break;
      }
    }

    for (final habit in dailyHabits.reversed) {
      if (habit.accuracy >= 0.7) {
        currentAccuracyStreak++;
      } else {
        break;
      }
    }

    streaks['study'] = currentStudyStreak;
    streaks['flashcards'] = currentFlashcardStreak;
    streaks['accuracy'] = currentAccuracyStreak;

    return streaks;
  }

  List<String> _identifyHabitTrends(List<DailyHabit> dailyHabits) {
    final trends = <String>[];

    if (dailyHabits.length < 7) return trends;

    // Analyze last 7 days vs previous 7 days
    final recent = dailyHabits.take(7).toList();
    final previous = dailyHabits.skip(7).take(7).toList();

    if (recent.isNotEmpty && previous.isNotEmpty) {
      final recentStudyTime =
          recent.fold(0, (acc, habit) => acc + habit.studyTime);
      final previousStudyTime =
          previous.fold(0, (acc, habit) => acc + habit.studyTime);

      if (recentStudyTime > previousStudyTime * 1.2) {
        trends.add('Study time is increasing');
      } else if (recentStudyTime < previousStudyTime * 0.8) {
        trends.add('Study time is decreasing');
      }

      final recentAccuracy =
          recent.fold(0.0, (acc, habit) => acc + habit.accuracy) /
              recent.length;
      final previousAccuracy =
          previous.fold(0.0, (acc, habit) => acc + habit.accuracy) /
              previous.length;

      if (recentAccuracy > previousAccuracy + 0.1) {
        trends.add('Accuracy is improving');
      } else if (recentAccuracy < previousAccuracy - 0.1) {
        trends.add('Accuracy is declining');
      }
    }

    return trends;
  }

  List<String> _generateHabitInsights(
    List<DailyHabit> dailyHabits,
    Map<String, int> habitStreaks,
    List<String> habitTrends,
  ) {
    final insights = <String>[];

    final totalStudyTime =
        dailyHabits.fold(0, (acc, habit) => acc + habit.studyTime);
    insights.add('Total study time: $totalStudyTime minutes');

    final studyStreak = habitStreaks['study'] ?? 0;
    if (studyStreak > 0) {
      insights.add('Current study streak: $studyStreak days');
    }

    final flashcardStreak = habitStreaks['flashcards'] ?? 0;
    if (flashcardStreak > 0) {
      insights.add('Current flashcard streak: $flashcardStreak days');
    }

    insights.addAll(habitTrends);

    return insights;
  }

  double _calculateOverallHabitScore(List<DailyHabit> dailyHabits) {
    if (dailyHabits.isEmpty) return 0.0;

    final completedDays = dailyHabits.where((habit) => habit.completed).length;
    final totalDays = dailyHabits.length;

    return completedDays / totalDays;
  }

  String _getMostConsistentHabit(List<DailyHabit> dailyHabits) {
    if (dailyHabits.isEmpty) return 'None';

    final studyDays =
        dailyHabits.where((habit) => habit.studySessions > 0).length;
    final flashcardDays =
        dailyHabits.where((habit) => habit.flashcardReviews > 0).length;

    if (studyDays > flashcardDays) {
      return 'Study sessions';
    } else if (flashcardDays > studyDays) {
      return 'Flashcard reviews';
    } else {
      return 'Both equally';
    }
  }

  String _getMostImprovedHabit(List<String> habitTrends) {
    if (habitTrends.isEmpty) return 'None';

    for (final trend in habitTrends) {
      if (trend.contains('increasing') || trend.contains('improving')) {
        return trend;
      }
    }

    return 'None';
  }

  List<String> _generateHabitRecommendations(
    List<DailyHabit> dailyHabits,
    Map<String, int> habitStreaks,
  ) {
    final recommendations = <String>[];

    final overallScore = _calculateOverallHabitScore(dailyHabits);
    if (overallScore < 0.5) {
      recommendations.add('Try to study at least every other day');
    }

    final studyStreak = habitStreaks['study'] ?? 0;
    if (studyStreak < 3) {
      recommendations.add('Build a consistent study routine');
    }

    return recommendations;
  }

  // Additional helper methods for progress summary
  double _calculateTrend(List<Map<String, dynamic>> data, String field) {
    if (data.length < 2) return 0.0;

    // Simple linear trend calculation
    final values = data.map((item) {
      if (field == 'duration') return (item[field] ?? 0).toDouble();
      if (field == 'isCorrect') return (item[field] == true ? 1.0 : 0.0);
      if (field == 'result') return (item[field] == 'win' ? 1.0 : 0.0);
      return 0.0;
    }).toList();

    if (values.isEmpty) return 0.0;

    final firstHalf = values.take(values.length ~/ 2).toList();
    final secondHalf = values.skip(values.length ~/ 2).toList();

    if (firstHalf.isEmpty || secondHalf.isEmpty) return 0.0;

    final firstAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
    final secondAvg = secondHalf.reduce((a, b) => a + b) / secondHalf.length;

    return secondAvg - firstAvg;
  }

  List<String> _generateProgressInsights(
    int totalStudyTime,
    double averageAccuracy,
    double battleWinRate,
    double averageExamScore,
    double studyTimeTrend,
    double accuracyTrend,
    double winRateTrend,
  ) {
    final insights = <String>[];

    insights.add('Total study time: $totalStudyTime minutes');
    insights.add(
        'Average accuracy: ${(averageAccuracy * 100).toStringAsFixed(1)}%');
    insights
        .add('Battle win rate: ${(battleWinRate * 100).toStringAsFixed(1)}%');

    if (studyTimeTrend > 0) {
      insights.add('Study time is increasing');
    } else if (studyTimeTrend < 0) {
      insights.add('Study time is decreasing');
    }

    if (accuracyTrend > 0) {
      insights.add('Accuracy is improving');
    } else if (accuracyTrend < 0) {
      insights.add('Accuracy is declining');
    }

    return insights;
  }

  List<String> _identifyProgressAchievements(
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
        achievements.add('High battle win rate');
      }
    }

    return achievements;
  }

  List<String> _identifyAreasForImprovement(
    List<Map<String, dynamic>> reviews,
    List<Map<String, dynamic>> battles,
    List<Map<String, dynamic>> exams,
  ) {
    final areas = <String>[];

    if (reviews.isNotEmpty) {
      final accuracy = _calculateFlashcardAccuracy(reviews);
      if (accuracy < 0.7) {
        areas.add('Flashcard accuracy');
      }
    }

    if (battles.isNotEmpty) {
      final winRate = _calculateBattleWinRate(battles);
      if (winRate < 0.5) {
        areas.add('Battle performance');
      }
    }

    if (exams.isNotEmpty) {
      final averageScore = _calculateAverageExamScore(exams);
      if (averageScore < 70) {
        areas.add('Exam performance');
      }
    }

    return areas;
  }

  List<String> _generateNextSteps(
    List<String> insights,
    List<GoalProgress> goalsProgress,
  ) {
    final nextSteps = <String>[];

    // Add goal-based next steps
    for (final goal in goalsProgress) {
      if (goal.progressPercentage < 50) {
        nextSteps.add('Focus on ${goal.title}');
      }
    }

    // Add insight-based next steps
    for (final insight in insights) {
      if (insight.contains('decreasing') || insight.contains('declining')) {
        nextSteps.add('Address declining performance');
      }
    }

    if (nextSteps.isEmpty) {
      nextSteps.add('Continue current study routine');
    }

    return nextSteps;
  }

  // Additional helper methods for consistency and patterns
  List<int> _analyzePreferredTimes(List<Map<String, dynamic>> sessions) {
    return _analyzeTimingPatterns(sessions);
  }

  Map<String, double> _analyzeStudyTimeDistribution(
      List<Map<String, dynamic>> sessions) {
    final distribution = <String, double>{
      'morning': 0.0,
      'afternoon': 0.0,
      'evening': 0.0,
      'night': 0.0,
    };

    for (final session in sessions) {
      final date = (session['startTime'] as Timestamp).toDate();
      final hour = date.hour;
      final duration = (session['duration'] ?? 0).toDouble();

      if (hour >= 6 && hour < 12) {
        distribution['morning'] = distribution['morning']! + duration;
      } else if (hour >= 12 && hour < 18) {
        distribution['afternoon'] = distribution['afternoon']! + duration;
      } else if (hour >= 18 && hour < 22) {
        distribution['evening'] = distribution['evening']! + duration;
      } else {
        distribution['night'] = distribution['night']! + duration;
      }
    }

    return distribution;
  }

  List<double> _analyzeAccuracyTrends(List<Map<String, dynamic>> reviews) {
    if (reviews.length < 10) return [];

    // Group reviews by time periods and calculate accuracy for each
    final trends = <double>[];
    final chunkSize = reviews.length ~/ 5; // 5 time periods

    for (int i = 0; i < 5; i++) {
      final start = i * chunkSize;
      final end = (i + 1) * chunkSize;
      final chunk = reviews.sublist(start, end.clamp(0, reviews.length));
      trends.add(_calculateFlashcardAccuracy(chunk));
    }

    return trends;
  }

  List<double> _analyzeRetentionPatterns(List<Map<String, dynamic>> reviews) {
    // Group reviews by flashcard ID and analyze retention over time
    final flashcardGroups = <String, List<Map<String, dynamic>>>{};

    for (final review in reviews) {
      final flashcardId = review['flashcardId'] ?? '';
      if (!flashcardGroups.containsKey(flashcardId)) {
        flashcardGroups[flashcardId] = [];
      }
      flashcardGroups[flashcardId]!.add(review);
    }

    final retentionPatterns = <double>[];

    for (final group in flashcardGroups.values) {
      if (group.length > 1) {
        // Sort by timestamp
        group.sort((a, b) => (a['timestamp'] as Timestamp)
            .compareTo(b['timestamp'] as Timestamp));

        // Calculate retention improvement
        final firstAccuracy = group.first['isCorrect'] == true ? 1.0 : 0.0;
        final lastAccuracy = group.last['isCorrect'] == true ? 1.0 : 0.0;

        retentionPatterns.add(lastAccuracy - firstAccuracy);
      }
    }

    return retentionPatterns;
  }

  double _calculateLearningVelocity(
    List<Map<String, dynamic>> sessions,
    List<Map<String, dynamic>> reviews,
  ) {
    if (sessions.isEmpty) return 0.0;

    final totalStudyTime = _calculateTotalStudyTime(sessions);
    final totalReviews = reviews.length;

    return totalStudyTime > 0 ? totalReviews / (totalStudyTime / 60) : 0.0;
  }

  List<double> _analyzeFocusPatterns(List<Map<String, dynamic>> sessions) {
    // Analyze focus patterns based on session duration and productivity
    final focusPatterns = <double>[];

    for (final session in sessions) {
      final duration = (session['duration'] ?? 0).toDouble();
      final productivity = (session['productivity'] ?? 1.0).toDouble();

      // Focus score based on duration and productivity
      final focusScore = (duration / 60) * productivity; // Normalize to hours
      focusPatterns.add(focusScore);
    }

    return focusPatterns;
  }

  double _calculateProductivity(List<Map<String, dynamic>> sessions) {
    if (sessions.isEmpty) return 0.0;

    final totalProductivity = sessions.fold(0.0,
        (acc, session) => acc + (session['productivity'] ?? 1.0).toDouble());

    return totalProductivity / sessions.length;
  }
}
