import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/analytics/weak_spot_analysis.dart';
import '../../utils/logger.dart';
import '../../services/analytics_service.dart';

/// AI Analytics Service
/// Enterprise-grade intelligent analytics with Firebase backend integration
/// Features:
/// - Real-time weak spot detection
/// - Study pattern analysis
/// - Performance trend tracking
/// - Predictive insights generation
/// - Comprehensive error handling
/// - Analytics event tracking
class AIAnalyticsService {
  static final AIAnalyticsService _instance = AIAnalyticsService._internal();
  factory AIAnalyticsService() => _instance;
  AIAnalyticsService._internal();

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final _analytics = AnalyticsService();

  /// Get comprehensive analytics dashboard data
  /// Returns weak spots, study patterns, performance trends, and AI insights
  /// Throws Exception if user not authenticated
  Future<Map<String, dynamic>> getDashboardAnalytics() async {
    final startTime = DateTime.now();

    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        Logger.error('User not authenticated for analytics', null, null);
        throw Exception('User not authenticated');
      }

      Logger.info('Loading AI analytics for user: $userId');

      // Load all analytics in parallel for optimal performance
      final results = await Future.wait([
        _getWeakSpots(userId),
        _getStudyPatterns(userId),
        _getPerformanceTrends(userId),
        _getPredictiveInsights(userId),
      ]);

      final loadDuration = DateTime.now().difference(startTime);

      // Track analytics load event
      _analytics.logEvent(
        eventName: 'ai_analytics_loaded',
        parameters: {
          'user_id': userId,
          'load_time_ms': loadDuration.inMilliseconds,
          'weak_spots_count': (results[0] as List).length,
          'has_study_patterns': (results[1] as Map).isNotEmpty,
          'has_performance_trends': (results[2] as Map).isNotEmpty,
          'insights_count': (results[3] as List).length,
        },
      );

      Logger.info('AI analytics loaded in ${loadDuration.inMilliseconds}ms');

      return {
        'weakSpots': results[0],
        'studyPatterns': results[1],
        'performanceTrends': results[2],
        'predictiveInsights': results[3],
        'loadedAt': DateTime.now().toIso8601String(),
        'loadDurationMs': loadDuration.inMilliseconds,
      };
    } catch (e, stackTrace) {
      final loadDuration = DateTime.now().difference(startTime);

      Logger.error(
          'Error getting dashboard analytics', stackTrace.toString(), e);

      // Track analytics error
      _analytics.logEvent(
        eventName: 'ai_analytics_error',
        parameters: {
          'error': e.toString(),
          'load_time_ms': loadDuration.inMilliseconds,
        },
      );

      rethrow;
    }
  }

  /// Get weak spots analysis
  Future<List<WeakSpotAnalysis>> _getWeakSpots(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('weak_spots')
          .orderBy('urgency')
          .orderBy('daysSinceLastReview', descending: true)
          .limit(10)
          .get();

      return snapshot.docs
          .map((doc) => WeakSpotAnalysis.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting weak spots', null, e);
      return [];
    }
  }

  /// Get study patterns
  Future<Map<String, dynamic>> _getStudyPatterns(String userId) async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      // Get study sessions from last 30 days
      final sessionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(thirtyDaysAgo))
          .orderBy('startTime')
          .get();

      // Analyze patterns
      Map<int, int> hourlyDistribution = {}; // Hour -> session count
      Map<String, int> dailyDuration = {}; // Date -> total minutes
      Map<String, int> subjectDistribution = {}; // Subject -> session count
      int totalSessions = sessionsSnapshot.docs.length;
      int totalMinutes = 0;

      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final startTime = (data['startTime'] as Timestamp).toDate();
        final duration = data['duration'] as int? ?? 0;
        final subject = data['subject'] as String? ?? 'Unknown';

        // Hour distribution
        final hour = startTime.hour;
        hourlyDistribution[hour] = (hourlyDistribution[hour] ?? 0) + 1;

        // Daily duration
        final dateKey = '${startTime.year}-${startTime.month}-${startTime.day}';
        dailyDuration[dateKey] = (dailyDuration[dateKey] ?? 0) + duration;

        // Subject distribution
        subjectDistribution[subject] = (subjectDistribution[subject] ?? 0) + 1;

        totalMinutes += duration;
      }

      // Find peak study hours
      int peakHour = 0;
      int maxSessions = 0;
      hourlyDistribution.forEach((hour, sessionCount) {
        if (sessionCount > maxSessions) {
          maxSessions = sessionCount;
          peakHour = hour;
        }
      });

      // Calculate average daily study time
      final activeDays = dailyDuration.length;
      final avgDailyMinutes = activeDays > 0 ? totalMinutes ~/ activeDays : 0;

      // Find most studied subject
      String mostStudiedSubject = 'None';
      int maxSubjectSessions = 0;
      subjectDistribution.forEach((subject, sessionCount) {
        if (sessionCount > maxSubjectSessions) {
          maxSubjectSessions = sessionCount;
          mostStudiedSubject = subject;
        }
      });

      return {
        'totalSessions': totalSessions,
        'totalMinutes': totalMinutes,
        'totalHours': totalMinutes ~/ 60,
        'avgDailyMinutes': avgDailyMinutes,
        'activeDays': activeDays,
        'peakStudyHour': peakHour,
        'peakStudyHourFormatted': _formatHour(peakHour),
        'mostStudiedSubject': mostStudiedSubject,
        'subjectDistribution': subjectDistribution,
        'hourlyDistribution': hourlyDistribution,
        'dailyDuration': dailyDuration,
      };
    } catch (e) {
      Logger.error('Error getting study patterns', null, e);
      return {
        'totalSessions': 0,
        'totalMinutes': 0,
        'totalHours': 0,
        'avgDailyMinutes': 0,
        'activeDays': 0,
        'peakStudyHour': 0,
        'peakStudyHourFormatted': 'N/A',
        'mostStudiedSubject': 'None',
      };
    }
  }

  /// Get performance trends
  Future<Map<String, dynamic>> _getPerformanceTrends(String userId) async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      // Get exam scores from last 30 days
      final scoresSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('exam_scores')
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(thirtyDaysAgo))
          .orderBy('completedAt')
          .get();

      if (scoresSnapshot.docs.isEmpty) {
        return {
          'averageScore': 0.0,
          'highestScore': 0.0,
          'lowestScore': 0.0,
          'totalExams': 0,
          'trend': 'stable',
          'trendPercentage': 0.0,
          'scoresByDate': {},
        };
      }

      List<double> scores = [];
      Map<String, List<double>> scoresByDate = {};

      for (var doc in scoresSnapshot.docs) {
        final data = doc.data();
        final score = (data['score'] as num).toDouble();
        final completedAt = (data['completedAt'] as Timestamp).toDate();
        final dateKey =
            '${completedAt.year}-${completedAt.month}-${completedAt.day}';

        scores.add(score);
        scoresByDate.putIfAbsent(dateKey, () => []).add(score);
      }

      final avgScore = scores.reduce((a, b) => a + b) / scores.length;
      final highestScore = scores.reduce((a, b) => a > b ? a : b);
      final lowestScore = scores.reduce((a, b) => a < b ? a : b);

      // Calculate trend (compare first half vs second half)
      final midpoint = scores.length ~/ 2;
      if (midpoint > 0) {
        final firstHalf = scores.sublist(0, midpoint);
        final secondHalf = scores.sublist(midpoint);

        final firstAvg = firstHalf.reduce((a, b) => a + b) / firstHalf.length;
        final secondAvg =
            secondHalf.reduce((a, b) => a + b) / secondHalf.length;

        final difference = secondAvg - firstAvg;
        final percentChange = (difference / firstAvg) * 100;

        String trend = 'stable';
        if (percentChange > 5) {
          trend = 'improving';
        } else if (percentChange < -5) {
          trend = 'declining';
        }

        return {
          'averageScore': avgScore,
          'highestScore': highestScore,
          'lowestScore': lowestScore,
          'totalExams': scores.length,
          'trend': trend,
          'trendPercentage': percentChange,
          'scoresByDate': scoresByDate,
          'firstHalfAvg': firstAvg,
          'secondHalfAvg': secondAvg,
        };
      }

      return {
        'averageScore': avgScore,
        'highestScore': highestScore,
        'lowestScore': lowestScore,
        'totalExams': scores.length,
        'trend': 'stable',
        'trendPercentage': 0.0,
        'scoresByDate': scoresByDate,
      };
    } catch (e) {
      Logger.error('Error getting performance trends', null, e);
      return {
        'averageScore': 0.0,
        'highestScore': 0.0,
        'lowestScore': 0.0,
        'totalExams': 0,
        'trend': 'stable',
        'trendPercentage': 0.0,
      };
    }
  }

  /// Get predictive insights
  Future<List<Map<String, dynamic>>> _getPredictiveInsights(
      String userId) async {
    try {
      List<Map<String, dynamic>> insights = [];

      // Get user stats
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return insights;

      final userData = userDoc.data()!;
      final currentStreak = userData['currentStreak'] as int? ?? 0;
      final totalStudyMinutes = userData['totalStudyMinutes'] as int? ?? 0;
      final averageScore =
          (userData['averageScore'] as num?)?.toDouble() ?? 0.0;

      // Insight 1: Streak prediction
      if (currentStreak >= 7) {
        insights.add({
          'type': 'positive',
          'title': 'Consistent Learning',
          'description':
              'You have a $currentStreak-day study streak! Keep it up to build lasting habits.',
          'icon': '🔥',
          'priority': 'medium',
        });
      } else if (currentStreak == 0) {
        insights.add({
          'type': 'warning',
          'title': 'Start Your Streak',
          'description':
              'Begin a study streak today! Consistent daily practice leads to better outcomes.',
          'icon': '⏰',
          'priority': 'high',
        });
      }

      // Insight 2: Study time recommendation
      if (totalStudyMinutes < 300) {
        // Less than 5 hours total
        insights.add({
          'type': 'info',
          'title': 'Increase Study Time',
          'description':
              'Try to study for at least 30 minutes daily for optimal learning.',
          'icon': '📚',
          'priority': 'medium',
        });
      }

      // Insight 3: Performance prediction
      if (averageScore >= 90) {
        insights.add({
          'type': 'positive',
          'title': 'Excellent Performance',
          'description':
              'Your 90%+ average shows mastery! Consider challenging yourself with advanced topics.',
          'icon': '🌟',
          'priority': 'low',
        });
      } else if (averageScore < 70) {
        insights.add({
          'type': 'warning',
          'title': 'Room for Improvement',
          'description':
              'Focus on weak areas and consider reviewing fundamentals to boost your scores.',
          'icon': '💪',
          'priority': 'high',
        });
      }

      // Get weak spots count
      final weakSpotsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('weak_spots')
          .where('urgency', whereIn: ['high', 'critical']).get();

      if (weakSpotsSnapshot.docs.length >= 3) {
        insights.add({
          'type': 'warning',
          'title': 'Multiple Weak Spots',
          'description':
              'You have ${weakSpotsSnapshot.docs.length} topics needing attention. Focus on one at a time.',
          'icon': '🎯',
          'priority': 'high',
        });
      }

      return insights;
    } catch (e) {
      Logger.error('Error getting predictive insights', null, e);
      return [];
    }
  }

  /// Format hour to readable string
  String _formatHour(int hour) {
    if (hour == 0) return '12:00 AM';
    if (hour < 12) return '$hour:00 AM';
    if (hour == 12) return '12:00 PM';
    return '${hour - 12}:00 PM';
  }

  /// Update weak spot after quiz attempt with comprehensive tracking
  ///
  /// This method tracks:
  /// - Performance metrics (attempts, scores, mastery)
  /// - Analytics events (weak_spot_updated, weak_spot_created)
  /// - Operation duration for monitoring
  Future<void> updateWeakSpot({
    required String userId,
    required String subject,
    required String topic,
    required bool isCorrect,
    required double scorePercentage,
  }) async {
    final startTime = DateTime.now();

    try {
      Logger.info(
          'Updating weak spot for user: $userId, subject: $subject, topic: $topic');

      final weakSpotRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('weak_spots')
          .doc('$subject-$topic');

      final weakSpotDoc = await weakSpotRef.get();
      final isUpdate = weakSpotDoc.exists;

      if (isUpdate) {
        // Update existing weak spot
        final data = weakSpotDoc.data()!;
        final totalAttempts = (data['totalAttempts'] as int? ?? 0) + 1;
        final correctAttempts =
            (data['correctAttempts'] as int? ?? 0) + (isCorrect ? 1 : 0);
        final incorrectAttempts =
            (data['incorrectAttempts'] as int? ?? 0) + (isCorrect ? 0 : 1);
        final previousAvg = (data['averageScore'] as num?)?.toDouble() ?? 0.0;
        final newAvg = ((previousAvg * (totalAttempts - 1)) + scorePercentage) /
            totalAttempts;
        final masteryLevel = correctAttempts / totalAttempts;
        final previousMastery =
            (data['masteryLevel'] as num?)?.toDouble() ?? 0.0;

        // Determine urgency
        String urgency = 'low';

        if (masteryLevel < 0.4) {
          urgency = 'critical';
        } else if (masteryLevel < 0.6) {
          urgency = 'high';
        } else if (masteryLevel < 0.8) {
          urgency = 'medium';
        }

        await weakSpotRef.update({
          'totalAttempts': totalAttempts,
          'correctAttempts': correctAttempts,
          'incorrectAttempts': incorrectAttempts,
          'averageScore': newAvg,
          'masteryLevel': masteryLevel,
          'lastAttemptDate': FieldValue.serverTimestamp(),
          'daysSinceLastReview': 0,
          'urgency': urgency,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final updateDuration = DateTime.now().difference(startTime);

        // Track weak spot update event
        _analytics.logEvent(
          eventName: 'weak_spot_updated',
          parameters: {
            'user_id': userId,
            'subject': subject,
            'topic': topic,
            'is_correct': isCorrect,
            'score_percentage': scorePercentage.round(),
            'total_attempts': totalAttempts,
            'mastery_level': (masteryLevel * 100).round(),
            'mastery_improvement':
                ((masteryLevel - previousMastery) * 100).round(),
            'urgency': urgency,
            'update_time_ms': updateDuration.inMilliseconds,
          },
        );

        Logger.info(
            'Weak spot updated for $subject - $topic (mastery: ${(masteryLevel * 100).toStringAsFixed(1)}%)');
      } else {
        // Create new weak spot
        await weakSpotRef.set({
          'userId': userId,
          'subject': subject,
          'topic': topic,
          'totalAttempts': 1,
          'correctAttempts': isCorrect ? 1 : 0,
          'incorrectAttempts': isCorrect ? 0 : 1,
          'averageScore': scorePercentage,
          'masteryLevel': isCorrect ? 1.0 : 0.0,
          'firstAttemptDate': FieldValue.serverTimestamp(),
          'lastAttemptDate': FieldValue.serverTimestamp(),
          'daysSinceLastReview': 0,
          'urgency': isCorrect ? 'low' : 'high',
          'commonMistakes': [],
          'recommendations': [],
          'hasDecayed': false,
          'performanceTrend': {},
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final createDuration = DateTime.now().difference(startTime);

        // Track weak spot creation event
        _analytics.logEvent(
          eventName: 'weak_spot_created',
          parameters: {
            'user_id': userId,
            'subject': subject,
            'topic': topic,
            'is_correct': isCorrect,
            'score_percentage': scorePercentage.round(),
            'urgency': isCorrect ? 'low' : 'high',
            'create_time_ms': createDuration.inMilliseconds,
          },
        );

        Logger.info(
            'New weak spot created for $subject - $topic (${isCorrect ? 'correct' : 'incorrect'} on first attempt)');
      }
    } catch (e) {
      final errorDuration = DateTime.now().difference(startTime);

      Logger.error('Error updating weak spot for $subject - $topic', null, e);

      // Track error event
      _analytics.logEvent(
        eventName: 'weak_spot_update_error',
        parameters: {
          'user_id': userId,
          'subject': subject,
          'topic': topic,
          'error': e.toString(),
          'error_time_ms': errorDuration.inMilliseconds,
        },
      );

      rethrow;
    }
  }
}
