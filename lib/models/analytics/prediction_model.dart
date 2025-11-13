import 'package:cloud_firestore/cloud_firestore.dart';

/// AI-powered performance prediction model
///
/// Uses machine learning and Claude AI to predict:
/// - Future exam scores
/// - Mastery achievement timeline
/// - Risk of performance decline
/// - Optimal study strategies
class PredictionModel {
  PredictionModel({
    required this.id,
    required this.userId,
    required this.predictionType,
    required this.targetMetric,
    required this.predictedValue,
    required this.confidence,
    required this.timeframe,
    required this.basedOnDataPoints,
    required this.createdAt,
    this.currentValue,
    this.factors,
    this.recommendations,
    this.achievementProbability,
  });

  final String id;
  final String userId;

  // Prediction Info
  final String
      predictionType; // 'exam_score', 'mastery_level', 'risk_assessment', 'study_efficiency'
  final String targetMetric; // What is being predicted
  final double predictedValue; // Predicted value
  final double confidence; // AI confidence (0-100)

  // Timeline
  final String timeframe; // 'next_week', 'next_month', 'next_quarter'
  final int basedOnDataPoints; // Number of historical data points used
  final DateTime createdAt;

  // Context
  final double? currentValue; // Current value for comparison
  final List<String>? factors; // Factors influencing prediction
  final List<String>? recommendations; // How to improve prediction
  final double?
      achievementProbability; // Probability of achieving target (0-100)

  /// Create from Firestore
  factory PredictionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PredictionModel(
      id: doc.id,
      userId: data['userId'] ?? '',
      predictionType: data['predictionType'] ?? '',
      targetMetric: data['targetMetric'] ?? '',
      predictedValue: (data['predictedValue'] ?? 0).toDouble(),
      confidence: (data['confidence'] ?? 0).toDouble(),
      timeframe: data['timeframe'] ?? 'next_week',
      basedOnDataPoints: data['basedOnDataPoints'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      currentValue: data['currentValue']?.toDouble(),
      factors:
          data['factors'] != null ? List<String>.from(data['factors']) : null,
      recommendations: data['recommendations'] != null
          ? List<String>.from(data['recommendations'])
          : null,
      achievementProbability: data['achievementProbability']?.toDouble(),
    );
  }

  /// Convert to Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'predictionType': predictionType,
      'targetMetric': targetMetric,
      'predictedValue': predictedValue,
      'confidence': confidence,
      'timeframe': timeframe,
      'basedOnDataPoints': basedOnDataPoints,
      'createdAt': Timestamp.fromDate(createdAt),
      'currentValue': currentValue,
      'factors': factors,
      'recommendations': recommendations,
      'achievementProbability': achievementProbability,
    };
  }

  /// Get predicted change percentage
  double? get predictedChange {
    if (currentValue == null || currentValue == 0) return null;
    return ((predictedValue - currentValue!) / currentValue!) * 100;
  }

  /// Get trend direction
  String get trend {
    final change = predictedChange;
    if (change == null) return 'unknown';
    if (change > 5) return 'improving';
    if (change < -5) return 'declining';
    return 'stable';
  }

  /// Get trend icon
  String get trendIcon {
    switch (trend) {
      case 'improving':
        return '📈';
      case 'declining':
        return '📉';
      case 'stable':
        return '➡️';
      default:
        return '❓';
    }
  }

  /// Get confidence level
  String get confidenceLevel {
    if (confidence >= 90) return 'Very High';
    if (confidence >= 75) return 'High';
    if (confidence >= 60) return 'Medium';
    if (confidence >= 40) return 'Low';
    return 'Very Low';
  }

  /// Check if prediction is reliable
  bool get isReliable => confidence >= 70 && basedOnDataPoints >= 5;

  /// Check if prediction needs attention
  bool get needsAttention {
    return trend == 'declining' ||
        (achievementProbability != null && achievementProbability! < 50);
  }

  /// Get timeframe in days
  int get timeframeInDays {
    switch (timeframe) {
      case 'next_week':
        return 7;
      case 'next_month':
        return 30;
      case 'next_quarter':
        return 90;
      default:
        return 7;
    }
  }

  /// Get prediction summary
  String get summary {
    final changeStr = predictedChange != null
        ? '${predictedChange!.toStringAsFixed(1)}%'
        : 'N/A';
    return '$targetMetric: ${predictedValue.toStringAsFixed(1)} ($changeStr change)';
  }
}

/// Performance forecast for specific subject
class SubjectForecast {
  SubjectForecast({
    required this.subject,
    required this.currentMastery,
    required this.predictedMastery,
    required this.studyHoursNeeded,
    required this.expectedCompletionDate,
    required this.confidence,
    this.milestones,
  });

  final String subject;
  final double currentMastery; // 0-100
  final double predictedMastery; // 0-100
  final double studyHoursNeeded;
  final DateTime expectedCompletionDate;
  final double confidence; // 0-100
  final List<MasteryMilestone>? milestones;

  /// Get days until completion
  int get daysUntilCompletion {
    return expectedCompletionDate.difference(DateTime.now()).inDays;
  }

  /// Get weekly study hours needed
  double get weeklyStudyHours {
    final weeks = daysUntilCompletion / 7;
    if (weeks <= 0) return studyHoursNeeded;
    return studyHoursNeeded / weeks;
  }

  /// Check if on track
  bool get isOnTrack => weeklyStudyHours <= 10; // Reasonable weekly commitment

  /// Create from map
  factory SubjectForecast.fromMap(Map<String, dynamic> data) {
    return SubjectForecast(
      subject: data['subject'] ?? '',
      currentMastery: (data['currentMastery'] ?? 0).toDouble(),
      predictedMastery: (data['predictedMastery'] ?? 0).toDouble(),
      studyHoursNeeded: (data['studyHoursNeeded'] ?? 0).toDouble(),
      expectedCompletionDate: data['expectedCompletionDate'] is Timestamp
          ? (data['expectedCompletionDate'] as Timestamp).toDate()
          : DateTime.parse(data['expectedCompletionDate'] as String),
      confidence: (data['confidence'] ?? 0).toDouble(),
      milestones: data['milestones'] != null
          ? (data['milestones'] as List)
              .map((m) => MasteryMilestone.fromMap(m as Map<String, dynamic>))
              .toList()
          : null,
    );
  }

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'subject': subject,
      'currentMastery': currentMastery,
      'predictedMastery': predictedMastery,
      'studyHoursNeeded': studyHoursNeeded,
      'expectedCompletionDate': Timestamp.fromDate(expectedCompletionDate),
      'confidence': confidence,
      'milestones': milestones?.map((m) => m.toMap()).toList(),
    };
  }
}

/// Mastery milestone in learning journey
class MasteryMilestone {
  MasteryMilestone({
    required this.masteryLevel,
    required this.expectedDate,
    required this.studyHoursRequired,
    this.description,
  });

  final double masteryLevel; // Target mastery percentage
  final DateTime expectedDate;
  final double studyHoursRequired;
  final String? description;

  /// Check if milestone is upcoming
  bool get isUpcoming {
    return expectedDate.isAfter(DateTime.now());
  }

  /// Get days until milestone
  int get daysUntil {
    return expectedDate.difference(DateTime.now()).inDays;
  }

  factory MasteryMilestone.fromMap(Map<String, dynamic> data) {
    return MasteryMilestone(
      masteryLevel: (data['masteryLevel'] ?? 0).toDouble(),
      expectedDate: data['expectedDate'] is Timestamp
          ? (data['expectedDate'] as Timestamp).toDate()
          : DateTime.parse(data['expectedDate'] as String),
      studyHoursRequired: (data['studyHoursRequired'] ?? 0).toDouble(),
      description: data['description'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'masteryLevel': masteryLevel,
      'expectedDate': Timestamp.fromDate(expectedDate),
      'studyHoursRequired': studyHoursRequired,
      'description': description,
    };
  }
}
