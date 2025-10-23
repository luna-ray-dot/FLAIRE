import 'package:cloud_firestore/cloud_firestore.dart';

/// Failed question model for tracking questions that need review
class FailedQuestion {

  FailedQuestion({
    required this.id,
    required this.userId,
    required this.questionId,
    required this.question,
    required this.correctAnswer,
    required this.userAnswer,
    required this.topic,
    required this.difficulty,
    required this.points,
    required this.explanation,
    required this.examId,
    required this.subject,
    required this.attemptCount,
    required this.firstFailedAt,
    required this.lastAttemptedAt,
    required this.status,
    required this.priority,
    required this.urgency,
    required this.importance,
    required this.reason,
    required this.estimatedTimeToMaster,
    required this.relatedConcepts,
    required this.performanceHistory,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create from Firestore document
  factory FailedQuestion.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FailedQuestion(
      id: doc.id,
      userId: data['userId'] ?? '',
      questionId: data['questionId'] ?? '',
      question: data['question'] ?? '',
      correctAnswer: data['correctAnswer'] ?? '',
      userAnswer: data['userAnswer'] ?? '',
      topic: data['topic'] ?? '',
      difficulty: data['difficulty'] ?? 'medium',
      points: data['points'] ?? 0,
      explanation: data['explanation'] ?? '',
      examId: data['examId'] ?? '',
      subject: data['subject'] ?? '',
      attemptCount: data['attemptCount'] ?? 1,
      firstFailedAt: (data['firstFailedAt'] as Timestamp).toDate(),
      lastAttemptedAt: (data['lastAttemptedAt'] as Timestamp).toDate(),
      status: data['status'] ?? 'pending',
      priority: data['priority'] ?? 5,
      urgency: data['urgency'] ?? 'medium',
      importance: data['importance'] ?? 'moderate',
      reason: data['reason'] ?? '',
      estimatedTimeToMaster: data['estimatedTimeToMaster'] ?? 15,
      relatedConcepts: List<String>.from(data['relatedConcepts'] ?? []),
      performanceHistory: Map<String, dynamic>.from(data['performanceHistory'] ?? {}),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  /// Create from Map
  factory FailedQuestion.fromMap(Map<String, dynamic> data) {
    return FailedQuestion(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      questionId: data['questionId'] ?? '',
      question: data['question'] ?? '',
      correctAnswer: data['correctAnswer'] ?? '',
      userAnswer: data['userAnswer'] ?? '',
      topic: data['topic'] ?? '',
      difficulty: data['difficulty'] ?? 'medium',
      points: data['points'] ?? 0,
      explanation: data['explanation'] ?? '',
      examId: data['examId'] ?? '',
      subject: data['subject'] ?? '',
      attemptCount: data['attemptCount'] ?? 1,
      firstFailedAt: data['firstFailedAt'] is Timestamp 
          ? (data['firstFailedAt'] as Timestamp).toDate()
          : data['firstFailedAt'] is String
              ? DateTime.parse(data['firstFailedAt'])
              : DateTime.now(),
      lastAttemptedAt: data['lastAttemptedAt'] is Timestamp
          ? (data['lastAttemptedAt'] as Timestamp).toDate()
          : data['lastAttemptedAt'] is String
              ? DateTime.parse(data['lastAttemptedAt'])
              : DateTime.now(),
      status: data['status'] ?? 'pending',
      priority: data['priority'] ?? 5,
      urgency: data['urgency'] ?? 'medium',
      importance: data['importance'] ?? 'moderate',
      reason: data['reason'] ?? '',
      estimatedTimeToMaster: data['estimatedTimeToMaster'] ?? 15,
      relatedConcepts: List<String>.from(data['relatedConcepts'] ?? []),
      performanceHistory: Map<String, dynamic>.from(data['performanceHistory'] ?? {}),
      createdAt: data['createdAt'] is Timestamp 
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : data['updatedAt'] is String
              ? DateTime.parse(data['updatedAt'])
              : DateTime.now(),
    );
  }
  final String id;
  final String userId;
  final String questionId;
  final String question;
  final String correctAnswer;
  final String userAnswer;
  final String topic;
  final String difficulty;
  final int points;
  final String explanation;
  final String examId;
  final String subject;
  final int attemptCount;
  final DateTime firstFailedAt;
  final DateTime lastAttemptedAt;
  final String status; // 'pending', 'reviewing', 'mastered', 'still_struggling'
  final int priority; // 1-10, higher is more urgent
  final String urgency; // 'high', 'medium', 'low'
  final String importance; // 'critical', 'important', 'moderate'
  final String reason; // Why this question is prioritized
  final int estimatedTimeToMaster; // in minutes
  final List<String> relatedConcepts;
  final Map<String, dynamic> performanceHistory;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'questionId': questionId,
      'question': question,
      'correctAnswer': correctAnswer,
      'userAnswer': userAnswer,
      'topic': topic,
      'difficulty': difficulty,
      'points': points,
      'explanation': explanation,
      'examId': examId,
      'subject': subject,
      'attemptCount': attemptCount,
      'firstFailedAt': Timestamp.fromDate(firstFailedAt),
      'lastAttemptedAt': Timestamp.fromDate(lastAttemptedAt),
      'status': status,
      'priority': priority,
      'urgency': urgency,
      'importance': importance,
      'reason': reason,
      'estimatedTimeToMaster': estimatedTimeToMaster,
      'relatedConcepts': relatedConcepts,
      'performanceHistory': performanceHistory,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  FailedQuestion copyWith({
    String? id,
    String? userId,
    String? questionId,
    String? question,
    String? correctAnswer,
    String? userAnswer,
    String? topic,
    String? difficulty,
    int? points,
    String? explanation,
    String? examId,
    String? subject,
    int? attemptCount,
    DateTime? firstFailedAt,
    DateTime? lastAttemptedAt,
    String? status,
    int? priority,
    String? urgency,
    String? importance,
    String? reason,
    int? estimatedTimeToMaster,
    List<String>? relatedConcepts,
    Map<String, dynamic>? performanceHistory,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FailedQuestion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      questionId: questionId ?? this.questionId,
      question: question ?? this.question,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      userAnswer: userAnswer ?? this.userAnswer,
      topic: topic ?? this.topic,
      difficulty: difficulty ?? this.difficulty,
      points: points ?? this.points,
      explanation: explanation ?? this.explanation,
      examId: examId ?? this.examId,
      subject: subject ?? this.subject,
      attemptCount: attemptCount ?? this.attemptCount,
      firstFailedAt: firstFailedAt ?? this.firstFailedAt,
      lastAttemptedAt: lastAttemptedAt ?? this.lastAttemptedAt,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      urgency: urgency ?? this.urgency,
      importance: importance ?? this.importance,
      reason: reason ?? this.reason,
      estimatedTimeToMaster: estimatedTimeToMaster ?? this.estimatedTimeToMaster,
      relatedConcepts: relatedConcepts ?? this.relatedConcepts,
      performanceHistory: performanceHistory ?? this.performanceHistory,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Check if question is mastered
  bool get isMastered => status == 'mastered';

  /// Check if question is still struggling
  bool get isStillStruggling => status == 'still_struggling';

  /// Check if question is pending review
  bool get isPending => status == 'pending';

  /// Check if question is currently being reviewed
  bool get isReviewing => status == 'reviewing';

  /// Get days since first failed
  int get daysSinceFirstFailed {
    final now = DateTime.now();
    return now.difference(firstFailedAt).inDays;
  }

  /// Get days since last attempted
  int get daysSinceLastAttempted {
    final now = DateTime.now();
    return now.difference(lastAttemptedAt).inDays;
  }

  /// Check if question is high priority
  bool get isHighPriority => priority >= 8;

  /// Check if question is urgent
  bool get isUrgent => urgency == 'high';

  /// Check if question is critical
  bool get isCritical => importance == 'critical';

  /// Get priority color for UI
  String get priorityColor {
    if (isCritical && isUrgent) return 'red';
    if (isHighPriority || isUrgent) return 'orange';
    if (priority >= 6) return 'yellow';
    return 'green';
  }

  /// Get priority text for UI
  String get priorityText {
    if (isCritical && isUrgent) return 'Critical';
    if (isHighPriority || isUrgent) return 'High';
    if (priority >= 6) return 'Medium';
    return 'Low';
  }

  @override
  String toString() {
    return 'FailedQuestion(id: $id, topic: $topic, priority: $priority, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FailedQuestion &&
        other.id == id &&
        other.userId == userId &&
        other.questionId == questionId;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        userId.hashCode ^
        questionId.hashCode;
  }
}
