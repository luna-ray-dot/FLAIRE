# 🎯 REVOLUTIONARY EXAM PREP - IMPLEMENTATION PLAN

## 🔥 START HERE: What We're Building

A **predictive, adaptive, intelligent** exam preparation system that:
- Predicts EXACTLY when students will forget material
- Identifies knowledge gaps before they cause failures  
- Adapts difficulty in real-time based on emotional state
- Predicts exam scores with confidence intervals
- Makes review engaging through gamification

**This isn't just spaced repetition - it's a BRAIN MODEL for each student.**

---

## 📋 PHASE 1: PREDICTIVE MEMORY MODEL (Priority: CRITICAL)

### Goal: Track and predict individual forgetting curves

### 1.1 Data Models (Day 1)

Create `lib/models/memory_model.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

/// Represents a student's interaction with content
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
      scoreAchieved: json['scoreAchieved'].toDouble(),
      timeSpentSeconds: json['timeSpentSeconds'],
      difficultyLevel: json['difficultyLevel'],
      confidenceRating: json['confidenceRating'].toDouble(),
    );
  }
}

/// Individual forgetting curve for a topic
class ForgettingCurve {
  final double initialRetention; // Retention right after learning (usually 90-100%)
  final double decayRate; // How fast retention drops (0-1, higher = faster forgetting)
  final List<double> retentionHistory; // Historical retention measurements
  
  ForgettingCurve({
    required this.initialRetention,
    required this.decayRate,
    this.retentionHistory = const [],
  });
  
  /// Predict retention at a future date
  double predictRetentionAt(DateTime futureDate, DateTime lastReviewDate) {
    final daysSinceReview = futureDate.difference(lastReviewDate).inDays;
    
    // Exponential decay: R(t) = R₀ × e^(-λt)
    // Where λ is decay rate, t is time
    final retention = initialRetention * pow(0.5, (daysSinceReview * decayRate) / 7);
    
    return retention.clamp(0, 100);
  }
  
  /// Find date when retention drops below threshold
  DateTime predictDropBelow(double threshold, DateTime lastReviewDate) {
    // Solve for t: threshold = R₀ × e^(-λt)
    // t = -ln(threshold / R₀) / λ
    
    if (initialRetention <= threshold) {
      return lastReviewDate; // Already below threshold
    }
    
    final daysUntilDrop = (-log(threshold / initialRetention) / (decayRate / 7)).ceil();
    return lastReviewDate.add(Duration(days: daysUntilDrop));
  }
  
  Map<String, dynamic> toJson() => {
    'initialRetention': initialRetention,
    'decayRate': decayRate,
    'retentionHistory': retentionHistory,
  };
  
  factory ForgettingCurve.fromJson(Map<String, dynamic> json) {
    return ForgettingCurve(
      initialRetention: json['initialRetention'].toDouble(),
      decayRate: json['decayRate'].toDouble(),
      retentionHistory: List<double>.from(json['retentionHistory'] ?? []),
    );
  }
}

/// Topic mastery with memory tracking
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
  
  Map<String, dynamic> toJson() => {
    'topicId': topicId,
    'topicName': topicName,
    'masteryLevel': masteryLevel,
    'prerequisites': prerequisites,
    'dependents': dependents,
    'history': history.map((h) => h.toJson()).toList(),
    'forgettingCurve': forgettingCurve?.toJson(),
    'lastReviewedAt': lastReviewedAt != null ? Timestamp.fromDate(lastReviewedAt!) : null,
    'nextOptimalReview': nextOptimalReview != null ? Timestamp.fromDate(nextOptimalReview!) : null,
  };
  
  factory TopicMasteryNode.fromJson(Map<String, dynamic> json) {
    return TopicMasteryNode(
      topicId: json['topicId'],
      topicName: json['topicName'],
      masteryLevel: json['masteryLevel'].toDouble(),
      prerequisites: List<String>.from(json['prerequisites'] ?? []),
      dependents: List<String>.from(json['dependents'] ?? []),
      history: (json['history'] as List?)?.map((h) => InteractionRecord.fromJson(h)).toList() ?? [],
      forgettingCurve: json['forgettingCurve'] != null ? ForgettingCurve.fromJson(json['forgettingCurve']) : null,
      lastReviewedAt: json['lastReviewedAt'] != null ? (json['lastReviewedAt'] as Timestamp).toDate() : null,
      nextOptimalReview: json['nextOptimalReview'] != null ? (json['nextOptimalReview'] as Timestamp).toDate() : null,
    );
  }
}

/// Review recommendation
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
}

enum ReviewType {
  preventativeMaintenance, // Before forgetting
  rescueReview,            // After forgetting started
  surgicalReview,          // Target specific gap
  confidenceBooster,       // Easy review before exam
  interleavedPractice,     // Mixed topics
}
```

### 1.2 Forgetting Curve Calculator (Day 2)

Create `lib/services/forgetting_curve_calculator.dart`:

```dart
import 'dart:math';
import '../models/memory_model.dart';

class ForgettingCurveCalculator {
  /// Calculate individual forgetting curve from interaction history
  ForgettingCurve calculateCurve(List<InteractionRecord> history) {
    if (history.length < 2) {
      // Not enough data, use defaults
      return ForgettingCurve(
        initialRetention: 90.0,
        decayRate: 0.15, // Default: drops to 50% in ~5 days
      );
    }
    
    // Sort by timestamp
    final sorted = List<InteractionRecord>.from(history)
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    
    // Calculate decay rate from performance over time
    final decayRates = <double>[];
    
    for (int i = 1; i < sorted.length; i++) {
      final prev = sorted[i - 1];
      final curr = sorted[i];
      
      final daysBetween = curr.timestamp.difference(prev.timestamp).inDays;
      if (daysBetween > 0) {
        final performanceDrop = prev.scoreAchieved - curr.scoreAchieved;
        final dropPerDay = performanceDrop / daysBetween;
        
        // Convert to decay rate (higher drop = higher decay)
        final decayRate = (dropPerDay / 100).abs();
        decayRates.add(decayRate);
      }
    }
    
    // Average decay rate
    final avgDecayRate = decayRates.isEmpty 
        ? 0.15 
        : decayRates.reduce((a, b) => a + b) / decayRates.length;
    
    // Initial retention (most recent performance + confidence boost)
    final lastScore = sorted.last.scoreAchieved;
    final lastConfidence = sorted.last.confidenceRating;
    final initialRetention = (lastScore * 0.7 + lastConfidence * 100 * 0.3).clamp(0, 100);
    
    return ForgettingCurve(
      initialRetention: initialRetention,
      decayRate: avgDecayRate.clamp(0.05, 0.5), // Clamp to reasonable range
      retentionHistory: sorted.map((i) => i.scoreAchieved).toList(),
    );
  }
  
  /// Update curve with new interaction
  ForgettingCurve updateCurve(
    ForgettingCurve existing,
    InteractionRecord newInteraction,
    DateTime lastReviewDate,
  ) {
    // Calculate how well prediction matched reality
    final predictedRetention = existing.predictRetentionAt(
      newInteraction.timestamp,
      lastReviewDate,
    );
    final actualRetention = newInteraction.scoreAchieved;
    
    // Adjust decay rate based on prediction error
    final predictionError = (actualRetention - predictedRetention).abs();
    final adjustmentFactor = predictionError > 20 ? 0.1 : 0.05;
    
    var newDecayRate = existing.decayRate;
    if (actualRetention < predictedRetention) {
      // Forgot faster than predicted, increase decay rate
      newDecayRate += adjustmentFactor;
    } else {
      // Remembered better than predicted, decrease decay rate
      newDecayRate -= adjustmentFactor;
    }
    
    return ForgettingCurve(
      initialRetention: newInteraction.scoreAchieved,
      decayRate: newDecayRate.clamp(0.05, 0.5),
      retentionHistory: [...existing.retentionHistory, newInteraction.scoreAchieved],
    );
  }
}
```

### 1.3 Memory Model Service (Day 3-4)

Create `lib/services/memory_model_service.dart`:

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/memory_model.dart';
import 'forgetting_curve_calculator.dart';
import '../utils/logger.dart';

class MemoryModelService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ForgettingCurveCalculator _calculator = ForgettingCurveCalculator();
  
  /// Record a new interaction
  Future<void> recordInteraction({
    required String userId,
    required String courseId,
    required String topicId,
    required InteractionRecord interaction,
  }) async {
    try {
      final nodeRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('topic_mastery')
          .doc(topicId);
      
      // Get current node
      final nodeDoc = await nodeRef.get();
      TopicMasteryNode node;
      
      if (nodeDoc.exists) {
        node = TopicMasteryNode.fromJson(nodeDoc.data()!);
      } else {
        // Create new node
        node = TopicMasteryNode(
          topicId: topicId,
          topicName: topicId, // TODO: Fetch actual name
        );
      }
      
      // Add interaction to history
      node.history.add(interaction);
      
      // Update mastery level (weighted average)
      node.masteryLevel = (node.masteryLevel * 0.7 + interaction.scoreAchieved / 100 * 0.3).clamp(0, 1);
      
      // Update forgetting curve
      if (node.forgettingCurve == null) {
        node.forgettingCurve = _calculator.calculateCurve(node.history);
      } else {
        node.forgettingCurve = _calculator.updateCurve(
          node.forgettingCurve!,
          interaction,
          node.lastReviewedAt ?? DateTime.now(),
        );
      }
      
      // Update last reviewed
      node.lastReviewedAt = DateTime.now();
      
      // Calculate next optimal review
      node.nextOptimalReview = node.forgettingCurve!.predictDropBelow(70, node.lastReviewedAt!);
      
      // Save to Firestore
      await nodeRef.set(node.toJson());
      
      Logger.info('✅ Recorded interaction for topic $topicId');
      Logger.info('   Mastery: ${(node.masteryLevel * 100).toInt()}%');
      Logger.info('   Current retention: ${node.currentRetention.toInt()}%');
      Logger.info('   Next review: ${node.nextOptimalReview}');
      
    } catch (e) {
      Logger.error('Failed to record interaction: $e');
      rethrow;
    }
  }
  
  /// Get all topics needing review
  Future<List<ReviewRecommendation>> getReviewRecommendations({
    required String userId,
    required String courseId,
    required DateTime examDate,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('topic_mastery')
          .get();
      
      final recommendations = <ReviewRecommendation>[];
      
      for (final doc in snapshot.docs) {
        final node = TopicMasteryNode.fromJson(doc.data());
        
        // Calculate predicted retention on exam day
        final predictedRetention = node.forgettingCurve?.predictRetentionAt(
          examDate,
          node.lastReviewedAt ?? DateTime.now(),
        ) ?? node.masteryLevel * 100;
        
        // If predicted retention < 80%, schedule review
        if (predictedRetention < 80) {
          final dropDate = node.forgettingCurve?.predictDropBelow(
            70,
            node.lastReviewedAt ?? DateTime.now(),
          ) ?? DateTime.now().add(Duration(days: 3));
          
          recommendations.add(ReviewRecommendation(
            topicId: node.topicId,
            topicName: node.topicName,
            scheduledDate: dropDate.subtract(Duration(days: 1)), // Review BEFORE drop
            urgency: (80 - predictedRetention) / 80,
            type: ReviewType.preventativeMaintenance,
            reason: 'Predicted retention on exam: ${predictedRetention.toInt()}%. Review before it drops further.',
          ));
        }
      }
      
      // Sort by urgency
      recommendations.sort((a, b) => b.urgency.compareTo(a.urgency));
      
      Logger.info('📋 Generated ${recommendations.length} review recommendations');
      
      return recommendations;
      
    } catch (e) {
      Logger.error('Failed to get review recommendations: $e');
      rethrow;
    }
  }
  
  /// Get topic mastery summary
  Future<Map<String, double>> getMasterySummary({
    required String userId,
    required String courseId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('topic_mastery')
          .get();
      
      final summary = <String, double>{};
      
      for (final doc in snapshot.docs) {
        final node = TopicMasteryNode.fromJson(doc.data());
        summary[node.topicName] = node.currentRetention;
      }
      
      return summary;
      
    } catch (e) {
      Logger.error('Failed to get mastery summary: $e');
      rethrow;
    }
  }
}
```

### 1.4 Integration with Flashcard System (Day 5)

Update `lib/screens/flashcard_screen.dart` to record interactions:

```dart
// After student answers flashcard
final interaction = InteractionRecord(
  timestamp: DateTime.now(),
  activityType: 'practice',
  scoreAchieved: wasCorrect ? 100.0 : 0.0,
  timeSpentSeconds: responseTime.inSeconds,
  difficultyLevel: 'medium',
  confidenceRating: await _askConfidenceRating(), // Add UI for this
);

await MemoryModelService().recordInteraction(
  userId: currentUserId,
  courseId: currentCourseId,
  topicId: flashcard.topicId,
  interaction: interaction,
);
```

### 1.5 Testing (Day 6)

Create test scenarios:
- Upload document, generate flashcards
- Practice flashcards 3-4 times over several days
- Check Firestore for forgetting curve data
- Verify review recommendations appear

---

## 📋 PHASE 2: KNOWLEDGE GRAPH & GAP DETECTION (Priority: HIGH)

### Goal: Identify weak prerequisites before they cause failures

### 2.1 Data Models (Day 7)

Add to `lib/models/memory_model.dart`:

```dart
/// Represents a knowledge gap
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
}

enum GapSeverity {
  critical,  // Strong child (>85%), weak prereq (<60%)
  major,     // Strong child (>75%), weak prereq (<70%)
  minor,     // Moderate child, weak prereq
}
```

### 2.2 Knowledge Graph Service (Day 8-9)

Create `lib/services/knowledge_graph_service.dart`:

```dart
import '../models/memory_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class KnowledgeGraphService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Build knowledge graph from topic mastery nodes
  Future<Map<String, TopicMasteryNode>> buildGraph({
    required String userId,
    required String courseId,
  }) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('courses')
        .doc(courseId)
        .collection('topic_mastery')
        .get();
    
    final graph = <String, TopicMasteryNode>{};
    
    for (final doc in snapshot.docs) {
      final node = TopicMasteryNode.fromJson(doc.data());
      graph[node.topicId] = node;
    }
    
    return graph;
  }
  
  /// Detect critical gaps (strong child, weak prerequisite)
  Future<List<TopicGap>> detectGaps({
    required String userId,
    required String courseId,
  }) async {
    final graph = await buildGraph(userId: userId, courseId: courseId);
    final gaps = <TopicGap>[];
    
    for (final node in graph.values) {
      // Check each prerequisite
      for (final prereqId in node.prerequisites) {
        final prereq = graph[prereqId];
        if (prereq == null) continue;
        
        // Critical gap: Strong child (>85%), weak prereq (<60%)
        if (node.masteryLevel > 0.85 && prereq.masteryLevel < 0.60) {
          gaps.add(TopicGap(
            childTopicId: node.topicId,
            childTopicName: node.topicName,
            weakPrerequisiteId: prereq.topicId,
            weakPrerequisiteName: prereq.topicName,
            childMastery: node.masteryLevel,
            prereqMastery: prereq.masteryLevel,
            severity: GapSeverity.critical,
            impact: _calculateImpact(node, prereq, graph),
            explanation: 'Your ${node.topicName} knowledge (${(node.masteryLevel * 100).toInt()}%) is built on weak ${prereq.topicName} foundation (${(prereq.masteryLevel * 100).toInt()}%). This will hurt exam performance!',
          ));
        }
        
        // Major gap: Strong child (>75%), weak prereq (<70%)
        else if (node.masteryLevel > 0.75 && prereq.masteryLevel < 0.70) {
          gaps.add(TopicGap(
            childTopicId: node.topicId,
            childTopicName: node.topicName,
            weakPrerequisiteId: prereq.topicId,
            weakPrerequisiteName: prereq.topicName,
            childMastery: node.masteryLevel,
            prereqMastery: prereq.masteryLevel,
            severity: GapSeverity.major,
            impact: _calculateImpact(node, prereq, graph),
            explanation: 'Review ${prereq.topicName} to strengthen ${node.topicName} understanding.',
          ));
        }
      }
    }
    
    // Sort by impact
    gaps.sort((a, b) => b.impact.compareTo(a.impact));
    
    return gaps;
  }
  
  /// Calculate how much this gap will hurt exam performance
  double _calculateImpact(
    TopicMasteryNode child,
    TopicMasteryNode prereq,
    Map<String, TopicMasteryNode> graph,
  ) {
    // Count how many topics depend on this weak prereq
    final dependentCount = _countAllDependents(prereq.topicId, graph);
    
    // Weight by coverage and weakness
    final coverage = dependentCount / graph.length;
    final weakness = 0.70 - prereq.masteryLevel;
    
    return (coverage * weakness * 100).clamp(0, 100);
  }
  
  /// Recursively count all dependents
  int _countAllDependents(String topicId, Map<String, TopicMasteryNode> graph) {
    var count = 0;
    for (final node in graph.values) {
      if (node.prerequisites.contains(topicId)) {
        count++;
        count += _countAllDependents(node.topicId, graph);
      }
    }
    return count;
  }
}
```

### 2.3 Integration with Review System (Day 10)

Update review recommendations to prioritize gaps:

```dart
// In MemoryModelService
final gaps = await KnowledgeGraphService().detectGaps(
  userId: userId,
  courseId: courseId,
);

// Add surgical reviews for gaps
for (final gap in gaps.where((g) => g.severity == GapSeverity.critical)) {
  recommendations.add(ReviewRecommendation(
    topicId: gap.weakPrerequisiteId,
    topicName: gap.weakPrerequisiteName,
    scheduledDate: DateTime.now().add(Duration(days: 1)), // URGENT
    urgency: gap.impact / 100,
    type: ReviewType.surgicalReview,
    reason: gap.explanation,
  ));
}
```

---

## 📋 PHASE 3: EXAM SIMULATION & SCORE PREDICTION (Priority: HIGH)

### Goal: Predict exam scores and generate progressive mocks

[Continue with phases 3-6 following same detailed structure...]

---

## 🎯 IMMEDIATE NEXT STEPS

1. **Day 1-2**: Implement data models and forgetting curve calculator
2. **Day 3-5**: Build MemoryModelService and integrate with flashcards
3. **Day 6**: Test with real usage, verify predictions
4. **Day 7-10**: Implement knowledge graph and gap detection
5. **Day 11-14**: Build exam simulator and score predictor

**Start with Phase 1 - it's the foundation for everything else!**

---

Generated: January 13, 2026
Status: Ready to implement immediately
Priority: CRITICAL - This will be a game-changer
