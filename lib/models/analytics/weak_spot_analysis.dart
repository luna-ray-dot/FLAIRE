import 'package:cloud_firestore/cloud_firestore.dart';

/// Weak Spot Analysis Model
/// Represents areas where a student is struggling and needs improvement
class WeakSpotAnalysis {
  final String id;
  final String userId;
  final String subject;
  final String topic;
  final double masteryLevel; // 0.0 to 1.0
  final int totalAttempts;
  final int correctAttempts;
  final int incorrectAttempts;
  final double averageScore;
  final DateTime lastAttemptDate;
  final DateTime firstAttemptDate;
  final int daysSinceLastReview;
  final String urgency; // 'low', 'medium', 'high', 'critical'
  final List<String> commonMistakes;
  final List<String> recommendations;
  final bool hasDecayed; // Has performance declined over time
  final Map<String, dynamic> performanceTrend; // Time series data

  WeakSpotAnalysis({
    required this.id,
    required this.userId,
    required this.subject,
    required this.topic,
    required this.masteryLevel,
    required this.totalAttempts,
    required this.correctAttempts,
    required this.incorrectAttempts,
    required this.averageScore,
    required this.lastAttemptDate,
    required this.firstAttemptDate,
    required this.daysSinceLastReview,
    required this.urgency,
    required this.commonMistakes,
    required this.recommendations,
    required this.hasDecayed,
    required this.performanceTrend,
  });

  /// Create from Firestore document
  factory WeakSpotAnalysis.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return WeakSpotAnalysis(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      subject: data['subject'] as String? ?? '',
      topic: data['topic'] as String? ?? '',
      masteryLevel: (data['masteryLevel'] as num?)?.toDouble() ?? 0.0,
      totalAttempts: data['totalAttempts'] as int? ?? 0,
      correctAttempts: data['correctAttempts'] as int? ?? 0,
      incorrectAttempts: data['incorrectAttempts'] as int? ?? 0,
      averageScore: (data['averageScore'] as num?)?.toDouble() ?? 0.0,
      lastAttemptDate:
          (data['lastAttemptDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      firstAttemptDate:
          (data['firstAttemptDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      daysSinceLastReview: data['daysSinceLastReview'] as int? ?? 0,
      urgency: data['urgency'] as String? ?? 'low',
      commonMistakes: List<String>.from(data['commonMistakes'] as List? ?? []),
      recommendations:
          List<String>.from(data['recommendations'] as List? ?? []),
      hasDecayed: data['hasDecayed'] as bool? ?? false,
      performanceTrend:
          Map<String, dynamic>.from(data['performanceTrend'] as Map? ?? {}),
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subject': subject,
      'topic': topic,
      'masteryLevel': masteryLevel,
      'totalAttempts': totalAttempts,
      'correctAttempts': correctAttempts,
      'incorrectAttempts': incorrectAttempts,
      'averageScore': averageScore,
      'lastAttemptDate': Timestamp.fromDate(lastAttemptDate),
      'firstAttemptDate': Timestamp.fromDate(firstAttemptDate),
      'daysSinceLastReview': daysSinceLastReview,
      'urgency': urgency,
      'commonMistakes': commonMistakes,
      'recommendations': recommendations,
      'hasDecayed': hasDecayed,
      'performanceTrend': performanceTrend,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Calculate accuracy percentage
  double get accuracy {
    if (totalAttempts == 0) return 0.0;
    return (correctAttempts / totalAttempts) * 100;
  }

  /// Check if needs immediate attention
  bool get needsAttention {
    return urgency == 'high' || urgency == 'critical' || hasDecayed;
  }

  /// Get color based on mastery level
  int get masteryColor {
    if (masteryLevel >= 0.8) return 0xFF4CAF50; // Green
    if (masteryLevel >= 0.6) return 0xFFFFEB3B; // Yellow
    if (masteryLevel >= 0.4) return 0xFFFF9800; // Orange
    return 0xFFEB1555; // Red
  }

  /// Copy with method
  WeakSpotAnalysis copyWith({
    String? id,
    String? userId,
    String? subject,
    String? topic,
    double? masteryLevel,
    int? totalAttempts,
    int? correctAttempts,
    int? incorrectAttempts,
    double? averageScore,
    DateTime? lastAttemptDate,
    DateTime? firstAttemptDate,
    int? daysSinceLastReview,
    String? urgency,
    List<String>? commonMistakes,
    List<String>? recommendations,
    bool? hasDecayed,
    Map<String, dynamic>? performanceTrend,
  }) {
    return WeakSpotAnalysis(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subject: subject ?? this.subject,
      topic: topic ?? this.topic,
      masteryLevel: masteryLevel ?? this.masteryLevel,
      totalAttempts: totalAttempts ?? this.totalAttempts,
      correctAttempts: correctAttempts ?? this.correctAttempts,
      incorrectAttempts: incorrectAttempts ?? this.incorrectAttempts,
      averageScore: averageScore ?? this.averageScore,
      lastAttemptDate: lastAttemptDate ?? this.lastAttemptDate,
      firstAttemptDate: firstAttemptDate ?? this.firstAttemptDate,
      daysSinceLastReview: daysSinceLastReview ?? this.daysSinceLastReview,
      urgency: urgency ?? this.urgency,
      commonMistakes: commonMistakes ?? this.commonMistakes,
      recommendations: recommendations ?? this.recommendations,
      hasDecayed: hasDecayed ?? this.hasDecayed,
      performanceTrend: performanceTrend ?? this.performanceTrend,
    );
  }
}
