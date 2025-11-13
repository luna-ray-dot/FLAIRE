import 'package:cloud_firestore/cloud_firestore.dart';

/// AI-detected weak spot in student's learning
///
/// Weak spots are automatically identified by analyzing:
/// - Exam performance
/// - Study session quality
/// - Spaced repetition data
/// - Time spent vs. mastery achieved
class WeakSpotAnalysis {
  WeakSpotAnalysis({
    required this.id,
    required this.userId,
    required this.topic,
    required this.subject,
    required this.severity,
    required this.confidence,
    required this.indicators,
    required this.recommendations,
    required this.lastExamScore,
    required this.studyTimeInvested,
    required this.masteryLevel,
    required this.detectedAt,
    this.resolvedAt,
    this.aiAnalysis,
  });

  final String id;
  final String userId;
  final String topic;
  final String subject;

  // Weak Spot Metrics
  final String severity; // 'critical', 'high', 'medium', 'low'
  final double confidence; // AI confidence in detection (0-100)
  final List<String> indicators; // Why this is a weak spot
  final List<String> recommendations; // AI-generated recommendations

  // Performance Data
  final double? lastExamScore; // Most recent score (0-100)
  final double studyTimeInvested; // Hours spent on this topic
  final double masteryLevel; // Current mastery (0-100)

  // Timeline
  final DateTime detectedAt;
  final DateTime? resolvedAt; // When weak spot was overcome

  // AI Insights
  final String? aiAnalysis; // Claude AI detailed analysis

  /// Create from Firestore document
  factory WeakSpotAnalysis.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WeakSpotAnalysis(
      id: doc.id,
      userId: data['userId'] ?? '',
      topic: data['topic'] ?? '',
      subject: data['subject'] ?? '',
      severity: data['severity'] ?? 'medium',
      confidence: (data['confidence'] ?? 0).toDouble(),
      indicators: List<String>.from(data['indicators'] ?? []),
      recommendations: List<String>.from(data['recommendations'] ?? []),
      lastExamScore: data['lastExamScore']?.toDouble(),
      studyTimeInvested: (data['studyTimeInvested'] ?? 0).toDouble(),
      masteryLevel: (data['masteryLevel'] ?? 0).toDouble(),
      detectedAt: (data['detectedAt'] as Timestamp).toDate(),
      resolvedAt: data['resolvedAt'] != null
          ? (data['resolvedAt'] as Timestamp).toDate()
          : null,
      aiAnalysis: data['aiAnalysis'],
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'topic': topic,
      'subject': subject,
      'severity': severity,
      'confidence': confidence,
      'indicators': indicators,
      'recommendations': recommendations,
      'lastExamScore': lastExamScore,
      'studyTimeInvested': studyTimeInvested,
      'masteryLevel': masteryLevel,
      'detectedAt': Timestamp.fromDate(detectedAt),
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
      'aiAnalysis': aiAnalysis,
    };
  }

  /// Check if weak spot is resolved
  bool get isResolved => resolvedAt != null;

  /// Check if weak spot is active
  bool get isActive => !isResolved;

  /// Get severity color
  String get severityColor {
    switch (severity) {
      case 'critical':
        return 'red';
      case 'high':
        return 'orange';
      case 'medium':
        return 'yellow';
      case 'low':
        return 'blue';
      default:
        return 'gray';
    }
  }

  /// Get severity icon
  String get severityIcon {
    switch (severity) {
      case 'critical':
        return '🚨';
      case 'high':
        return '⚠️';
      case 'medium':
        return '⚡';
      case 'low':
        return 'ℹ️';
      default:
        return '📊';
    }
  }

  /// Get priority score for sorting
  int get priorityScore {
    int score = 0;

    // Severity weight (40%)
    switch (severity) {
      case 'critical':
        score += 40;
        break;
      case 'high':
        score += 30;
        break;
      case 'medium':
        score += 20;
        break;
      case 'low':
        score += 10;
        break;
    }

    // Confidence weight (30%)
    score += (confidence * 0.3).round();

    // Recent exam failure weight (30%)
    if (lastExamScore != null && lastExamScore! < 60) {
      score += 30;
    } else if (lastExamScore != null && lastExamScore! < 70) {
      score += 15;
    }

    return score;
  }

  /// Get improvement percentage needed to resolve
  double get improvementNeeded {
    const targetMastery = 75.0;
    return targetMastery - masteryLevel;
  }

  /// Estimate study hours needed
  double get estimatedStudyHoursNeeded {
    final improvement = improvementNeeded;
    if (improvement <= 0) return 0;

    // Estimate: 1 hour per 10% improvement needed
    return (improvement / 10).ceilToDouble();
  }

  /// Copy with updated fields
  WeakSpotAnalysis copyWith({
    String? id,
    String? userId,
    String? topic,
    String? subject,
    String? severity,
    double? confidence,
    List<String>? indicators,
    List<String>? recommendations,
    double? lastExamScore,
    double? studyTimeInvested,
    double? masteryLevel,
    DateTime? detectedAt,
    DateTime? resolvedAt,
    String? aiAnalysis,
  }) {
    return WeakSpotAnalysis(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      topic: topic ?? this.topic,
      subject: subject ?? this.subject,
      severity: severity ?? this.severity,
      confidence: confidence ?? this.confidence,
      indicators: indicators ?? this.indicators,
      recommendations: recommendations ?? this.recommendations,
      lastExamScore: lastExamScore ?? this.lastExamScore,
      studyTimeInvested: studyTimeInvested ?? this.studyTimeInvested,
      masteryLevel: masteryLevel ?? this.masteryLevel,
      detectedAt: detectedAt ?? this.detectedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      aiAnalysis: aiAnalysis ?? this.aiAnalysis,
    );
  }
}
