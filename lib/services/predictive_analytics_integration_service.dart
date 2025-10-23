import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'advanced_analytics_service.dart';
import 'predictive_intervention_service.dart';
import 'personalized_reports_service.dart';

/// Integration service for predictive analytics and performance insights
/// Connects analytics, interventions, and reports into unified intelligence
class PredictiveAnalyticsIntegrationService {
  factory PredictiveAnalyticsIntegrationService() => _instance;
  PredictiveAnalyticsIntegrationService._internal();
  static final PredictiveAnalyticsIntegrationService _instance =
      PredictiveAnalyticsIntegrationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();
  final PredictiveInterventionService _interventionService =
      PredictiveInterventionService();
  final PersonalizedReportsService _reportsService =
      PersonalizedReportsService();

  // Stream controllers for real-time updates
  final Map<String, DateTime> _lastUpdateTimes = {};

  /// Track study session completion and trigger analytics
  Future<void> onStudySessionCompleted({
    required String userId,
    required String sessionId,
    required int durationMinutes,
    required double performanceScore,
    required String subject,
  }) async {
    try {
      Logger.info('Processing analytics for completed session: $sessionId');

      // Update analytics
      await _updateAnalytics(
        userId: userId,
        sessionId: sessionId,
        duration: durationMinutes,
        performance: performanceScore,
        subject: subject,
      );

      // Update performance trends
      await _updatePerformanceTrends(userId, subject, performanceScore);

      // Check if weekly report should be generated
      await _checkWeeklyReportGeneration(userId);

      Logger.info('Analytics processing complete for session: $sessionId');
    } catch (e) {
      Logger.error('Error processing session analytics: $e');
    }
  }

  /// Track flashcard review and update topic mastery
  Future<void> onFlashcardReviewed({
    required String userId,
    required String cardId,
    required String topic,
    required bool correct,
    required int timeTakenSeconds,
  }) async {
    try {
      Logger.info('Processing flashcard review analytics for topic: $topic');

      // Calculate accuracy
      final accuracy = correct ? 1.0 : 0.0;

      // Update topic metrics
      await _updateTopicMetrics(
        userId: userId,
        topic: topic,
        accuracy: accuracy,
        responseTime: timeTakenSeconds,
      );

      // Check for mastery or weakness interventions
      await _checkTopicMasteryInterventions(userId, topic);
    } catch (e) {
      Logger.error('Error processing flashcard analytics: $e');
    }
  }

  /// Track battle completion and update competitive metrics
  Future<void> onBattleCompleted({
    required String userId,
    required String battleId,
    required bool won,
    required int score,
    required String subject,
  }) async {
    try {
      Logger.info('Processing battle analytics for battle: $battleId');

      // Update battle statistics
      await _updateBattleStats(
        userId: userId,
        won: won,
        score: score,
        subject: subject,
      );

      // Check for competitive engagement interventions
      await _interventionService.checkAndCreateInterventions(userId: userId);
    } catch (e) {
      Logger.error('Error processing battle analytics: $e');
    }
  }

  /// Get comprehensive learning dashboard data
  Future<Map<String, dynamic>> getDashboardData(String userId) async {
    try {
      Logger.info('Fetching dashboard data for user: $userId');

      // Get all analytics in parallel
      final results = await Future.wait([
        _analyticsService.getDetailedPerformanceMetrics(userId: userId),
        _interventionService.getActiveInterventions(userId),
        _getRecentPerformanceTrend(userId),
        _getTopicMasteryOverview(userId),
        _getStudyStreak(userId),
      ]);

      final metrics = results[0] as Map<String, dynamic>;
      final interventions = results[1] as List<Intervention>;
      final performanceTrend = results[2] as Map<String, dynamic>;
      final topicMastery = results[3] as Map<String, dynamic>;
      final studyStreak = results[4] as Map<String, dynamic>;

      // Calculate dashboard insights
      final insights = _calculateDashboardInsights(
        metrics: metrics,
        interventions: interventions,
        trend: performanceTrend,
        mastery: topicMastery,
        streak: studyStreak,
      );

      return {
        'metrics': metrics,
        'interventions': interventions,
        'performanceTrend': performanceTrend,
        'topicMastery': topicMastery,
        'studyStreak': studyStreak,
        'insights': insights,
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      Logger.error('Error fetching dashboard data: $e');
      return {
        'error': e.toString(),
        'metrics': {},
        'interventions': [],
        'insights': [],
      };
    }
  }

  /// Get real-time performance insights
  Future<List<String>> getPerformanceInsights(String userId) async {
    try {
      final insights = <String>[];

      // Get metrics
      final metrics = await _analyticsService.getDetailedPerformanceMetrics(
        userId: userId,
      );

      // Get interventions
      final interventions =
          await _interventionService.getActiveInterventions(userId);

      // Performance insights
      final overallAccuracy = metrics['overallAccuracy'] ?? 0.0;
      if (overallAccuracy >= 0.9) {
        insights.add('🎯 Excellent! You\'re maintaining 90%+ accuracy');
      } else if (overallAccuracy >= 0.7) {
        insights.add('👍 Good progress! Keep practicing to improve accuracy');
      } else {
        insights.add('📚 Focus on fundamentals to boost your accuracy');
      }

      // Weak areas insights
      final weakAreas = List<String>.from(metrics['weakAreas'] ?? []);
      if (weakAreas.isNotEmpty) {
        insights
            .add('⚠️ Areas needing attention: ${weakAreas.take(3).join(', ')}');
      }

      // Intervention insights
      final highPriorityInterventions =
          interventions.where((i) => i.priority == 'high').toList();
      if (highPriorityInterventions.isNotEmpty) {
        insights.add(
            '🚨 ${highPriorityInterventions.length} high-priority action(s) pending');
      }

      // Study consistency insights
      final streak = await _getStudyStreak(userId);
      final currentStreak = streak['currentStreak'] ?? 0;
      if (currentStreak >= 7) {
        insights.add('🔥 Amazing! $currentStreak-day study streak');
      } else if (currentStreak >= 3) {
        insights.add('⭐ Great! $currentStreak-day study streak');
      }

      // Learning velocity insights
      final trend = await _getRecentPerformanceTrend(userId);
      final trendDirection = trend['direction'] ?? 'stable';
      if (trendDirection == 'improving') {
        insights.add('📈 Your performance is improving!');
      } else if (trendDirection == 'declining') {
        insights.add('📉 Performance dip detected. Let\'s get back on track!');
      }

      return insights;
    } catch (e) {
      Logger.error('Error getting performance insights: $e');
      return ['Unable to load insights. Please try again.'];
    }
  }

  /// Get predictive burnout risk assessment
  Future<Map<String, dynamic>> getBurnoutRisk(String userId) async {
    try {
      // Get study sessions from last 14 days
      final twoWeeksAgo = DateTime.now().subtract(const Duration(days: 14));
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isGreaterThan: Timestamp.fromDate(twoWeeksAgo))
          .orderBy('createdAt', descending: true)
          .get();

      if (snapshot.docs.isEmpty) {
        return {
          'riskLevel': 'low',
          'score': 0.0,
          'factors': [],
          'recommendations': ['Start studying regularly to track burnout risk'],
        };
      }

      // Calculate burnout factors
      final sessions = snapshot.docs;
      final totalHours = _calculateTotalStudyHours(sessions);
      final dailyAverage = totalHours / 14;
      final performanceScores = _extractPerformanceScores(sessions);
      final avgPerformance = performanceScores.isEmpty
          ? 0.7
          : performanceScores.reduce((a, b) => a + b) /
              performanceScores.length;

      // Burnout risk factors
      final factors = <String>[];
      double riskScore = 0.0;

      // Factor 1: Excessive study hours
      if (dailyAverage > 6) {
        factors.add(
            'Studying ${dailyAverage.toStringAsFixed(1)} hours/day (very high)');
        riskScore += 0.3;
      } else if (dailyAverage > 4) {
        factors.add(
            'Studying ${dailyAverage.toStringAsFixed(1)} hours/day (high)');
        riskScore += 0.15;
      }

      // Factor 2: Declining performance
      if (performanceScores.length >= 5) {
        final recentPerf = performanceScores.take(5).toList();
        final olderPerf = performanceScores.skip(5).take(5).toList();

        if (olderPerf.isNotEmpty) {
          final recentAvg =
              recentPerf.reduce((a, b) => a + b) / recentPerf.length;
          final olderAvg = olderPerf.reduce((a, b) => a + b) / olderPerf.length;

          if (recentAvg < olderAvg - 0.1) {
            factors.add(
                'Performance declining (recent: ${(recentAvg * 100).toStringAsFixed(0)}%, before: ${(olderAvg * 100).toStringAsFixed(0)}%)');
            riskScore += 0.25;
          }
        }
      }

      // Factor 3: Low session performance
      if (avgPerformance < 0.6) {
        factors.add(
            'Low average performance (${(avgPerformance * 100).toStringAsFixed(0)}%)');
        riskScore += 0.2;
      }

      // Factor 4: No breaks/variety
      final uniqueSubjects =
          sessions.map((s) => s.data()['subject']).toSet().length;
      if (uniqueSubjects <= 1 && sessions.length > 10) {
        factors.add('Limited subject variety (only $uniqueSubjects subject)');
        riskScore += 0.15;
      }

      // Factor 5: Late night sessions
      final lateNightSessions = sessions.where((s) {
        final time = (s.data()['createdAt'] as Timestamp).toDate();
        return time.hour >= 22 || time.hour <= 5;
      }).length;

      if (lateNightSessions > sessions.length * 0.3) {
        factors.add('$lateNightSessions late-night sessions (affects rest)');
        riskScore += 0.1;
      }

      // Determine risk level
      String riskLevel;
      if (riskScore >= 0.6) {
        riskLevel = 'high';
      } else if (riskScore >= 0.3) {
        riskLevel = 'moderate';
      } else {
        riskLevel = 'low';
      }

      // Generate recommendations
      final recommendations =
          _generateBurnoutRecommendations(riskLevel, factors);

      return {
        'riskLevel': riskLevel,
        'score': riskScore.clamp(0.0, 1.0),
        'factors': factors,
        'recommendations': recommendations,
        'totalHours': totalHours,
        'dailyAverage': dailyAverage,
        'sessionCount': sessions.length,
      };
    } catch (e) {
      Logger.error('Error calculating burnout risk: $e');
      return {
        'riskLevel': 'unknown',
        'score': 0.0,
        'factors': [],
        'recommendations': ['Unable to calculate burnout risk'],
        'error': e.toString(),
      };
    }
  }

  /// Update analytics after session
  Future<void> _updateAnalytics({
    required String userId,
    required String sessionId,
    required int duration,
    required double performance,
    required String subject,
  }) async {
    // Analytics are automatically tracked by AdvancedAnalyticsService
    // This method serves as integration hook for future enhancements
    Logger.info('Analytics updated for session: $sessionId');
  }

  /// Update performance trends
  Future<void> _updatePerformanceTrends(
    String userId,
    String subject,
    double performanceScore,
  ) async {
    try {
      final trendDoc =
          _firestore.collection('performance_trends').doc('${userId}_$subject');

      final doc = await trendDoc.get();

      if (doc.exists) {
        final data = doc.data()!;
        final scores = List<double>.from(data['recentScores'] ?? []);
        scores.add(performanceScore);

        // Keep last 10 scores
        if (scores.length > 10) {
          scores.removeAt(0);
        }

        await trendDoc.update({
          'recentScores': scores,
          'lastScore': performanceScore,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      } else {
        await trendDoc.set({
          'userId': userId,
          'subject': subject,
          'recentScores': [performanceScore],
          'lastScore': performanceScore,
          'createdAt': FieldValue.serverTimestamp(),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      Logger.error('Error updating performance trends: $e');
    }
  }

  /// Update topic metrics
  Future<void> _updateTopicMetrics({
    required String userId,
    required String topic,
    required double accuracy,
    required int responseTime,
  }) async {
    try {
      final metricDoc = _firestore
          .collection('topic_metrics')
          .doc('${userId}_${topic.replaceAll(' ', '_')}');

      final doc = await metricDoc.get();

      if (doc.exists) {
        final data = doc.data()!;
        final totalReviews = (data['totalReviews'] ?? 0) + 1;
        final correctReviews =
            (data['correctReviews'] ?? 0) + (accuracy == 1.0 ? 1 : 0);
        final avgResponseTime =
            ((data['avgResponseTime'] ?? 0.0) * (totalReviews - 1) +
                    responseTime) /
                totalReviews;

        await metricDoc.update({
          'totalReviews': totalReviews,
          'correctReviews': correctReviews,
          'accuracy': correctReviews / totalReviews,
          'avgResponseTime': avgResponseTime,
          'lastReviewAt': FieldValue.serverTimestamp(),
        });
      } else {
        await metricDoc.set({
          'userId': userId,
          'topic': topic,
          'totalReviews': 1,
          'correctReviews': accuracy == 1.0 ? 1 : 0,
          'accuracy': accuracy,
          'avgResponseTime': responseTime.toDouble(),
          'createdAt': FieldValue.serverTimestamp(),
          'lastReviewAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      Logger.error('Error updating topic metrics: $e');
    }
  }

  /// Update battle statistics
  Future<void> _updateBattleStats({
    required String userId,
    required bool won,
    required int score,
    required String subject,
  }) async {
    try {
      final statsDoc = _firestore.collection('battle_stats').doc(userId);
      final doc = await statsDoc.get();

      if (doc.exists) {
        final data = doc.data()!;
        final totalBattles = (data['totalBattles'] ?? 0) + 1;
        final wins = (data['wins'] ?? 0) + (won ? 1 : 0);

        await statsDoc.update({
          'totalBattles': totalBattles,
          'wins': wins,
          'winRate': wins / totalBattles,
          'lastBattleScore': score,
          'lastBattleAt': FieldValue.serverTimestamp(),
        });
      } else {
        await statsDoc.set({
          'userId': userId,
          'totalBattles': 1,
          'wins': won ? 1 : 0,
          'winRate': won ? 1.0 : 0.0,
          'lastBattleScore': score,
          'createdAt': FieldValue.serverTimestamp(),
          'lastBattleAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      Logger.error('Error updating battle stats: $e');
    }
  }

  /// Check if weekly report should be generated
  Future<void> _checkWeeklyReportGeneration(String userId) async {
    try {
      // Check last report date
      final lastUpdate = _lastUpdateTimes[userId];

      if (lastUpdate == null ||
          DateTime.now().difference(lastUpdate).inDays >= 7) {
        // Generate weekly report
        await _reportsService.generateWeeklyReport(userId: userId);
        _lastUpdateTimes[userId] = DateTime.now();
        Logger.info('Generated weekly report for user: $userId');
      }
    } catch (e) {
      Logger.error('Error checking weekly report generation: $e');
    }
  }

  /// Check topic mastery interventions
  Future<void> _checkTopicMasteryInterventions(
      String userId, String topic) async {
    try {
      final metricDoc = await _firestore
          .collection('topic_metrics')
          .doc('${userId}_${topic.replaceAll(' ', '_')}')
          .get();

      if (!metricDoc.exists) return;

      final data = metricDoc.data()!;
      final accuracy = data['accuracy'] ?? 0.0;
      final totalReviews = data['totalReviews'] ?? 0;

      // Create intervention if mastery achieved
      if (accuracy >= 0.95 && totalReviews >= 10) {
        await _interventionService.checkAndCreateInterventions(userId: userId);
      }
      // Create intervention if struggling
      else if (accuracy < 0.5 && totalReviews >= 5) {
        await _interventionService.checkAndCreateInterventions(userId: userId);
      }
    } catch (e) {
      Logger.error('Error checking topic mastery interventions: $e');
    }
  }

  /// Get recent performance trend
  Future<Map<String, dynamic>> _getRecentPerformanceTrend(String userId) async {
    try {
      final twoWeeksAgo = DateTime.now().subtract(const Duration(days: 14));
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isGreaterThan: Timestamp.fromDate(twoWeeksAgo))
          .orderBy('createdAt', descending: false)
          .get();

      if (snapshot.docs.isEmpty) {
        return {'direction': 'stable', 'change': 0.0, 'dataPoints': 0};
      }

      final scores = snapshot.docs
          .map((d) => (d.data()['performanceScore'] ?? 0.7) as double)
          .toList();

      if (scores.length < 3) {
        return {
          'direction': 'stable',
          'change': 0.0,
          'dataPoints': scores.length
        };
      }

      // Compare first half vs second half
      final midpoint = scores.length ~/ 2;
      final firstHalf = scores.sublist(0, midpoint);
      final secondHalf = scores.sublist(midpoint);

      final firstAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
      final secondAvg = secondHalf.reduce((a, b) => a + b) / secondHalf.length;

      final change = secondAvg - firstAvg;
      String direction;

      if (change > 0.05) {
        direction = 'improving';
      } else if (change < -0.05) {
        direction = 'declining';
      } else {
        direction = 'stable';
      }

      return {
        'direction': direction,
        'change': change,
        'dataPoints': scores.length,
        'recentAverage': secondAvg,
        'previousAverage': firstAvg,
      };
    } catch (e) {
      Logger.error('Error getting performance trend: $e');
      return {'direction': 'stable', 'change': 0.0, 'dataPoints': 0};
    }
  }

  /// Get topic mastery overview
  Future<Map<String, dynamic>> _getTopicMasteryOverview(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('topic_metrics')
          .where('userId', isEqualTo: userId)
          .get();

      if (snapshot.docs.isEmpty) {
        return {'mastered': [], 'learning': [], 'struggling': []};
      }

      final mastered = <String>[];
      final learning = <String>[];
      final struggling = <String>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final topic = data['topic'] ?? 'Unknown';
        final accuracy = data['accuracy'] ?? 0.0;
        final reviews = data['totalReviews'] ?? 0;

        if (accuracy >= 0.9 && reviews >= 10) {
          mastered.add(topic);
        } else if (accuracy < 0.6 && reviews >= 3) {
          struggling.add(topic);
        } else {
          learning.add(topic);
        }
      }

      return {
        'mastered': mastered,
        'learning': learning,
        'struggling': struggling,
        'totalTopics': snapshot.docs.length,
      };
    } catch (e) {
      Logger.error('Error getting topic mastery overview: $e');
      return {'mastered': [], 'learning': [], 'struggling': []};
    }
  }

  /// Get study streak
  Future<Map<String, dynamic>> _getStudyStreak(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(30)
          .get();

      if (snapshot.docs.isEmpty) {
        return {'currentStreak': 0, 'longestStreak': 0};
      }

      // Calculate streaks
      final dates = snapshot.docs
          .map((d) => (d.data()['createdAt'] as Timestamp).toDate())
          .map((d) => DateTime(d.year, d.month, d.day))
          .toSet()
          .toList()
        ..sort((a, b) => b.compareTo(a));

      int currentStreak = 0;
      int longestStreak = 0;
      int tempStreak = 1;

      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);

      // Check current streak
      if (dates.first == todayDate ||
          dates.first == todayDate.subtract(const Duration(days: 1))) {
        currentStreak = 1;

        for (int i = 1; i < dates.length; i++) {
          final diff = dates[i - 1].difference(dates[i]).inDays;
          if (diff == 1) {
            currentStreak++;
          } else {
            break;
          }
        }
      }

      // Calculate longest streak
      for (int i = 1; i < dates.length; i++) {
        final diff = dates[i - 1].difference(dates[i]).inDays;
        if (diff == 1) {
          tempStreak++;
          if (tempStreak > longestStreak) {
            longestStreak = tempStreak;
          }
        } else {
          tempStreak = 1;
        }
      }

      longestStreak =
          longestStreak > currentStreak ? longestStreak : currentStreak;

      return {
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
      };
    } catch (e) {
      Logger.error('Error getting study streak: $e');
      return {'currentStreak': 0, 'longestStreak': 0};
    }
  }

  /// Calculate dashboard insights
  List<Map<String, dynamic>> _calculateDashboardInsights({
    required Map<String, dynamic> metrics,
    required List<Intervention> interventions,
    required Map<String, dynamic> trend,
    required Map<String, dynamic> mastery,
    required Map<String, dynamic> streak,
  }) {
    final insights = <Map<String, dynamic>>[];

    // Performance insight
    final accuracy = metrics['overallAccuracy'] ?? 0.0;
    insights.add({
      'type': 'performance',
      'icon': accuracy >= 0.9
          ? '🎯'
          : accuracy >= 0.7
              ? '👍'
              : '📚',
      'title': 'Overall Performance',
      'value': '${(accuracy * 100).toStringAsFixed(0)}%',
      'sentiment': accuracy >= 0.8
          ? 'positive'
          : accuracy >= 0.6
              ? 'neutral'
              : 'negative',
    });

    // Streak insight
    final currentStreak = streak['currentStreak'] ?? 0;
    if (currentStreak > 0) {
      insights.add({
        'type': 'streak',
        'icon': '🔥',
        'title': 'Study Streak',
        'value': '$currentStreak days',
        'sentiment': currentStreak >= 7 ? 'positive' : 'neutral',
      });
    }

    // Mastery insight
    final masteredCount = (mastery['mastered'] as List).length;
    if (masteredCount > 0) {
      insights.add({
        'type': 'mastery',
        'icon': '⭐',
        'title': 'Topics Mastered',
        'value': '$masteredCount',
        'sentiment': 'positive',
      });
    }

    // Trend insight
    final trendDirection = trend['direction'] ?? 'stable';
    if (trendDirection != 'stable') {
      insights.add({
        'type': 'trend',
        'icon': trendDirection == 'improving' ? '📈' : '📉',
        'title': 'Performance Trend',
        'value':
            trendDirection == 'improving' ? 'Improving' : 'Needs Attention',
        'sentiment': trendDirection == 'improving' ? 'positive' : 'negative',
      });
    }

    // Interventions insight
    final highPriority =
        interventions.where((i) => i.priority == 'high').length;
    if (highPriority > 0) {
      insights.add({
        'type': 'intervention',
        'icon': '⚠️',
        'title': 'Action Items',
        'value': '$highPriority high priority',
        'sentiment': 'warning',
      });
    }

    return insights;
  }

  /// Calculate total study hours from sessions
  double _calculateTotalStudyHours(List<QueryDocumentSnapshot> sessions) {
    double totalMinutes = 0;
    for (final session in sessions) {
      final data = session.data() as Map<String, dynamic>?;
      final duration = data?['duration'] ?? 0;
      totalMinutes += duration;
    }
    return totalMinutes / 60;
  }

  /// Extract performance scores from sessions
  List<double> _extractPerformanceScores(List<QueryDocumentSnapshot> sessions) {
    return sessions.map((s) {
      final data = s.data() as Map<String, dynamic>?;
      return (data?['performanceScore'] ?? 0.7) as double;
    }).toList();
  }

  /// Generate burnout recommendations
  List<String> _generateBurnoutRecommendations(
      String riskLevel, List<String> factors) {
    final recommendations = <String>[];

    if (riskLevel == 'high') {
      recommendations.add('🚨 Take a break! High burnout risk detected');
      recommendations.add('Reduce daily study time to 3-4 hours maximum');
      recommendations.add('Schedule rest days and leisure activities');
      recommendations.add('Focus on sleep quality (7-8 hours per night)');
    } else if (riskLevel == 'moderate') {
      recommendations.add('⚠️ Watch out for burnout signals');
      recommendations.add('Incorporate 10-minute breaks every hour');
      recommendations.add('Vary study subjects to maintain engagement');
      recommendations.add('Consider outdoor study sessions');
    } else {
      recommendations.add('✅ Healthy study balance maintained');
      recommendations.add('Keep up the sustainable pace');
      recommendations.add('Monitor energy levels and adjust as needed');
    }

    return recommendations;
  }
}
