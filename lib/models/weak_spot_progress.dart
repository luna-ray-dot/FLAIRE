import 'package:cloud_firestore/cloud_firestore.dart';

/// Weak Spot Progress Model
/// Tracks mastery improvement over time for progress timeline visualization
class WeakSpotProgress {
  final String id;
  final String userId;
  final String subject;
  final String topic;
  final double masteryLevel; // 0.0 - 1.0
  final DateTime timestamp;
  final String activityType; // 'practice', 'exam', 'study_session', 'flashcard'
  final int questionsAttempted;
  final int questionsCorrect;
  final double accuracy; // 0.0 - 1.0

  WeakSpotProgress({
    required this.id,
    required this.userId,
    required this.subject,
    required this.topic,
    required this.masteryLevel,
    required this.timestamp,
    required this.activityType,
    this.questionsAttempted = 0,
    this.questionsCorrect = 0,
    this.accuracy = 0.0,
  });

  /// Create from Firestore document
  factory WeakSpotProgress.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return WeakSpotProgress(
      id: doc.id,
      userId: data['userId'] ?? '',
      subject: data['subject'] ?? '',
      topic: data['topic'] ?? '',
      masteryLevel: (data['masteryLevel'] as num?)?.toDouble() ?? 0.0,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      activityType: data['activityType'] ?? 'practice',
      questionsAttempted: (data['questionsAttempted'] as num?)?.toInt() ?? 0,
      questionsCorrect: (data['questionsCorrect'] as num?)?.toInt() ?? 0,
      accuracy: (data['accuracy'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subject': subject,
      'topic': topic,
      'masteryLevel': masteryLevel,
      'timestamp': Timestamp.fromDate(timestamp),
      'activityType': activityType,
      'questionsAttempted': questionsAttempted,
      'questionsCorrect': questionsCorrect,
      'accuracy': accuracy,
    };
  }

  /// Get mastery percentage (0-100)
  int get masteryPercentage => (masteryLevel * 100).round();

  /// Get activity icon
  String get activityIcon {
    switch (activityType) {
      case 'practice':
        return '💪';
      case 'exam':
        return '📝';
      case 'study_session':
        return '📚';
      case 'flashcard':
        return '🃏';
      default:
        return '📊';
    }
  }

  /// Copy with method
  WeakSpotProgress copyWith({
    String? id,
    String? userId,
    String? subject,
    String? topic,
    double? masteryLevel,
    DateTime? timestamp,
    String? activityType,
    int? questionsAttempted,
    int? questionsCorrect,
    double? accuracy,
  }) {
    return WeakSpotProgress(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subject: subject ?? this.subject,
      topic: topic ?? this.topic,
      masteryLevel: masteryLevel ?? this.masteryLevel,
      timestamp: timestamp ?? this.timestamp,
      activityType: activityType ?? this.activityType,
      questionsAttempted: questionsAttempted ?? this.questionsAttempted,
      questionsCorrect: questionsCorrect ?? this.questionsCorrect,
      accuracy: accuracy ?? this.accuracy,
    );
  }
}
