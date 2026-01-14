import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

/// Represents a student's interaction with content
///
/// Tracks every time a student engages with a topic:
/// - Learning new material
/// - Practicing flashcards
/// - Taking tests
/// - Reviewing content
class InteractionRecord {
  final DateTime timestamp;
  final String activityType; // 'learn', 'practice', 'test', 'review'
  final double scoreAchieved; // 0-100
  final int timeSpentSeconds;
  final String difficultyLevel; // 'easy', 'medium', 'hard'
  final double confidenceRating; // 0-1 (self-reported)

  InteractionRecord({
    required this.timestamp,
    required this.activityType,
    required this.scoreAchieved,
    required this.timeSpentSeconds,
    required this.difficultyLevel,
    required this.confidenceRating,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': Timestamp.fromDate(timestamp),
        'activityType': activityType,
        'scoreAchieved': scoreAchieved,
        'timeSpentSeconds': timeSpentSeconds,
        'difficultyLevel': difficultyLevel,
        'confidenceRating': confidenceRating,
      };

  factory InteractionRecord.fromJson(Map<String, dynamic> json) {
    return InteractionRecord(
      timestamp: (json['timestamp'] as Timestamp).toDate(),
      activityType: json['activityType'],
      scoreAchieved: (json['scoreAchieved'] as num).toDouble(),
      timeSpentSeconds: json['timeSpentSeconds'] as int,
      difficultyLevel: json['difficultyLevel'],
      confidenceRating: (json['confidenceRating'] as num).toDouble(),
    );
  }
}

/// Individual forgetting curve for a topic
///
/// Models how quickly a student forgets this specific topic.
/// Uses exponential decay: R(t) = R₀ × e^(-λt)
/// Where R₀ is initial retention, λ is decay rate, t is time
class ForgettingCurve {
  final double
      initialRetention; // Retention right after learning (usually 90-100%)
  final double
      decayRate; // How fast retention drops (0-1, higher = faster forgetting)
  final List<double> retentionHistory; // Historical retention measurements

  ForgettingCurve({
    required this.initialRetention,
    required this.decayRate,
    this.retentionHistory = const [],
  });

  /// Predict retention at a future date
  ///
  /// Uses exponential decay formula to predict how much
  /// the student will remember at a given future date
  double predictRetentionAt(DateTime futureDate, DateTime lastReviewDate) {
    final daysSinceReview = futureDate.difference(lastReviewDate).inDays;

    // Exponential decay: R(t) = R₀ × 0.5^((t × λ) / 7)
    // Decays to 50% of initial retention every 7 days (adjusted by decay rate)
    final retention =
        initialRetention * pow(0.5, (daysSinceReview * decayRate) / 7);

    return retention.clamp(0, 100);
  }

  /// Find date when retention drops below threshold
  ///
  /// Solves for t in: threshold = R₀ × e^(-λt)
  /// Returns the date when student will likely forget below threshold
  DateTime predictDropBelow(double threshold, DateTime lastReviewDate) {
    if (initialRetention <= threshold) {
      return lastReviewDate; // Already below threshold
    }

    // Solve: threshold = R₀ × 0.5^((t × λ) / 7)
    // t = (7 / λ) × log₂(threshold / R₀)
    final ratio = threshold / initialRetention;
    final daysUntilDrop = ((7 / decayRate) * (log(ratio) / log(0.5))).ceil();

    return lastReviewDate.add(Duration(days: daysUntilDrop.abs()));
  }

  Map<String, dynamic> toJson() => {
        'initialRetention': initialRetention,
        'decayRate': decayRate,
        'retentionHistory': retentionHistory,
      };

  factory ForgettingCurve.fromJson(Map<String, dynamic> json) {
    return ForgettingCurve(
      initialRetention: (json['initialRetention'] as num).toDouble(),
      decayRate: (json['decayRate'] as num).toDouble(),
      retentionHistory: (json['retentionHistory'] as List?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [],
    );
  }
}

/// Topic mastery with memory tracking
///
/// Represents a student's knowledge of a specific topic,
/// including mastery level, forgetting curve, and interaction history
class TopicMasteryNode {
  final String topicId;
  final String topicName;
  double masteryLevel; // 0-1 (0% to 100%)
  final List<String> prerequisites;
  final List<String> dependents;
  final List<InteractionRecord> history;
  ForgettingCurve? forgettingCurve;
  DateTime? lastReviewedAt;
  DateTime? nextOptimalReview;

  TopicMasteryNode({
    required this.topicId,
    required this.topicName,
    this.masteryLevel = 0.0,
    this.prerequisites = const [],
    this.dependents = const [],
    this.history = const [],
    this.forgettingCurve,
    this.lastReviewedAt,
    this.nextOptimalReview,
  });

  /// Calculate current predicted retention
  ///
  /// Uses forgetting curve to predict how much the student
  /// remembers RIGHT NOW (at this moment)
  double get currentRetention {
    if (forgettingCurve == null || lastReviewedAt == null) {
      return masteryLevel * 100;
    }

    return forgettingCurve!.predictRetentionAt(DateTime.now(), lastReviewedAt!);
  }

  /// Check if review is needed (retention < 70%)
  bool get needsReview => currentRetention < 70;

  /// Check if review is urgent (retention < 60%)
  bool get needsUrgentReview => currentRetention < 60;

  /// Get prerequisite mastery average
  double get prerequisiteMastery {
    if (prerequisites.isEmpty) return 1.0;
    // This will be calculated by looking up prerequisite nodes
    // For now, return 1.0 (full mastery assumed)
    return 1.0;
  }

  Map<String, dynamic> toJson() => {
        'topicId': topicId,
        'topicName': topicName,
        'masteryLevel': masteryLevel,
        'prerequisites': prerequisites,
        'dependents': dependents,
        'history': history.map((h) => h.toJson()).toList(),
        'forgettingCurve': forgettingCurve?.toJson(),
        'lastReviewedAt':
            lastReviewedAt != null ? Timestamp.fromDate(lastReviewedAt!) : null,
        'nextOptimalReview': nextOptimalReview != null
            ? Timestamp.fromDate(nextOptimalReview!)
            : null,
      };

  factory TopicMasteryNode.fromJson(Map<String, dynamic> json) {
    return TopicMasteryNode(
      topicId: json['topicId'],
      topicName: json['topicName'],
      masteryLevel: (json['masteryLevel'] as num).toDouble(),
      prerequisites: List<String>.from(json['prerequisites'] ?? []),
      dependents: List<String>.from(json['dependents'] ?? []),
      history: (json['history'] as List?)
              ?.map((h) => InteractionRecord.fromJson(h))
              .toList() ??
          [],
      forgettingCurve: json['forgettingCurve'] != null
          ? ForgettingCurve.fromJson(json['forgettingCurve'])
          : null,
      lastReviewedAt: json['lastReviewedAt'] != null
          ? (json['lastReviewedAt'] as Timestamp).toDate()
          : null,
      nextOptimalReview: json['nextOptimalReview'] != null
          ? (json['nextOptimalReview'] as Timestamp).toDate()
          : null,
    );
  }
}

/// Review recommendation
///
/// Suggests when and how to review a topic based on
/// predicted forgetting, gaps, or exam proximity
class ReviewRecommendation {
  final String topicId;
  final String topicName;
  final DateTime scheduledDate;
  final double urgency; // 0-1 (how urgent the review is)
  final ReviewType type;
  final String reason;

  ReviewRecommendation({
    required this.topicId,
    required this.topicName,
    required this.scheduledDate,
    required this.urgency,
    required this.type,
    required this.reason,
  });

  Map<String, dynamic> toJson() => {
        'topicId': topicId,
        'topicName': topicName,
        'scheduledDate': Timestamp.fromDate(scheduledDate),
        'urgency': urgency,
        'type': type.toString().split('.').last,
        'reason': reason,
      };

  factory ReviewRecommendation.fromJson(Map<String, dynamic> json) {
    return ReviewRecommendation(
      topicId: json['topicId'],
      topicName: json['topicName'],
      scheduledDate: (json['scheduledDate'] as Timestamp).toDate(),
      urgency: (json['urgency'] as num).toDouble(),
      type: ReviewType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => ReviewType.preventativeMaintenance,
      ),
      reason: json['reason'],
    );
  }
}

/// Types of review sessions
enum ReviewType {
  preventativeMaintenance, // Before forgetting occurs
  rescueReview, // After forgetting started
  surgicalReview, // Target specific gap
  confidenceBooster, // Easy review before exam
  interleavedPractice, // Mixed topics
}

/// Represents a knowledge gap
///
/// Identifies when a student has mastered an advanced topic
/// but has weak understanding of its prerequisites
class TopicGap {
  final String childTopicId;
  final String childTopicName;
  final String weakPrerequisiteId;
  final String weakPrerequisiteName;
  final double childMastery;
  final double prereqMastery;
  final GapSeverity severity;
  final double impact; // 0-100, how much this affects exam
  final String explanation;

  TopicGap({
    required this.childTopicId,
    required this.childTopicName,
    required this.weakPrerequisiteId,
    required this.weakPrerequisiteName,
    required this.childMastery,
    required this.prereqMastery,
    required this.severity,
    required this.impact,
    required this.explanation,
  });

  Map<String, dynamic> toJson() => {
        'childTopicId': childTopicId,
        'childTopicName': childTopicName,
        'weakPrerequisiteId': weakPrerequisiteId,
        'weakPrerequisiteName': weakPrerequisiteName,
        'childMastery': childMastery,
        'prereqMastery': prereqMastery,
        'severity': severity.toString().split('.').last,
        'impact': impact,
        'explanation': explanation,
      };

  factory TopicGap.fromJson(Map<String, dynamic> json) {
    return TopicGap(
      childTopicId: json['childTopicId'],
      childTopicName: json['childTopicName'],
      weakPrerequisiteId: json['weakPrerequisiteId'],
      weakPrerequisiteName: json['weakPrerequisiteName'],
      childMastery: (json['childMastery'] as num).toDouble(),
      prereqMastery: (json['prereqMastery'] as num).toDouble(),
      severity: GapSeverity.values.firstWhere(
        (e) => e.toString().split('.').last == json['severity'],
        orElse: () => GapSeverity.minor,
      ),
      impact: (json['impact'] as num).toDouble(),
      explanation: json['explanation'],
    );
  }
}

/// Severity of knowledge gaps
enum GapSeverity {
  critical, // Strong child (>85%), weak prereq (<60%)
  major, // Strong child (>75%), weak prereq (<70%)
  minor, // Moderate child, weak prereq
}

/// Emotional states during learning
enum EmotionalState {
  flow, // Optimal learning (challenge matches skill)
  frustrated, // Too hard (challenge exceeds skill)
  bored, // Too easy (skill exceeds challenge)
  neutral, // Normal state
  confident, // High mastery, performing well
  fatigued, // Tired, declining performance
  struggling, // Working hard but low accuracy
  anxious, // Nervous, uncertain
  focused, // Engaged, optimal state
}

/// Types of learning sessions
enum SessionType {
  activeRecall, // Question-first, answer-hidden
  interleaved, // Mixed topics
  mockExam, // Simulated exam
  metacognitive, // Reflection on learning
  surgicalReview, // Target specific weakness
  confidenceBooster, // Easy warm-up
}

/// Exam readiness report
///
/// Predicts exam performance based on current mastery,
/// forgetting curves, and gap analysis
class ExamReadinessReport {
  final double predictedScore; // 0-100
  final Map<String, double> confidenceInterval; // 25th, 50th, 75th percentile
  final Map<String, double> topicConfidence; // topic → confidence %
  final List<TopicGap> criticalGaps;
  final List<ReviewRecommendation> surgicalReviews;
  final Map<String, double> probabilityDistribution; // grade → probability
  final double changeFromLastWeek;
  final double readinessLevel; // 0-100

  ExamReadinessReport({
    required this.predictedScore,
    required this.confidenceInterval,
    required this.topicConfidence,
    required this.criticalGaps,
    required this.surgicalReviews,
    required this.probabilityDistribution,
    required this.changeFromLastWeek,
    required this.readinessLevel,
  });

  Map<String, dynamic> toJson() => {
        'predictedScore': predictedScore,
        'confidenceInterval': confidenceInterval,
        'topicConfidence': topicConfidence,
        'criticalGaps': criticalGaps.map((g) => g.toJson()).toList(),
        'surgicalReviews': surgicalReviews.map((r) => r.toJson()).toList(),
        'probabilityDistribution': probabilityDistribution,
        'changeFromLastWeek': changeFromLastWeek,
        'readinessLevel': readinessLevel,
      };
}
