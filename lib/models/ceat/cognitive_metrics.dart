import 'package:cloud_firestore/cloud_firestore.dart';
import 'emotional_state.dart';

/// Metrics for cognitive load and mental fatigue
class CognitiveMetrics {
  final CognitiveLoad load;
  final double fatigueScore; // 0.0-1.0
  final Duration sessionDuration;
  final Duration attentionSpanRemaining;
  final List<String> indicators;
  final String recommendation;
  final DateTime timestamp;

  // Performance trends
  final ResponseTimeTrend? responseTimeTrend;
  final String? accuracyTrend; // 'improving', 'declining', 'stable'
  final int interactionGaps; // Number of attention lapses

  const CognitiveMetrics({
    required this.load,
    required this.fatigueScore,
    required this.sessionDuration,
    required this.attentionSpanRemaining,
    required this.indicators,
    required this.recommendation,
    required this.timestamp,
    this.responseTimeTrend,
    this.accuracyTrend,
    this.interactionGaps = 0,
  });

  /// Check if user needs a break
  bool get needsBreak {
    return fatigueScore > 0.7 ||
        sessionDuration.inMinutes > 60 ||
        load == CognitiveLoad.high;
  }

  /// Check if user is in flow state (optimal learning)
  bool get inFlowState {
    return load == CognitiveLoad.medium &&
        fatigueScore < 0.5 &&
        (accuracyTrend == 'improving' || accuracyTrend == 'stable');
  }

  /// Firebase serialization
  Map<String, dynamic> toMap() {
    return {
      'load': load.name,
      'fatigueScore': fatigueScore,
      'sessionDuration': sessionDuration.inSeconds,
      'attentionSpanRemaining': attentionSpanRemaining.inSeconds,
      'indicators': indicators,
      'recommendation': recommendation,
      'timestamp': Timestamp.fromDate(timestamp),
      'responseTimeTrend': responseTimeTrend?.toMap(),
      'accuracyTrend': accuracyTrend,
      'interactionGaps': interactionGaps,
    };
  }

  /// Deserialize from Firestore
  factory CognitiveMetrics.fromMap(Map<String, dynamic> map) {
    return CognitiveMetrics(
      load: CognitiveLoad.values.firstWhere(
        (l) => l.name == map['load'],
        orElse: () => CognitiveLoad.medium,
      ),
      fatigueScore: (map['fatigueScore'] as num).toDouble(),
      sessionDuration: Duration(seconds: map['sessionDuration'] as int),
      attentionSpanRemaining:
          Duration(seconds: map['attentionSpanRemaining'] as int),
      indicators: List<String>.from(map['indicators'] ?? []),
      recommendation: map['recommendation'] as String,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      responseTimeTrend: map['responseTimeTrend'] != null
          ? ResponseTimeTrend.fromMap(map['responseTimeTrend'])
          : null,
      accuracyTrend: map['accuracyTrend'] as String?,
      interactionGaps: map['interactionGaps'] as int? ?? 0,
    );
  }

  @override
  String toString() {
    return 'CognitiveMetrics(load: ${load.name}, fatigue: ${(fatigueScore * 100).toStringAsFixed(0)}%, duration: ${sessionDuration.inMinutes}min)';
  }
}

/// Response time analysis for cognitive load detection
class ResponseTimeTrend {
  final double averageMs;
  final String trend; // 'increasing', 'decreasing', 'stable'
  final double changePercent; // % change from baseline

  const ResponseTimeTrend({
    required this.averageMs,
    required this.trend,
    required this.changePercent,
  });

  /// Check if response time indicates fatigue
  bool get indicatesFatigue {
    return trend == 'increasing' && changePercent > 30;
  }

  Map<String, dynamic> toMap() {
    return {
      'averageMs': averageMs,
      'trend': trend,
      'changePercent': changePercent,
    };
  }

  factory ResponseTimeTrend.fromMap(Map<String, dynamic> map) {
    return ResponseTimeTrend(
      averageMs: (map['averageMs'] as num).toDouble(),
      trend: map['trend'] as String,
      changePercent: (map['changePercent'] as num).toDouble(),
    );
  }
}

/// Session response data for analysis
class SessionResponse {
  final DateTime timestamp;
  final bool correct;
  final int responseTimeMs;
  final String? questionId;
  final String? topicId;

  const SessionResponse({
    required this.timestamp,
    required this.correct,
    required this.responseTimeMs,
    this.questionId,
    this.topicId,
  });

  Map<String, dynamic> toMap() {
    return {
      'timestamp': Timestamp.fromDate(timestamp),
      'correct': correct,
      'responseTimeMs': responseTimeMs,
      'questionId': questionId,
      'topicId': topicId,
    };
  }

  factory SessionResponse.fromMap(Map<String, dynamic> map) {
    return SessionResponse(
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      correct: map['correct'] as bool,
      responseTimeMs: map['responseTimeMs'] as int,
      questionId: map['questionId'] as String?,
      topicId: map['topicId'] as String?,
    );
  }
}
