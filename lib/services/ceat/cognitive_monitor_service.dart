import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/ceat/cognitive_metrics.dart';
import '../../models/ceat/emotional_state.dart';

/// Service for monitoring cognitive load and mental fatigue
class CognitiveMonitorService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Monitor cognitive load through interaction patterns
  Future<CognitiveMetrics> monitorCognitiveLoad({
    required String userId,
    required String sessionId,
  }) async {
    try {
      // Gather session data
      final sessionDoc =
          await _firestore.collection('study_sessions').doc(sessionId).get();

      if (!sessionDoc.exists) {
        return _defaultCognitiveMetrics();
      }

      final data = sessionDoc.data()!;
      final startTime = (data['startTime'] as Timestamp).toDate();
      final now = DateTime.now();
      final duration = now.difference(startTime);

      // Get responses
      final responses =
          List<Map<String, dynamic>>.from(data['responses'] ?? []);

      if (responses.isEmpty) {
        return _defaultCognitiveMetrics();
      }

      // Calculate metrics
      final responseTimeTrend = _calculateResponseTimeTrend(responses);
      final accuracyTrend = _calculateAccuracyTrend(responses);
      final interactionGaps = _detectInteractionGaps(responses);

      // Determine cognitive load using multi-factor algorithm
      final result = _assessCognitiveLoad(
        duration: duration,
        responseTimeTrend: responseTimeTrend,
        accuracyTrend: accuracyTrend,
        interactionGaps: interactionGaps,
      );

      final metrics = CognitiveMetrics(
        load: result.load,
        fatigueScore: result.fatigueScore,
        sessionDuration: duration,
        attentionSpanRemaining:
            _estimateRemainingAttention(result.fatigueScore),
        indicators: result.indicators,
        recommendation: result.recommendation,
        timestamp: now,
        responseTimeTrend: responseTimeTrend,
        accuracyTrend: accuracyTrend,
        interactionGaps: interactionGaps,
      );

      // Log to Firestore
      await _logCognitiveMetrics(userId, sessionId, metrics);

      return metrics;
    } catch (e) {
      print('Error monitoring cognitive load: $e');
      return _defaultCognitiveMetrics();
    }
  }

  /// Calculate response time trend
  ResponseTimeTrend _calculateResponseTimeTrend(
      List<Map<String, dynamic>> responses) {
    if (responses.length < 5) {
      return const ResponseTimeTrend(
        averageMs: 0,
        trend: 'stable',
        changePercent: 0,
      );
    }

    // Split into first half and second half
    final midpoint = responses.length ~/ 2;
    final firstHalf = responses.sublist(0, midpoint);
    final secondHalf = responses.sublist(midpoint);

    // Calculate average response times
    final firstAvg = _averageResponseTime(firstHalf);
    final secondAvg = _averageResponseTime(secondHalf);

    // Determine trend
    String trend;
    double changePercent = 0;

    if (firstAvg > 0) {
      changePercent = ((secondAvg - firstAvg) / firstAvg * 100);

      if (changePercent > 30) {
        trend = 'increasing'; // Slowing down = fatigue
      } else if (changePercent < -30) {
        trend = 'decreasing'; // Speeding up
      } else {
        trend = 'stable';
      }
    } else {
      trend = 'stable';
    }

    return ResponseTimeTrend(
      averageMs: secondAvg,
      trend: trend,
      changePercent: changePercent.abs(),
    );
  }

  /// Calculate average response time from responses
  double _averageResponseTime(List<Map<String, dynamic>> responses) {
    if (responses.isEmpty) return 0;

    final times = responses
        .map((r) => (r['responseTime'] as num?)?.toDouble() ?? 0)
        .where((t) => t > 0)
        .toList();

    if (times.isEmpty) return 0;

    return times.reduce((a, b) => a + b) / times.length;
  }

  /// Calculate accuracy trend
  String _calculateAccuracyTrend(List<Map<String, dynamic>> responses) {
    if (responses.length < 5) return 'stable';

    final midpoint = responses.length ~/ 2;
    final firstHalf = responses.sublist(0, midpoint);
    final secondHalf = responses.sublist(midpoint);

    final firstAcc = _calculateAccuracy(firstHalf);
    final secondAcc = _calculateAccuracy(secondHalf);

    // Significant change threshold: 20%
    if (secondAcc < firstAcc - 0.2) return 'declining';
    if (secondAcc > firstAcc + 0.2) return 'improving';
    return 'stable';
  }

  /// Calculate accuracy from responses
  double _calculateAccuracy(List<Map<String, dynamic>> responses) {
    if (responses.isEmpty) return 0;

    final correct = responses.where((r) => r['correct'] == true).length;
    return correct / responses.length;
  }

  /// Detect attention gaps (long pauses between interactions)
  int _detectInteractionGaps(List<Map<String, dynamic>> responses) {
    if (responses.length < 2) return 0;

    int gaps = 0;

    for (int i = 1; i < responses.length; i++) {
      final prevTime = _getTimestamp(responses[i - 1]);
      final currTime = _getTimestamp(responses[i]);

      if (prevTime != null && currTime != null) {
        final gap = currTime.difference(prevTime);

        // Gap > 2 minutes = attention wandering
        if (gap.inSeconds > 120) {
          gaps++;
        }
      }
    }

    return gaps;
  }

  /// Get timestamp from response
  DateTime? _getTimestamp(Map<String, dynamic> response) {
    try {
      final timestamp = response['timestamp'];
      if (timestamp is Timestamp) {
        return timestamp.toDate();
      } else if (timestamp is String) {
        return DateTime.parse(timestamp);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Assess cognitive load using multi-factor algorithm
  _CognitiveAssessment _assessCognitiveLoad({
    required Duration duration,
    required ResponseTimeTrend responseTimeTrend,
    required String accuracyTrend,
    required int interactionGaps,
  }) {
    double fatigueScore = 0.0;
    final indicators = <String>[];

    // Factor 1: Session duration (Research: Attention span = 20-45 min)
    final minutes = duration.inMinutes;
    if (minutes > 60) {
      fatigueScore += 0.4;
      indicators.add('Long session: $minutes minutes');
    } else if (minutes > 45) {
      fatigueScore += 0.3;
      indicators.add('Extended session: $minutes minutes');
    } else if (minutes > 30) {
      fatigueScore += 0.1;
    }

    // Factor 2: Response time increase (Slowing down = mental fatigue)
    if (responseTimeTrend.trend == 'increasing') {
      fatigueScore += 0.25;
      indicators.add(
          'Response time increasing: ${responseTimeTrend.changePercent.toStringAsFixed(0)}%');
    }

    // Factor 3: Accuracy decline (Performance degradation)
    if (accuracyTrend == 'declining') {
      fatigueScore += 0.25;
      indicators.add('Accuracy declining over session');
    }

    // Factor 4: Interaction gaps (Attention wandering)
    if (interactionGaps > 5) {
      fatigueScore += 0.3;
      indicators.add('Many attention gaps: $interactionGaps');
    } else if (interactionGaps > 3) {
      fatigueScore += 0.2;
      indicators.add('Some attention gaps: $interactionGaps');
    } else if (interactionGaps > 1) {
      fatigueScore += 0.1;
    }

    // Cap at 1.0
    fatigueScore = fatigueScore.clamp(0.0, 1.0);

    // Determine cognitive load level
    CognitiveLoad load;
    String recommendation;

    if (fatigueScore >= 0.7) {
      // HIGH load - Critical intervention needed
      load = CognitiveLoad.high;
      if (minutes > 60) {
        recommendation =
            'Take a 15-20 minute break. Your brain needs rest to consolidate learning.';
      } else {
        recommendation =
            'Switch to easier review material or take a short 5-minute break.';
      }
    } else if (fatigueScore >= 0.4) {
      // MEDIUM load - Optimal zone or approaching fatigue
      load = CognitiveLoad.medium;
      if (accuracyTrend == 'improving') {
        recommendation =
            'You\'re in the optimal learning zone (flow state). Keep going!';
      } else {
        recommendation =
            'You\'re doing well. Consider a quick 2-minute stretch soon.';
      }
    } else {
      // LOW load - Can handle more challenge
      load = CognitiveLoad.low;
      recommendation =
          'Your cognitive capacity is strong. You can handle more challenging material.';
    }

    if (indicators.isEmpty) {
      indicators.add('Normal cognitive load patterns');
    }

    return _CognitiveAssessment(
      load: load,
      fatigueScore: fatigueScore,
      indicators: indicators,
      recommendation: recommendation,
    );
  }

  /// Estimate remaining attention span based on fatigue
  Duration _estimateRemainingAttention(double fatigueScore) {
    // Research-based: Average focused attention span = 20-45 minutes
    // Adjust based on current fatigue level

    const baseMinutes = 30; // Average baseline
    final remaining = (baseMinutes * (1 - fatigueScore)).round();

    // Clamp between 5 and 45 minutes
    return Duration(minutes: remaining.clamp(5, 45));
  }

  /// Get cognitive load history for user
  Future<List<CognitiveMetrics>> getCognitiveHistory({
    required String userId,
    int limit = 10,
  }) async {
    try {
      final query = await _firestore
          .collection('cognitive_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return query.docs
          .map((doc) => CognitiveMetrics.fromMap(doc.data()))
          .toList();
    } catch (e) {
      print('Error getting cognitive history: $e');
      return [];
    }
  }

  /// Analyze cognitive patterns over time
  Future<CognitivePattern> analyzeCognitivePatterns(String userId) async {
    try {
      final history = await getCognitiveHistory(userId: userId, limit: 20);

      if (history.isEmpty) {
        return CognitivePattern.empty();
      }

      // Calculate averages
      final avgFatigue =
          history.map((m) => m.fatigueScore).reduce((a, b) => a + b) /
              history.length;

      final avgDuration = history
              .map((m) => m.sessionDuration.inMinutes)
              .reduce((a, b) => a + b) /
          history.length;

      // Count load distribution
      final loadCounts = <CognitiveLoad, int>{};
      for (final metric in history) {
        loadCounts[metric.load] = (loadCounts[metric.load] ?? 0) + 1;
      }

      // Find optimal session length (when fatigue < 0.5)
      final goodSessions = history.where((m) => m.fatigueScore < 0.5);
      final optimalDuration = goodSessions.isEmpty
          ? 30
          : (goodSessions
                      .map((m) => m.sessionDuration.inMinutes)
                      .reduce((a, b) => a + b) /
                  goodSessions.length)
              .round();

      return CognitivePattern(
        averageFatigueScore: avgFatigue,
        averageSessionDuration: Duration(minutes: avgDuration.round()),
        optimalSessionDuration: Duration(minutes: optimalDuration),
        loadDistribution: loadCounts,
        totalSessions: history.length,
      );
    } catch (e) {
      print('Error analyzing cognitive patterns: $e');
      return CognitivePattern.empty();
    }
  }

  /// Log cognitive metrics to Firestore
  Future<void> _logCognitiveMetrics(
    String userId,
    String sessionId,
    CognitiveMetrics metrics,
  ) async {
    try {
      await _firestore
          .collection('cognitive_sessions')
          .doc('${userId}_$sessionId')
          .set({
        'userId': userId,
        'sessionId': sessionId,
        ...metrics.toMap(),
      });
    } catch (e) {
      print('Error logging cognitive metrics: $e');
    }
  }

  /// Default cognitive metrics
  CognitiveMetrics _defaultCognitiveMetrics() {
    return CognitiveMetrics(
      load: CognitiveLoad.medium,
      fatigueScore: 0.0,
      sessionDuration: Duration.zero,
      attentionSpanRemaining: const Duration(minutes: 30),
      indicators: const ['Session just started'],
      recommendation: 'Ready to learn!',
      timestamp: DateTime.now(),
      accuracyTrend: 'stable',
      interactionGaps: 0,
    );
  }
}

/// Internal assessment result
class _CognitiveAssessment {
  final CognitiveLoad load;
  final double fatigueScore;
  final List<String> indicators;
  final String recommendation;

  const _CognitiveAssessment({
    required this.load,
    required this.fatigueScore,
    required this.indicators,
    required this.recommendation,
  });
}

/// Cognitive pattern analysis result
class CognitivePattern {
  final double averageFatigueScore;
  final Duration averageSessionDuration;
  final Duration optimalSessionDuration;
  final Map<CognitiveLoad, int> loadDistribution;
  final int totalSessions;

  const CognitivePattern({
    required this.averageFatigueScore,
    required this.averageSessionDuration,
    required this.optimalSessionDuration,
    required this.loadDistribution,
    required this.totalSessions,
  });

  factory CognitivePattern.empty() {
    return const CognitivePattern(
      averageFatigueScore: 0,
      averageSessionDuration: Duration.zero,
      optimalSessionDuration: Duration(minutes: 30),
      loadDistribution: {},
      totalSessions: 0,
    );
  }

  /// Get recommended session length for user
  int get recommendedSessionMinutes {
    return optimalSessionDuration.inMinutes.clamp(20, 60);
  }

  /// Check if user shows signs of chronic fatigue
  bool get showsChronicFatigue {
    return averageFatigueScore > 0.6 && totalSessions >= 5;
  }

  @override
  String toString() {
    return 'CognitivePattern(avgFatigue: ${(averageFatigueScore * 100).toStringAsFixed(0)}%, optimal: ${optimalSessionDuration.inMinutes}min)';
  }
}
