import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'advanced_analytics_service.dart';
import 'predictive_analytics_integration_service.dart';
import 'ai_scheduler_integration_service.dart';
import 'xp_integration_service.dart';

/// Unified analytics dashboard integration service
/// Aggregates data from all analytics sources into comprehensive dashboard views
class AnalyticsDashboardIntegrationService {
  factory AnalyticsDashboardIntegrationService() => _instance;
  AnalyticsDashboardIntegrationService._internal();
  static final AnalyticsDashboardIntegrationService _instance =
      AnalyticsDashboardIntegrationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();
  final PredictiveAnalyticsIntegrationService _predictiveService =
      PredictiveAnalyticsIntegrationService();
  final AISchedulerIntegrationService _schedulerService =
      AISchedulerIntegrationService();
  final XPIntegrationService _xpService = XPIntegrationService();

  /// Get complete dashboard data with all metrics
  Future<Map<String, dynamic>> getCompleteDashboard(String userId) async {
    try {
      Logger.info('Loading complete dashboard for user: $userId');

      // Fetch all dashboard components in parallel
      final results = await Future.wait([
        _getOverviewMetrics(userId),
        _predictiveService.getDashboardData(userId),
        _schedulerService.getLearningInsights(userId),
        _getXPProgressData(userId),
        _getRecentActivityFeed(userId),
      ]);

      final overview = results[0] as Map<String, dynamic>;
      final predictive = results[1] as Map<String, dynamic>;
      final scheduler = results[2] as Map<String, dynamic>;
      final xpProgress = results[3] as Map<String, dynamic>;
      final activityFeed = results[4] as List<Map<String, dynamic>>;

      return {
        'overview': overview,
        'predictive': predictive,
        'scheduler': scheduler,
        'xpProgress': xpProgress,
        'activityFeed': activityFeed,
        'timestamp': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      Logger.error('Error loading complete dashboard: $e');
      return {
        'error': e.toString(),
        'overview': {},
        'predictive': {},
        'scheduler': {},
        'xpProgress': {},
        'activityFeed': [],
      };
    }
  }

  /// Get overview metrics card
  Future<Map<String, dynamic>> _getOverviewMetrics(String userId) async {
    try {
      final metrics = await _analyticsService.getDetailedPerformanceMetrics(
        userId: userId,
      );

      // Get today's study time
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);

      final todaySnapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isGreaterThan: Timestamp.fromDate(startOfDay))
          .get();

      final todayMinutes = todaySnapshot.docs.fold<int>(
        0,
        (total, doc) => total + ((doc.data()['duration'] ?? 0) as int),
      );

      // Get this week's study time
      final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
      final startOfWeekDate =
          DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);

      final weekSnapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('createdAt',
              isGreaterThan: Timestamp.fromDate(startOfWeekDate))
          .get();

      final weekMinutes = weekSnapshot.docs.fold<int>(
        0,
        (total, doc) => total + ((doc.data()['duration'] ?? 0) as int),
      );

      return {
        'overallAccuracy': metrics['overallAccuracy'] ?? 0.0,
        'todayStudyMinutes': todayMinutes,
        'weekStudyMinutes': weekMinutes,
        'totalSessions': metrics['totalSessions'] ?? 0,
        'weakAreas': metrics['weakAreas'] ?? [],
        'strongAreas': metrics['strongAreas'] ?? [],
      };
    } catch (e) {
      Logger.error('Error getting overview metrics: $e');
      return {};
    }
  }

  /// Get XP progress data
  Future<Map<String, dynamic>> _getXPProgressData(String userId) async {
    try {
      // Get XP data from XP service
      final totalXP = _xpService.getSessionXP();
      final dailyBreakdown = _xpService.getDailyXPBreakdown();
      final totalBreakdown = _xpService.getTotalXPBreakdown();

      // Calculate level progress
      final currentLevel = _calculateLevel(totalXP);
      final xpForCurrentLevel = _getXPForLevel(currentLevel);
      final xpForNextLevel = _getXPForLevel(currentLevel + 1);
      final xpIntoLevel = totalXP - xpForCurrentLevel;
      final xpNeededForLevel = xpForNextLevel - xpForCurrentLevel;
      final progressToNextLevel = xpNeededForLevel > 0
          ? (xpIntoLevel / xpNeededForLevel).clamp(0.0, 1.0)
          : 0.0;

      return {
        'totalXP': totalXP,
        'currentLevel': currentLevel,
        'progressToNextLevel': progressToNextLevel,
        'xpNeededForNextLevel': xpForNextLevel - totalXP,
        'dailyBreakdown': dailyBreakdown,
        'totalBreakdown': totalBreakdown,
      };
    } catch (e) {
      Logger.error('Error getting XP progress data: $e');
      return {
        'totalXP': 0,
        'currentLevel': 1,
        'progressToNextLevel': 0.0,
        'xpNeededForNextLevel': 100,
        'dailyBreakdown': {},
        'totalBreakdown': {},
      };
    }
  }

  /// Get recent activity feed
  Future<List<Map<String, dynamic>>> _getRecentActivityFeed(
      String userId) async {
    try {
      final activities = <Map<String, dynamic>>[];

      // Get recent XP events
      final xpEvents = await _firestore
          .collection('xp_events')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(10)
          .get();

      for (final doc in xpEvents.docs) {
        final data = doc.data();
        activities.add({
          'type': 'xp',
          'event': data['eventType'] ?? 'unknown',
          'xp': data['xpAwarded'] ?? 0,
          'timestamp': (data['timestamp'] as Timestamp).toDate(),
          'icon': '⭐',
        });
      }

      // Get recent study sessions
      final sessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      for (final doc in sessions.docs) {
        final data = doc.data();
        activities.add({
          'type': 'session',
          'subject': data['subject'] ?? 'Study',
          'duration': data['duration'] ?? 0,
          'performance': data['performanceScore'] ?? 0.0,
          'timestamp': (data['createdAt'] as Timestamp).toDate(),
          'icon': '📚',
        });
      }

      // Sort by timestamp
      activities.sort((a, b) =>
          (b['timestamp'] as DateTime).compareTo(a['timestamp'] as DateTime));

      return activities.take(15).toList();
    } catch (e) {
      Logger.error('Error getting recent activity feed: $e');
      return [];
    }
  }

  /// Get learning analytics summary
  Future<Map<String, dynamic>> getLearningAnalyticsSummary(
      String userId) async {
    try {
      Logger.info('Generating learning analytics summary for user: $userId');

      final results = await Future.wait([
        _analyticsService.getDetailedPerformanceMetrics(userId: userId),
        _getSubjectBreakdown(userId),
        _getTimeDistribution(userId),
        _getPredictedOutcomes(userId),
      ]);

      return {
        'performanceMetrics': results[0],
        'subjectBreakdown': results[1],
        'timeDistribution': results[2],
        'predictedOutcomes': results[3],
      };
    } catch (e) {
      Logger.error('Error generating learning analytics summary: $e');
      return {};
    }
  }

  /// Get subject breakdown
  Future<Map<String, dynamic>> _getSubjectBreakdown(String userId) async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .get();

      final subjectData = <String, Map<String, dynamic>>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final subject = data['subject'] ?? 'Unknown';
        final duration = data['duration'] ?? 0;
        final performance = data['performanceScore'] ?? 0.0;

        if (!subjectData.containsKey(subject)) {
          subjectData[subject] = {
            'totalMinutes': 0,
            'sessionCount': 0,
            'performanceScores': <double>[],
          };
        }

        subjectData[subject]!['totalMinutes'] += duration;
        subjectData[subject]!['sessionCount'] += 1;
        (subjectData[subject]!['performanceScores'] as List<double>)
            .add(performance);
      }

      // Calculate averages
      final breakdown = <String, dynamic>{};
      for (final entry in subjectData.entries) {
        final scores = entry.value['performanceScores'] as List<double>;
        final avgPerformance = scores.isEmpty
            ? 0.0
            : scores.reduce((a, b) => a + b) / scores.length;

        breakdown[entry.key] = {
          'totalMinutes': entry.value['totalMinutes'],
          'sessionCount': entry.value['sessionCount'],
          'averagePerformance': avgPerformance,
        };
      }

      return breakdown;
    } catch (e) {
      Logger.error('Error getting subject breakdown: $e');
      return {};
    }
  }

  /// Get time distribution
  Future<Map<String, dynamic>> _getTimeDistribution(String userId) async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .get();

      final hourlyDistribution = <int, int>{};
      final dailyDistribution = <String, int>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
        final duration = data['duration'] ?? 0;

        if (createdAt != null) {
          // Hour distribution
          final hour = createdAt.hour;
          hourlyDistribution[hour] =
              ((hourlyDistribution[hour] ?? 0) + duration) as int;

          // Day of week distribution
          final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
          final dayName = days[createdAt.weekday - 1];
          dailyDistribution[dayName] =
              ((dailyDistribution[dayName] ?? 0) + duration) as int;
        }
      }

      return {
        'hourlyDistribution': hourlyDistribution,
        'dailyDistribution': dailyDistribution,
      };
    } catch (e) {
      Logger.error('Error getting time distribution: $e');
      return {
        'hourlyDistribution': {},
        'dailyDistribution': {},
      };
    }
  }

  /// Get predicted outcomes
  Future<Map<String, dynamic>> _getPredictedOutcomes(String userId) async {
    try {
      final metrics = await _analyticsService.getDetailedPerformanceMetrics(
        userId: userId,
      );

      final accuracy = metrics['overallAccuracy'] ?? 0.0;
      final burnoutRisk = await _predictiveService.getBurnoutRisk(userId);

      // Simple prediction based on current performance
      String examPrediction;
      if (accuracy >= 0.9) {
        examPrediction = 'Excellent - On track for top scores';
      } else if (accuracy >= 0.75) {
        examPrediction = 'Good - Likely to pass with good grades';
      } else if (accuracy >= 0.6) {
        examPrediction = 'Fair - Additional practice recommended';
      } else {
        examPrediction = 'At risk - Intensive review needed';
      }

      return {
        'examPrediction': examPrediction,
        'burnoutRisk': burnoutRisk['riskLevel'],
        'confidenceLevel': _calculateConfidenceLevel(accuracy),
      };
    } catch (e) {
      Logger.error('Error getting predicted outcomes: $e');
      return {
        'examPrediction': 'Insufficient data',
        'burnoutRisk': 'unknown',
        'confidenceLevel': 'low',
      };
    }
  }

  /// Calculate user level from XP
  int _calculateLevel(int xp) {
    // Level formula: sqrt(XP / 100)
    return (xp / 100).floor() + 1;
  }

  /// Get XP required for level
  int _getXPForLevel(int level) {
    // Inverse formula: (level - 1)^2 * 100
    return ((level - 1) * (level - 1) * 100);
  }

  /// Calculate confidence level
  String _calculateConfidenceLevel(double accuracy) {
    if (accuracy >= 0.85) {
      return 'high';
    } else if (accuracy >= 0.7) {
      return 'medium';
    } else {
      return 'low';
    }
  }

  /// Get performance insights for specific subject
  Future<Map<String, dynamic>> getSubjectInsights({
    required String userId,
    required String subject,
  }) async {
    try {
      Logger.info('Getting insights for subject: $subject');

      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('subject', isEqualTo: subject)
          .where('createdAt', isGreaterThan: Timestamp.fromDate(thirtyDaysAgo))
          .orderBy('createdAt', descending: false)
          .get();

      if (snapshot.docs.isEmpty) {
        return {
          'hasData': false,
          'message': 'No recent data for $subject',
        };
      }

      final sessions = snapshot.docs;
      final totalMinutes = sessions.fold<int>(
        0,
        (total, doc) => total + ((doc.data()['duration'] ?? 0) as int),
      );

      final performances = sessions
          .map((doc) => (doc.data()['performanceScore'] ?? 0.0) as double)
          .toList();

      final avgPerformance =
          performances.reduce((a, b) => a + b) / performances.length;

      // Calculate trend
      final midpoint = performances.length ~/ 2;
      final firstHalf = performances.sublist(0, midpoint);
      final secondHalf = performances.sublist(midpoint);

      final firstAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
      final secondAvg = secondHalf.reduce((a, b) => a + b) / secondHalf.length;

      String trend;
      if (secondAvg > firstAvg + 0.05) {
        trend = 'improving';
      } else if (secondAvg < firstAvg - 0.05) {
        trend = 'declining';
      } else {
        trend = 'stable';
      }

      // Generate recommendations
      final recommendations = <String>[];

      if (avgPerformance < 0.7) {
        recommendations
            .add('Focus on fundamentals - consider reviewing basics');
        recommendations.add('Increase practice frequency for this subject');
      } else if (avgPerformance >= 0.9) {
        recommendations.add('Excellent performance! Consider advanced topics');
        recommendations.add('Help others to reinforce your understanding');
      }

      if (trend == 'declining') {
        recommendations.add('Performance declining - review recent mistakes');
        recommendations.add('Take a short break to avoid burnout');
      }

      if (totalMinutes < 180) {
        recommendations.add('Increase study time for better mastery');
      }

      return {
        'hasData': true,
        'subject': subject,
        'totalSessions': sessions.length,
        'totalMinutes': totalMinutes,
        'averagePerformance': avgPerformance,
        'trend': trend,
        'trendChange': secondAvg - firstAvg,
        'recommendations': recommendations,
      };
    } catch (e) {
      Logger.error('Error getting subject insights: $e');
      return {
        'hasData': false,
        'error': e.toString(),
      };
    }
  }

  /// Get weekly progress summary
  Future<Map<String, dynamic>> getWeeklyProgressSummary(String userId) async {
    try {
      final now = DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final startDate =
          DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);

      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isGreaterThan: Timestamp.fromDate(startDate))
          .orderBy('createdAt', descending: false)
          .get();

      final dailyProgress = <String, Map<String, dynamic>>{};
      final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

      for (final day in days) {
        dailyProgress[day] = {
          'minutes': 0,
          'sessions': 0,
          'averagePerformance': 0.0,
        };
      }

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final createdAt = (data['createdAt'] as Timestamp).toDate();
        final dayName = days[createdAt.weekday - 1];
        final duration = data['duration'] ?? 0;
        final performance = data['performanceScore'] ?? 0.0;

        dailyProgress[dayName]!['minutes'] += duration;
        dailyProgress[dayName]!['sessions'] += 1;

        final currentAvg =
            dailyProgress[dayName]!['averagePerformance'] as double;
        final currentCount = dailyProgress[dayName]!['sessions'] as int;
        dailyProgress[dayName]!['averagePerformance'] =
            ((currentAvg * (currentCount - 1)) + performance) / currentCount;
      }

      final totalMinutes = dailyProgress.values.fold<int>(
        0,
        (total, day) => total + (day['minutes'] as int),
      );

      final totalSessions = snapshot.docs.length;

      final avgPerformance = snapshot.docs.isEmpty
          ? 0.0
          : snapshot.docs
                  .map((d) => (d.data()['performanceScore'] ?? 0.0) as double)
                  .reduce((a, b) => a + b) /
              snapshot.docs.length;

      return {
        'dailyProgress': dailyProgress,
        'totalMinutes': totalMinutes,
        'totalSessions': totalSessions,
        'averagePerformance': avgPerformance,
        'daysStudied':
            dailyProgress.values.where((d) => d['sessions'] > 0).length,
      };
    } catch (e) {
      Logger.error('Error getting weekly progress summary: $e');
      return {};
    }
  }
}
