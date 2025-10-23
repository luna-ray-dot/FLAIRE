import 'dart:math';
import 'package:flutter/foundation.dart';

/// Predictive analytics service
///
/// Features:
/// - Performance trend analysis
/// - Learning velocity calculation
/// - Success probability prediction
/// - Optimal study time recommendations
/// - Progress forecasting
/// - Burnout risk detection

/// Learning trend data point
class TrendDataPoint {
  final DateTime timestamp;
  final double value;
  final String metric;

  TrendDataPoint({
    required this.timestamp,
    required this.value,
    required this.metric,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'value': value,
        'metric': metric,
      };

  factory TrendDataPoint.fromJson(Map<String, dynamic> json) {
    return TrendDataPoint(
      timestamp: DateTime.parse(json['timestamp']),
      value: json['value'].toDouble(),
      metric: json['metric'],
    );
  }
}

/// Performance prediction
class PerformancePrediction {
  final DateTime targetDate;
  final double expectedAccuracy;
  final double confidence;
  final String recommendation;

  PerformancePrediction({
    required this.targetDate,
    required this.expectedAccuracy,
    required this.confidence,
    required this.recommendation,
  });
}

/// Learning insight
class LearningInsight {
  final String title;
  final String description;
  final String category;
  final double impact;
  final String actionable;

  LearningInsight({
    required this.title,
    required this.description,
    required this.category,
    required this.impact,
    required this.actionable,
  });
}

/// Predictive analytics service
class PredictiveAnalyticsService extends ChangeNotifier {
  final Map<String, List<TrendDataPoint>> _trends = {};
  final List<LearningInsight> _insights = [];

  /// Add data point for trend analysis
  void addDataPoint(String metric, double value) {
    final dataPoint = TrendDataPoint(
      timestamp: DateTime.now(),
      value: value,
      metric: metric,
    );

    if (!_trends.containsKey(metric)) {
      _trends[metric] = [];
    }

    _trends[metric]!.add(dataPoint);

    // Keep last 90 days of data
    final cutoff = DateTime.now().subtract(const Duration(days: 90));
    _trends[metric]!.removeWhere((point) => point.timestamp.isBefore(cutoff));

    _updateInsights();
    notifyListeners();
  }

  /// Calculate learning velocity (cards per day)
  double getLearningVelocity() {
    if (!_trends.containsKey('cards_studied')) {
      return 0;
    }

    final points = _trends['cards_studied']!;
    if (points.length < 7) {
      return points.isEmpty ? 0 : points.last.value;
    }

    // Calculate 7-day moving average
    final lastWeek = points.where((p) =>
        p.timestamp.isAfter(DateTime.now().subtract(const Duration(days: 7))));

    if (lastWeek.isEmpty) return 0;

    return lastWeek.map((p) => p.value).reduce((a, b) => a + b) /
        lastWeek.length;
  }

  /// Predict success probability for upcoming review
  PerformancePrediction predictSuccess(String cardId, DateTime targetDate) {
    final accuracy = _trends['accuracy']
            ?.lastWhere(
              (p) => p.timestamp.isBefore(DateTime.now()),
              orElse: () => TrendDataPoint(
                timestamp: DateTime.now(),
                value: 0.7,
                metric: 'accuracy',
              ),
            )
            .value ??
        0.7;

    final daysSinceLastReview =
        targetDate.difference(DateTime.now()).inDays.toDouble();

    // Forgetting curve: R(t) = e^(-t/S)
    final strength = 5.0; // Average memory strength
    final retention = exp(-daysSinceLastReview / strength);

    final expectedAccuracy = accuracy * retention;
    final confidence =
        min(1.0, (_trends['accuracy']?.length ?? 0) / 30.0).toDouble();

    String recommendation;
    if (expectedAccuracy > 0.8) {
      recommendation = 'You\'re well-prepared for this review!';
    } else if (expectedAccuracy > 0.6) {
      recommendation = 'Consider a quick review before the test.';
    } else {
      recommendation = 'Schedule additional study time for this topic.';
    }

    return PerformancePrediction(
      targetDate: targetDate,
      expectedAccuracy: expectedAccuracy,
      confidence: confidence,
      recommendation: recommendation,
    );
  }

  /// Calculate trend direction
  String getTrendDirection(String metric, {int days = 7}) {
    if (!_trends.containsKey(metric)) {
      return 'stable';
    }

    final points = _trends[metric]!;
    if (points.length < 2) {
      return 'stable';
    }

    final cutoff = DateTime.now().subtract(Duration(days: days));
    final recentPoints = points.where((p) => p.timestamp.isAfter(cutoff));

    if (recentPoints.length < 2) {
      return 'stable';
    }

    final values = recentPoints.map((p) => p.value).toList();
    final slope = _calculateSlope(values);

    if (slope > 0.05) {
      return 'improving';
    } else if (slope < -0.05) {
      return 'declining';
    } else {
      return 'stable';
    }
  }

  /// Calculate linear regression slope
  double _calculateSlope(List<double> values) {
    if (values.length < 2) return 0;

    final n = values.length;
    final x = List.generate(n, (i) => i.toDouble());
    final y = values;

    final xMean = x.reduce((a, b) => a + b) / n;
    final yMean = y.reduce((a, b) => a + b) / n;

    double numerator = 0;
    double denominator = 0;

    for (var i = 0; i < n; i++) {
      numerator += (x[i] - xMean) * (y[i] - yMean);
      denominator += (x[i] - xMean) * (x[i] - xMean);
    }

    return denominator == 0 ? 0 : numerator / denominator;
  }

  /// Forecast progress for next N days
  Map<String, dynamic> forecastProgress({int days = 30}) {
    final velocity = getLearningVelocity();
    final currentAccuracy = _trends['accuracy']?.last.value ?? 0.7;
    final accuracyTrend = getTrendDirection('accuracy');

    double projectedAccuracy = currentAccuracy;
    if (accuracyTrend == 'improving') {
      projectedAccuracy = min(1.0, currentAccuracy + 0.1);
    } else if (accuracyTrend == 'declining') {
      projectedAccuracy = max(0.5, currentAccuracy - 0.1);
    }

    final estimatedCardsCompleted = (velocity * days).round();
    final estimatedMasteredCards =
        (estimatedCardsCompleted * projectedAccuracy).round();

    return {
      'days': days,
      'estimatedCardsCompleted': estimatedCardsCompleted,
      'estimatedMasteredCards': estimatedMasteredCards,
      'projectedAccuracy': projectedAccuracy,
      'confidence': min(1.0, _trends['accuracy']?.length ?? 0 / 30),
    };
  }

  /// Detect burnout risk
  Map<String, dynamic> getBurnoutRisk() {
    final velocity = getLearningVelocity();
    final accuracyTrend = getTrendDirection('accuracy', days: 14);
    final studyTimeTrend = getTrendDirection('study_time', days: 7);

    double riskScore = 0.0;
    String riskLevel = 'low';
    List<String> indicators = [];

    // High velocity with declining accuracy
    if (velocity > 50 && accuracyTrend == 'declining') {
      riskScore += 0.3;
      indicators.add('High study volume with declining performance');
    }

    // Excessive study time
    final avgStudyTime = _trends['study_time']
            ?.where((p) => p.timestamp
                .isAfter(DateTime.now().subtract(const Duration(days: 7))))
            .map((p) => p.value)
            .fold(0.0, (a, b) => a + b) ??
        0;
    if (avgStudyTime > 4 * 60) {
      // > 4 hours/day
      riskScore += 0.3;
      indicators.add('Excessive daily study time');
    }

    // Rapid increase in study time
    if (studyTimeTrend == 'improving') {
      riskScore += 0.2;
      indicators.add('Rapidly increasing study hours');
    }

    // Poor accuracy despite high effort
    final accuracy = _trends['accuracy']?.last.value ?? 0.7;
    if (accuracy < 0.6 && velocity > 30) {
      riskScore += 0.2;
      indicators.add('Low retention despite high effort');
    }

    if (riskScore > 0.6) {
      riskLevel = 'high';
    } else if (riskScore > 0.3) {
      riskLevel = 'medium';
    }

    return {
      'riskScore': riskScore,
      'riskLevel': riskLevel,
      'indicators': indicators,
      'recommendation': _getBurnoutRecommendation(riskLevel),
    };
  }

  String _getBurnoutRecommendation(String riskLevel) {
    switch (riskLevel) {
      case 'high':
        return 'Consider taking a break. Quality over quantity!';
      case 'medium':
        return 'Balance your study sessions with regular breaks.';
      default:
        return 'Your study pace looks sustainable. Keep it up!';
    }
  }

  /// Get optimal study times based on performance patterns
  List<Map<String, dynamic>> getOptimalStudyTimes() {
    if (!_trends.containsKey('accuracy_by_hour')) {
      return [
        {
          'time': '08:00',
          'label': 'Morning',
          'expectedAccuracy': 0.75,
          'reason': 'Fresh mind after rest'
        },
        {
          'time': '14:00',
          'label': 'Afternoon',
          'expectedAccuracy': 0.70,
          'reason': 'Peak alertness'
        },
        {
          'time': '19:00',
          'label': 'Evening',
          'expectedAccuracy': 0.65,
          'reason': 'Memory consolidation'
        },
      ];
    }

    final hourlyPerformance = <int, double>{};
    for (final point in _trends['accuracy_by_hour']!) {
      final hour = point.timestamp.hour;
      hourlyPerformance[hour] = point.value;
    }

    final sortedHours = hourlyPerformance.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sortedHours.take(3).map((entry) {
      final hour = entry.key;
      final accuracy = entry.value;
      final timeStr = '${hour.toString().padLeft(2, '0')}:00';

      String label;
      String reason;
      if (hour < 12) {
        label = 'Morning';
        reason = 'Your peak performance time';
      } else if (hour < 17) {
        label = 'Afternoon';
        reason = 'High accuracy window';
      } else {
        label = 'Evening';
        reason = 'Effective learning period';
      }

      return {
        'time': timeStr,
        'label': label,
        'expectedAccuracy': accuracy,
        'reason': reason,
      };
    }).toList();
  }

  /// Update insights based on current trends
  void _updateInsights() {
    _insights.clear();

    // Accuracy insight
    final accuracyTrend = getTrendDirection('accuracy');
    if (accuracyTrend == 'declining') {
      _insights.add(LearningInsight(
        title: 'Declining Accuracy',
        description: 'Your accuracy has been decreasing over the past week.',
        category: 'performance',
        impact: 0.8,
        actionable: 'Review fundamentals and slow down your study pace',
      ));
    } else if (accuracyTrend == 'improving') {
      _insights.add(LearningInsight(
        title: 'Improving Performance',
        description: 'Your accuracy is trending upward. Great work!',
        category: 'performance',
        impact: 0.9,
        actionable: 'Maintain your current study routine',
      ));
    }

    // Velocity insight
    final velocity = getLearningVelocity();
    if (velocity < 10) {
      _insights.add(LearningInsight(
        title: 'Low Study Volume',
        description: 'You\'re averaging fewer than 10 cards per day.',
        category: 'engagement',
        impact: 0.6,
        actionable: 'Consider increasing daily study time',
      ));
    } else if (velocity > 100) {
      _insights.add(LearningInsight(
        title: 'High Study Volume',
        description: 'You\'re studying over 100 cards daily.',
        category: 'engagement',
        impact: 0.7,
        actionable: 'Ensure quality review over quantity',
      ));
    }

    // Burnout risk
    final burnout = getBurnoutRisk();
    if (burnout['riskLevel'] == 'high') {
      _insights.add(LearningInsight(
        title: 'Burnout Risk Detected',
        description: 'Multiple indicators suggest potential burnout.',
        category: 'health',
        impact: 1.0,
        actionable: burnout['recommendation'],
      ));
    }
  }

  /// Get all current insights
  List<LearningInsight> getInsights() => List.unmodifiable(_insights);

  /// Get analytics dashboard data
  Map<String, dynamic> getDashboardData() {
    return {
      'velocity': getLearningVelocity(),
      'accuracyTrend': getTrendDirection('accuracy'),
      'forecast': forecastProgress(),
      'burnoutRisk': getBurnoutRisk(),
      'optimalTimes': getOptimalStudyTimes(),
      'insights': _insights,
    };
  }

  /// Load trends from storage
  Future<void> loadTrends(Map<String, dynamic> data) async {
    _trends.clear();
    for (final entry in data.entries) {
      final points = (entry.value as List)
          .map((json) => TrendDataPoint.fromJson(json))
          .toList();
      _trends[entry.key] = points;
    }
    _updateInsights();
    notifyListeners();
  }

  /// Save trends to storage
  Map<String, dynamic> saveTrends() {
    return _trends.map(
      (key, value) => MapEntry(
        key,
        value.map((point) => point.toJson()).toList(),
      ),
    );
  }
}
