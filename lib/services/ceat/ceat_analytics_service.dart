import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/ceat/emotional_state.dart';
import '../../models/ceat/pedagogy_style.dart';

/// Analytics service for tracking CEAT system effectiveness
class CEATAnalyticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Track intervention effectiveness
  Future<void> trackIntervention({
    required String userId,
    required String sessionId,
    required String interventionType,
    required Map<String, dynamic> beforeState,
    required Map<String, dynamic> afterState,
    required bool wasSuccessful,
    Duration? responseTime,
  }) async {
    try {
      await _firestore.collection('ceat_interventions').add({
        'userId': userId,
        'sessionId': sessionId,
        'interventionType': interventionType,
        'beforeState': beforeState,
        'afterState': afterState,
        'wasSuccessful': wasSuccessful,
        'responseTime': responseTime?.inMilliseconds,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error tracking intervention: $e');
    }
  }

  /// Track pedagogy adaptation outcome
  Future<void> trackPedagogyAdaptation({
    required String userId,
    required String sessionId,
    required PedagogyStyle beforeStyle,
    required PedagogyStyle afterStyle,
    required double performanceChange,
    required double engagementChange,
  }) async {
    try {
      await _firestore.collection('pedagogy_effectiveness').add({
        'userId': userId,
        'sessionId': sessionId,
        'beforeComplexity': beforeStyle.complexity.name,
        'afterComplexity': afterStyle.complexity.name,
        'beforeTone': beforeStyle.tone.name,
        'afterTone': afterStyle.tone.name,
        'beforeApproach': beforeStyle.approach.name,
        'afterApproach': afterStyle.approach.name,
        'performanceChange': performanceChange,
        'engagementChange': engagementChange,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error tracking pedagogy adaptation: $e');
    }
  }

  /// Track emotion-based intervention
  Future<void> trackEmotionalIntervention({
    required String userId,
    required String sessionId,
    required EmotionType beforeEmotion,
    required EmotionType afterEmotion,
    required RecommendedAction action,
    required bool improved,
    Duration? timeTaken,
  }) async {
    try {
      await _firestore.collection('emotional_interventions').add({
        'userId': userId,
        'sessionId': sessionId,
        'beforeEmotion': beforeEmotion.name,
        'afterEmotion': afterEmotion.name,
        'action': action.name,
        'improved': improved,
        'timeTaken': timeTaken?.inMinutes,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error tracking emotional intervention: $e');
    }
  }

  /// Get overall system effectiveness metrics
  Future<Map<String, dynamic>> getSystemEffectiveness({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start =
          startDate ?? DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now();

      // Get intervention success rate
      final interventionsSnapshot = await _firestore
          .collection('ceat_interventions')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
          .get();

      final totalInterventions = interventionsSnapshot.docs.length;
      final successfulInterventions = interventionsSnapshot.docs
          .where((doc) => doc.data()['wasSuccessful'] == true)
          .length;

      final successRate = totalInterventions > 0
          ? successfulInterventions / totalInterventions
          : 0.0;

      // Get average performance improvement
      final pedagogySnapshot = await _firestore
          .collection('pedagogy_effectiveness')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
          .get();

      double totalPerformanceChange = 0;
      double totalEngagementChange = 0;
      for (final doc in pedagogySnapshot.docs) {
        totalPerformanceChange +=
            (doc.data()['performanceChange'] as num).toDouble();
        totalEngagementChange +=
            (doc.data()['engagementChange'] as num).toDouble();
      }

      final avgPerformanceChange = pedagogySnapshot.docs.isNotEmpty
          ? totalPerformanceChange / pedagogySnapshot.docs.length
          : 0.0;
      final avgEngagementChange = pedagogySnapshot.docs.isNotEmpty
          ? totalEngagementChange / pedagogySnapshot.docs.length
          : 0.0;

      // Get emotional improvement rate
      final emotionalSnapshot = await _firestore
          .collection('emotional_interventions')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
          .get();

      final totalEmotionalInterventions = emotionalSnapshot.docs.length;
      final improvedEmotions = emotionalSnapshot.docs
          .where((doc) => doc.data()['improved'] == true)
          .length;

      final emotionalImprovement = totalEmotionalInterventions > 0
          ? improvedEmotions / totalEmotionalInterventions
          : 0.0;

      return {
        'interventionSuccessRate': successRate,
        'totalInterventions': totalInterventions,
        'avgPerformanceChange': avgPerformanceChange,
        'avgEngagementChange': avgEngagementChange,
        'emotionalImprovementRate': emotionalImprovement,
        'totalEmotionalInterventions': totalEmotionalInterventions,
        'dateRange': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        },
      };
    } catch (e) {
      print('Error getting system effectiveness: $e');
      return {};
    }
  }

  /// Get A/B testing results for pedagogy strategies
  Future<Map<String, dynamic>> getABTestResults({
    required String userId,
    required String testName,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start =
          startDate ?? DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now();

      final snapshot = await _firestore
          .collection('ab_tests')
          .where('userId', isEqualTo: userId)
          .where('testName', isEqualTo: testName)
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(end))
          .get();

      // Group by variant
      final Map<String, List<Map<String, dynamic>>> variantGroups = {};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final variant = data['variant'] as String;
        if (!variantGroups.containsKey(variant)) {
          variantGroups[variant] = [];
        }
        variantGroups[variant]!.add(data);
      }

      // Calculate metrics for each variant
      final Map<String, Map<String, dynamic>> results = {};
      for (final entry in variantGroups.entries) {
        final variant = entry.key;
        final data = entry.value;

        double totalPerformance = 0;
        double totalEngagement = 0;
        int successCount = 0;

        for (final item in data) {
          totalPerformance += (item['performance'] as num?)?.toDouble() ?? 0;
          totalEngagement += (item['engagement'] as num?)?.toDouble() ?? 0;
          if (item['success'] == true) successCount++;
        }

        results[variant] = {
          'sampleSize': data.length,
          'avgPerformance':
              data.isNotEmpty ? totalPerformance / data.length : 0,
          'avgEngagement': data.isNotEmpty ? totalEngagement / data.length : 0,
          'successRate': data.isNotEmpty ? successCount / data.length : 0,
        };
      }

      return {
        'testName': testName,
        'variants': results,
        'totalSamples': snapshot.docs.length,
        'dateRange': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        },
      };
    } catch (e) {
      print('Error getting A/B test results: $e');
      return {};
    }
  }

  /// Track long-term learning outcomes
  Future<void> trackLearningOutcome({
    required String userId,
    required String conceptId,
    required double initialMastery,
    required double currentMastery,
    required int daysToMaster,
    required int totalExposures,
    required List<String> interventionsUsed,
  }) async {
    try {
      await _firestore.collection('learning_outcomes').add({
        'userId': userId,
        'conceptId': conceptId,
        'initialMastery': initialMastery,
        'currentMastery': currentMastery,
        'masteryGain': currentMastery - initialMastery,
        'daysToMaster': daysToMaster,
        'totalExposures': totalExposures,
        'interventionsUsed': interventionsUsed,
        'efficiency': (currentMastery - initialMastery) / totalExposures,
        'timestamp': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error tracking learning outcome: $e');
    }
  }

  /// Get retention analysis
  Future<Map<String, dynamic>> getRetentionAnalysis({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start =
          startDate ?? DateTime.now().subtract(const Duration(days: 90));
      final end = endDate ?? DateTime.now();

      final snapshot = await _firestore
          .collection('memory_graph')
          .where('userId', isEqualTo: userId)
          .where('lastReview',
              isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('lastReview', isLessThanOrEqualTo: Timestamp.fromDate(end))
          .get();

      int totalConcepts = 0;
      int masteredConcepts = 0;
      int reviewedOnTime = 0;
      int reviewedLate = 0;
      double totalRetention = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        totalConcepts++;

        final mastery = (data['currentMastery'] as num).toDouble();
        if (mastery >= 0.9) masteredConcepts++;

        final nextReview = (data['nextReviewDate'] as Timestamp).toDate();
        final lastReview = (data['lastReview'] as Timestamp).toDate();
        if (lastReview.isBefore(nextReview) ||
            lastReview.isAtSameMomentAs(nextReview)) {
          reviewedOnTime++;
        } else {
          reviewedLate++;
        }

        totalRetention += mastery;
      }

      final avgRetention =
          totalConcepts > 0 ? totalRetention / totalConcepts : 0.0;
      final masteryRate =
          totalConcepts > 0 ? masteredConcepts / totalConcepts : 0.0;
      final timelinessRate =
          totalConcepts > 0 ? reviewedOnTime / totalConcepts : 0.0;

      return {
        'totalConcepts': totalConcepts,
        'masteredConcepts': masteredConcepts,
        'avgRetention': avgRetention,
        'masteryRate': masteryRate,
        'reviewedOnTime': reviewedOnTime,
        'reviewedLate': reviewedLate,
        'timelinessRate': timelinessRate,
        'dateRange': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        },
      };
    } catch (e) {
      print('Error getting retention analysis: $e');
      return {};
    }
  }

  /// Get motivation trends over time
  Future<Map<String, dynamic>> getMotivationTrends({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start =
          startDate ?? DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now();

      final snapshot = await _firestore
          .collection('motivation_profiles')
          .where('userId', isEqualTo: userId)
          .where('lastUpdated',
              isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('lastUpdated', isLessThanOrEqualTo: Timestamp.fromDate(end))
          .orderBy('lastUpdated', descending: false)
          .get();

      final List<Map<String, dynamic>> dataPoints = [];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        dataPoints.add({
          'timestamp':
              (data['lastUpdated'] as Timestamp).toDate().toIso8601String(),
          'primaryMotivation': data['primaryMotivation'],
          'totalSessions': data['totalSessions'],
          'totalAchievements': data['totalAchievements'],
          'avgSessionDuration': data['averageSessionDuration'],
        });
      }

      // Calculate trends
      final hasIncreasingEngagement = dataPoints.length > 1 &&
          (dataPoints.last['totalSessions'] ?? 0) >
              (dataPoints.first['totalSessions'] ?? 0);

      final avgSessionDuration = dataPoints.isNotEmpty
          ? dataPoints.fold<double>(
                  0,
                  (total, item) =>
                      total +
                      ((item['avgSessionDuration'] as num?)?.toDouble() ?? 0)) /
              dataPoints.length
          : 0.0;

      return {
        'dataPoints': dataPoints,
        'totalDataPoints': dataPoints.length,
        'hasIncreasingEngagement': hasIncreasingEngagement,
        'avgSessionDuration': avgSessionDuration,
        'dateRange': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        },
      };
    } catch (e) {
      print('Error getting motivation trends: $e');
      return {};
    }
  }

  /// Generate comprehensive analytics report
  Future<Map<String, dynamic>> generateReport({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final effectiveness = await getSystemEffectiveness(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      final retention = await getRetentionAnalysis(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      final motivation = await getMotivationTrends(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      return {
        'userId': userId,
        'generatedAt': DateTime.now().toIso8601String(),
        'effectiveness': effectiveness,
        'retention': retention,
        'motivation': motivation,
        'summary': {
          'overallScore':
              _calculateOverallScore(effectiveness, retention, motivation),
          'strengths': _identifyStrengths(effectiveness, retention, motivation),
          'improvements':
              _identifyImprovements(effectiveness, retention, motivation),
        },
      };
    } catch (e) {
      print('Error generating report: $e');
      return {};
    }
  }

  /// Calculate overall CEAT effectiveness score (0-100)
  double _calculateOverallScore(
    Map<String, dynamic> effectiveness,
    Map<String, dynamic> retention,
    Map<String, dynamic> motivation,
  ) {
    double score = 0;
    int components = 0;

    // Effectiveness score (33.3%)
    if (effectiveness['interventionSuccessRate'] != null) {
      score += (effectiveness['interventionSuccessRate'] as double) * 33.3;
      components++;
    }

    // Retention score (33.3%)
    if (retention['masteryRate'] != null) {
      score += (retention['masteryRate'] as double) * 33.3;
      components++;
    }

    // Motivation score (33.3%)
    if (motivation['hasIncreasingEngagement'] != null) {
      score += (motivation['hasIncreasingEngagement'] as bool ? 33.3 : 16.65);
      components++;
    }

    return components > 0 ? score : 0;
  }

  /// Identify system strengths
  List<String> _identifyStrengths(
    Map<String, dynamic> effectiveness,
    Map<String, dynamic> retention,
    Map<String, dynamic> motivation,
  ) {
    final strengths = <String>[];

    if ((effectiveness['interventionSuccessRate'] as double? ?? 0) > 0.7) {
      strengths.add('High intervention success rate');
    }

    if ((effectiveness['emotionalImprovementRate'] as double? ?? 0) > 0.6) {
      strengths.add('Effective emotional support');
    }

    if ((retention['masteryRate'] as double? ?? 0) > 0.5) {
      strengths.add('Strong concept mastery');
    }

    if ((retention['timelinessRate'] as double? ?? 0) > 0.7) {
      strengths.add('Consistent review schedule');
    }

    if (motivation['hasIncreasingEngagement'] == true) {
      strengths.add('Growing learner engagement');
    }

    return strengths;
  }

  /// Identify areas for improvement
  List<String> _identifyImprovements(
    Map<String, dynamic> effectiveness,
    Map<String, dynamic> retention,
    Map<String, dynamic> motivation,
  ) {
    final improvements = <String>[];

    if ((effectiveness['interventionSuccessRate'] as double? ?? 0) < 0.5) {
      improvements.add('Improve intervention strategies');
    }

    if ((effectiveness['avgPerformanceChange'] as double? ?? 0) < 0.1) {
      improvements.add('Enhance pedagogy adaptations');
    }

    if ((retention['masteryRate'] as double? ?? 0) < 0.4) {
      improvements.add('Focus on concept mastery');
    }

    if ((retention['timelinessRate'] as double? ?? 0) < 0.5) {
      improvements.add('Encourage timely reviews');
    }

    if ((motivation['avgSessionDuration'] as double? ?? 0) < 15) {
      improvements.add('Increase session engagement');
    }

    return improvements;
  }

  /// Export analytics data for research
  Future<Map<String, dynamic>> exportDataForResearch({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    bool anonymize = true,
  }) async {
    try {
      final report = await generateReport(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      if (anonymize) {
        // Remove personally identifiable information
        report['userId'] = 'anonymized_${userId.hashCode}';
      }

      return {
        'exportedAt': DateTime.now().toIso8601String(),
        'dataVersion': '1.0',
        'anonymized': anonymize,
        'data': report,
      };
    } catch (e) {
      print('Error exporting data: $e');
      return {};
    }
  }
}
