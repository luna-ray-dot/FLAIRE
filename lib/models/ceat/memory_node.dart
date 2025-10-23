import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Node in the memory graph representing a concept
class MemoryNode {
  final String userId;
  final String conceptId;
  final String conceptName;
  final String? subject;
  final DateTime firstExposure;
  final DateTime lastReview;
  final int exposureCount;
  final List<double> performanceHistory; // 0.0-1.0 for each exposure
  final double currentMastery; // Weighted average
  final ForgettingCurve forgettingCurve;
  final DateTime nextReviewDate;
  final List<String> relatedConceptIds; // Connected concepts
  final List<String> prerequisiteIds; // Prerequisites needed

  const MemoryNode({
    required this.userId,
    required this.conceptId,
    required this.conceptName,
    this.subject,
    required this.firstExposure,
    required this.lastReview,
    required this.exposureCount,
    required this.performanceHistory,
    required this.currentMastery,
    required this.forgettingCurve,
    required this.nextReviewDate,
    this.relatedConceptIds = const [],
    this.prerequisiteIds = const [],
  });

  /// Check if concept is mastered (>90% consistently)
  bool get isMastered {
    if (performanceHistory.length < 3) return false;
    final recentScores = performanceHistory.sublist(
      max(0, performanceHistory.length - 3),
    );
    return recentScores.every((score) => score >= 0.9);
  }

  /// Check if concept needs review
  bool get needsReview {
    return DateTime.now().isAfter(nextReviewDate);
  }

  /// Check if concept is weak (struggling)
  bool get isWeak {
    return currentMastery < 0.6 && exposureCount >= 2;
  }

  /// Get days until next review
  int get daysUntilReview {
    return nextReviewDate.difference(DateTime.now()).inDays;
  }

  /// Firebase serialization
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'conceptId': conceptId,
      'conceptName': conceptName,
      'subject': subject,
      'firstExposure': Timestamp.fromDate(firstExposure),
      'lastReview': Timestamp.fromDate(lastReview),
      'exposureCount': exposureCount,
      'performanceHistory': performanceHistory,
      'currentMastery': currentMastery,
      'forgettingCurve': forgettingCurve.toMap(),
      'nextReviewDate': Timestamp.fromDate(nextReviewDate),
      'relatedConceptIds': relatedConceptIds,
      'prerequisiteIds': prerequisiteIds,
    };
  }

  /// Deserialize from Firestore
  factory MemoryNode.fromMap(Map<String, dynamic> map) {
    return MemoryNode(
      userId: map['userId'] as String,
      conceptId: map['conceptId'] as String,
      conceptName: map['conceptName'] as String,
      subject: map['subject'] as String?,
      firstExposure: (map['firstExposure'] as Timestamp).toDate(),
      lastReview: (map['lastReview'] as Timestamp).toDate(),
      exposureCount: map['exposureCount'] as int,
      performanceHistory: List<double>.from(
        (map['performanceHistory'] as List).map((e) => (e as num).toDouble()),
      ),
      currentMastery: (map['currentMastery'] as num).toDouble(),
      forgettingCurve: ForgettingCurve.fromMap(map['forgettingCurve']),
      nextReviewDate: (map['nextReviewDate'] as Timestamp).toDate(),
      relatedConceptIds: List<String>.from(map['relatedConceptIds'] ?? []),
      prerequisiteIds: List<String>.from(map['prerequisiteIds'] ?? []),
    );
  }

  /// Copy with changes
  MemoryNode copyWith({
    String? userId,
    String? conceptId,
    String? conceptName,
    String? subject,
    DateTime? firstExposure,
    DateTime? lastReview,
    int? exposureCount,
    List<double>? performanceHistory,
    double? currentMastery,
    ForgettingCurve? forgettingCurve,
    DateTime? nextReviewDate,
    List<String>? relatedConceptIds,
    List<String>? prerequisiteIds,
  }) {
    return MemoryNode(
      userId: userId ?? this.userId,
      conceptId: conceptId ?? this.conceptId,
      conceptName: conceptName ?? this.conceptName,
      subject: subject ?? this.subject,
      firstExposure: firstExposure ?? this.firstExposure,
      lastReview: lastReview ?? this.lastReview,
      exposureCount: exposureCount ?? this.exposureCount,
      performanceHistory: performanceHistory ?? this.performanceHistory,
      currentMastery: currentMastery ?? this.currentMastery,
      forgettingCurve: forgettingCurve ?? this.forgettingCurve,
      nextReviewDate: nextReviewDate ?? this.nextReviewDate,
      relatedConceptIds: relatedConceptIds ?? this.relatedConceptIds,
      prerequisiteIds: prerequisiteIds ?? this.prerequisiteIds,
    );
  }

  @override
  String toString() {
    return 'MemoryNode($conceptName, mastery: ${(currentMastery * 100).toStringAsFixed(0)}%, exposures: $exposureCount)';
  }
}

/// Ebbinghaus forgetting curve model
class ForgettingCurve {
  final double initialRetention; // R0 (usually 1.0)
  final double decayRate; // k (personalized, 0.1-2.0)
  final List<RetentionDataPoint> dataPoints;

  const ForgettingCurve({
    required this.initialRetention,
    required this.decayRate,
    required this.dataPoints,
  });

  /// Initialize default forgetting curve
  factory ForgettingCurve.initial() {
    return const ForgettingCurve(
      initialRetention: 1.0,
      decayRate: 0.5, // Default decay
      dataPoints: [],
    );
  }

  /// Calculate predicted retention after t days
  /// Formula: R(t) = R0 * e^(-kt)
  double predictRetention(int days) {
    return initialRetention * exp(-decayRate * days);
  }

  /// Check if retention is below threshold
  bool isBelow(double threshold, int days) {
    return predictRetention(days) < threshold;
  }

  Map<String, dynamic> toMap() {
    return {
      'initialRetention': initialRetention,
      'decayRate': decayRate,
      'dataPoints': dataPoints.map((d) => d.toMap()).toList(),
    };
  }

  factory ForgettingCurve.fromMap(Map<String, dynamic> map) {
    return ForgettingCurve(
      initialRetention: (map['initialRetention'] as num).toDouble(),
      decayRate: (map['decayRate'] as num).toDouble(),
      dataPoints: (map['dataPoints'] as List)
          .map((d) => RetentionDataPoint.fromMap(d))
          .toList(),
    );
  }
}

/// Data point for forgetting curve fitting
class RetentionDataPoint {
  final int daysAfterExposure;
  final double retentionScore; // 0.0-1.0

  const RetentionDataPoint({
    required this.daysAfterExposure,
    required this.retentionScore,
  });

  Map<String, dynamic> toMap() {
    return {
      'days': daysAfterExposure,
      'retention': retentionScore,
    };
  }

  factory RetentionDataPoint.fromMap(Map<String, dynamic> map) {
    return RetentionDataPoint(
      daysAfterExposure: map['days'] as int,
      retentionScore: (map['retention'] as num).toDouble(),
    );
  }
}

/// Concept due for review
class ReviewConcept {
  final String conceptId;
  final String conceptName;
  final String? subject;
  final double currentMastery;
  final DateTime lastReview;
  final int exposureCount;
  final double priority; // Higher = more urgent

  const ReviewConcept({
    required this.conceptId,
    required this.conceptName,
    this.subject,
    required this.currentMastery,
    required this.lastReview,
    required this.exposureCount,
    required this.priority,
  });

  /// Get urgency level
  String get urgencyLevel {
    if (priority > 10) return 'Critical';
    if (priority > 5) return 'High';
    if (priority > 2) return 'Medium';
    return 'Low';
  }

  @override
  String toString() {
    return 'ReviewConcept($conceptName, priority: ${priority.toStringAsFixed(1)}, urgency: $urgencyLevel)';
  }
}

/// Cross-subject concept relationship
class ConceptRelation {
  final String fromConceptId;
  final String toConceptId;
  final RelationType relationType;
  final double strength; // 0.0-1.0

  const ConceptRelation({
    required this.fromConceptId,
    required this.toConceptId,
    required this.relationType,
    required this.strength,
  });

  Map<String, dynamic> toMap() {
    return {
      'fromConceptId': fromConceptId,
      'toConceptId': toConceptId,
      'relationType': relationType.name,
      'strength': strength,
    };
  }

  factory ConceptRelation.fromMap(Map<String, dynamic> map) {
    return ConceptRelation(
      fromConceptId: map['fromConceptId'] as String,
      toConceptId: map['toConceptId'] as String,
      relationType: RelationType.values.firstWhere(
        (r) => r.name == map['relationType'],
        orElse: () => RelationType.related,
      ),
      strength: (map['strength'] as num).toDouble(),
    );
  }
}

/// Types of concept relationships
enum RelationType {
  prerequisite, // Must learn A before B
  related, // Similar concepts
  application, // B applies concept A
  contrast, // Opposite/contrasting concepts
}
