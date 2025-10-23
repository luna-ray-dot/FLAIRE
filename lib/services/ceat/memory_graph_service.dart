import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/ceat/memory_node.dart';

/// Service for memory retention tracking with spaced repetition
class MemoryGraphService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Record concept exposure and update memory graph
  Future<void> recordConceptExposure({
    required String userId,
    required String conceptId,
    required String conceptName,
    String? subject,
    required bool understood,
    required double performanceScore, // 0.0-1.0
    List<String>? relatedConceptIds,
    List<String>? prerequisiteIds,
  }) async {
    try {
      final docId = '${userId}_$conceptId';
      final memoryRef = _firestore.collection('memory_graph').doc(docId);

      final doc = await memoryRef.get();

      if (!doc.exists) {
        // First exposure - create new memory node
        await _createNewMemoryNode(
          docId: docId,
          userId: userId,
          conceptId: conceptId,
          conceptName: conceptName,
          subject: subject,
          performanceScore: performanceScore,
          relatedConceptIds: relatedConceptIds,
          prerequisiteIds: prerequisiteIds,
        );
      } else {
        // Update existing memory node
        await _updateMemoryNode(
          docId: docId,
          existingData: doc.data()!,
          performanceScore: performanceScore,
        );
      }
    } catch (e) {
      print('Error recording concept exposure: $e');
    }
  }

  /// Create new memory node for first exposure
  Future<void> _createNewMemoryNode({
    required String docId,
    required String userId,
    required String conceptId,
    required String conceptName,
    String? subject,
    required double performanceScore,
    List<String>? relatedConceptIds,
    List<String>? prerequisiteIds,
  }) async {
    final now = Timestamp.now();
    final nextReview = _calculateNextReview(1, performanceScore);

    await _firestore.collection('memory_graph').doc(docId).set({
      'userId': userId,
      'conceptId': conceptId,
      'conceptName': conceptName,
      'subject': subject,
      'firstExposure': now,
      'lastReview': now,
      'exposureCount': 1,
      'performanceHistory': [performanceScore],
      'currentMastery': performanceScore,
      'forgettingCurve': _initializeForgettingCurve(),
      'nextReviewDate': Timestamp.fromDate(nextReview),
      'relatedConceptIds': relatedConceptIds ?? [],
      'prerequisiteIds': prerequisiteIds ?? [],
    });
  }

  /// Update existing memory node
  Future<void> _updateMemoryNode({
    required String docId,
    required Map<String, dynamic> existingData,
    required double performanceScore,
  }) async {
    final exposureCount = (existingData['exposureCount'] as int) + 1;
    final performanceHistory = List<double>.from(
      (existingData['performanceHistory'] as List)
          .map((e) => (e as num).toDouble()),
    );
    performanceHistory.add(performanceScore);

    // Calculate new mastery using weighted average (recent scores matter more)
    final currentMastery = _calculateMastery(performanceHistory);

    // Update forgetting curve with new data point
    final forgettingCurve = _updateForgettingCurve(
      previous: Map<String, dynamic>.from(existingData['forgettingCurve']),
      newScore: performanceScore,
      daysSinceLastReview: _daysSince(
        (existingData['lastReview'] as Timestamp).toDate(),
      ),
    );

    // Calculate next review date using SM-2 algorithm
    final nextReview = _calculateNextReview(exposureCount, currentMastery);

    await _firestore.collection('memory_graph').doc(docId).update({
      'lastReview': Timestamp.now(),
      'exposureCount': exposureCount,
      'performanceHistory': performanceHistory,
      'currentMastery': currentMastery,
      'forgettingCurve': forgettingCurve,
      'nextReviewDate': Timestamp.fromDate(nextReview),
    });
  }

  /// Calculate next review date using SM-2 Spaced Repetition Algorithm
  /// Based on SuperMemo SM-2: https://www.supermemo.com/en/blog/application-of-a-computer-to-improve-the-results-obtained-in-working-with-the-supermemo-method
  DateTime _calculateNextReview(int exposureCount, double mastery) {
    double intervalDays;

    // SM-2 Algorithm stages
    if (exposureCount == 1) {
      // First review: 1 day
      intervalDays = 1;
    } else if (exposureCount == 2) {
      // Second review: 6 days
      intervalDays = 6;
    } else {
      // Subsequent reviews: calculate based on ease factor

      // Ease Factor (EF) calculation
      // EF = 1.3 + (mastery * 1.7) → range: 1.3 to 3.0
      // Higher mastery = easier recall = longer interval
      final easeFactor = 1.3 + (mastery * 1.7);

      // Get previous interval
      final previousInterval = _getPreviousInterval(exposureCount - 1);

      // New interval = previous * ease factor
      intervalDays = previousInterval * easeFactor;
    }

    // Apply mastery multiplier for fine-tuning
    if (mastery < 0.6) {
      // Struggling - review sooner
      intervalDays *= 0.5;
    } else if (mastery > 0.9) {
      // Mastered - can wait longer
      intervalDays *= 1.5;
    }

    // Cap interval between 1 and 120 days
    intervalDays = intervalDays.clamp(1.0, 120.0);

    // Calculate next review date
    return DateTime.now().add(Duration(days: intervalDays.round()));
  }

  /// Get interval for a given exposure count (SM-2 sequence)
  double _getPreviousInterval(int exposureCount) {
    if (exposureCount == 1) return 1.0;
    if (exposureCount == 2) return 6.0;

    // For n >= 3: exponential growth
    // I(n) = I(n-1) * 2
    return 6.0 * pow(2, exposureCount - 2).toDouble();
  }

  /// Initialize forgetting curve for new concept
  Map<String, dynamic> _initializeForgettingCurve() {
    return {
      'initialRetention': 1.0,
      'decayRate': 0.5, // Default decay, will be personalized
      'dataPoints': [],
    };
  }

  /// Update forgetting curve with new data point
  /// Uses Ebbinghaus exponential decay model: R(t) = R0 * e^(-kt)
  Map<String, dynamic> _updateForgettingCurve({
    required Map<String, dynamic> previous,
    required double newScore,
    required int daysSinceLastReview,
  }) {
    final dataPoints =
        List<Map<String, dynamic>>.from(previous['dataPoints'] ?? []);

    // Add new data point
    dataPoints.add({
      'days': daysSinceLastReview,
      'retention': newScore,
    });

    // Calculate personalized decay rate using curve fitting
    final decayRate = _calculateDecayRate(dataPoints);

    return {
      'initialRetention': previous['initialRetention'] ?? 1.0,
      'decayRate': decayRate,
      'dataPoints': dataPoints,
    };
  }

  /// Calculate decay rate from data points using exponential regression
  /// Fits R(t) = R0 * e^(-kt) to find optimal k
  double _calculateDecayRate(List<Map<String, dynamic>> dataPoints) {
    if (dataPoints.length < 3) {
      return 0.5; // Default decay rate
    }

    // Simplified exponential decay fitting
    // Using linear regression on log-transformed data
    // ln(R) = ln(R0) - kt  →  y = a + bx
    // Where k = -b (slope)

    double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;
    int validPoints = 0;

    for (final point in dataPoints) {
      final x = (point['days'] as int).toDouble();
      final retention = (point['retention'] as num).toDouble();

      if (retention > 0) {
        final y = log(retention);
        sumX += x;
        sumY += y;
        sumXY += x * y;
        sumX2 += x * x;
        validPoints++;
      }
    }

    if (validPoints < 2) return 0.5;

    // Calculate slope (b) using least squares
    // b = (n*sumXY - sumX*sumY) / (n*sumX2 - sumX^2)
    final n = validPoints.toDouble();
    final slope = (n * sumXY - sumX * sumY) / (n * sumX2 - sumX * sumX);

    // Decay rate k = -slope (make positive)
    final decayRate = -slope;

    // Clamp to reasonable range
    return decayRate.clamp(0.1, 2.0);
  }

  /// Calculate mastery score using weighted average
  /// Recent performance matters more than old performance
  double _calculateMastery(List<double> performanceHistory) {
    if (performanceHistory.isEmpty) return 0.0;
    if (performanceHistory.length == 1) return performanceHistory.first;

    double weightedSum = 0.0;
    double totalWeight = 0.0;

    // Exponential weighting: recent scores get exponentially higher weight
    for (int i = 0; i < performanceHistory.length; i++) {
      // Weight grows exponentially: 1.5^i
      final weight = pow(1.5, i).toDouble();
      weightedSum += performanceHistory[i] * weight;
      totalWeight += weight;
    }

    return (weightedSum / totalWeight).clamp(0.0, 1.0);
  }

  /// Get concepts due for review
  Future<List<ReviewConcept>> getConceptsDueForReview(String userId) async {
    try {
      final query = await _firestore
          .collection('memory_graph')
          .where('userId', isEqualTo: userId)
          .where('nextReviewDate', isLessThanOrEqualTo: Timestamp.now())
          .get();

      final concepts = query.docs.map((doc) {
        final data = doc.data();
        return ReviewConcept(
          conceptId: data['conceptId'] as String,
          conceptName: data['conceptName'] as String,
          subject: data['subject'] as String?,
          currentMastery: (data['currentMastery'] as num).toDouble(),
          lastReview: (data['lastReview'] as Timestamp).toDate(),
          exposureCount: data['exposureCount'] as int,
          priority: _calculatePriority(data),
        );
      }).toList();

      // Sort by priority (highest first)
      concepts.sort((a, b) => b.priority.compareTo(a.priority));

      return concepts.take(20).toList(); // Return top 20
    } catch (e) {
      print('Error getting concepts due for review: $e');
      return [];
    }
  }

  /// Calculate review priority
  /// Higher priority = more urgent to review
  double _calculatePriority(Map<String, dynamic> data) {
    final mastery = (data['currentMastery'] as num).toDouble();
    final nextReviewDate = (data['nextReviewDate'] as Timestamp).toDate();
    final now = DateTime.now();

    // Days overdue (negative = future, positive = overdue)
    final daysOverdue = now.difference(nextReviewDate).inDays.toDouble();

    // Priority formula:
    // priority = (1 - mastery) * max(daysOverdue, 0) + urgency_bonus
    // - Low mastery concepts get higher priority
    // - More overdue concepts get higher priority
    // - Add bonus for very overdue items

    double priority = (1 - mastery) * max(daysOverdue, 0);

    // Urgency bonus for very overdue items
    if (daysOverdue > 7) {
      priority *= 2; // Double priority if week overdue
    }

    return priority;
  }

  /// Get memory statistics for user
  Future<MemoryStats> getMemoryStats(String userId) async {
    try {
      final query = await _firestore
          .collection('memory_graph')
          .where('userId', isEqualTo: userId)
          .get();

      if (query.docs.isEmpty) {
        return MemoryStats.empty();
      }

      int totalConcepts = query.size;
      int masteredConcepts = 0;
      int weakConcepts = 0;
      int dueForReview = 0;
      double avgMastery = 0.0;

      for (final doc in query.docs) {
        final data = doc.data();
        final mastery = (data['currentMastery'] as num).toDouble();
        final nextReview = (data['nextReviewDate'] as Timestamp).toDate();

        avgMastery += mastery;

        if (mastery >= 0.9) {
          masteredConcepts++;
        }

        if (mastery < 0.6) {
          weakConcepts++;
        }

        if (nextReview.isBefore(DateTime.now())) {
          dueForReview++;
        }
      }

      avgMastery = avgMastery / totalConcepts;

      return MemoryStats(
        totalConcepts: totalConcepts,
        masteredConcepts: masteredConcepts,
        weakConcepts: weakConcepts,
        dueForReview: dueForReview,
        averageMastery: avgMastery,
      );
    } catch (e) {
      print('Error getting memory stats: $e');
      return MemoryStats.empty();
    }
  }

  /// Find related concepts across subjects
  Future<List<String>> findRelatedConcepts({
    required String userId,
    required String conceptId,
  }) async {
    try {
      final docId = '${userId}_$conceptId';
      final doc = await _firestore.collection('memory_graph').doc(docId).get();

      if (!doc.exists) return [];

      final data = doc.data()!;
      return List<String>.from(data['relatedConceptIds'] ?? []);
    } catch (e) {
      print('Error finding related concepts: $e');
      return [];
    }
  }

  /// Link concepts together (for cross-subject learning)
  Future<void> linkConcepts({
    required String userId,
    required String fromConceptId,
    required String toConceptId,
    required RelationType relationType,
  }) async {
    try {
      final fromDocId = '${userId}_$fromConceptId';
      final fromDoc =
          await _firestore.collection('memory_graph').doc(fromDocId).get();

      if (!fromDoc.exists) return;

      final data = fromDoc.data()!;
      final relatedIds = List<String>.from(data['relatedConceptIds'] ?? []);

      if (!relatedIds.contains(toConceptId)) {
        relatedIds.add(toConceptId);

        await _firestore.collection('memory_graph').doc(fromDocId).update({
          'relatedConceptIds': relatedIds,
        });
      }

      // Also create relation document for querying
      await _firestore.collection('concept_relations').add({
        'userId': userId,
        'fromConceptId': fromConceptId,
        'toConceptId': toConceptId,
        'relationType': relationType.name,
        'strength': 1.0,
        'createdAt': Timestamp.now(),
      });
    } catch (e) {
      print('Error linking concepts: $e');
    }
  }

  /// Get memory node details
  Future<MemoryNode?> getMemoryNode({
    required String userId,
    required String conceptId,
  }) async {
    try {
      final docId = '${userId}_$conceptId';
      final doc = await _firestore.collection('memory_graph').doc(docId).get();

      if (!doc.exists) return null;

      return MemoryNode.fromMap(doc.data()!);
    } catch (e) {
      print('Error getting memory node: $e');
      return null;
    }
  }

  /// Helper: Calculate days since date
  int _daysSince(DateTime date) {
    return DateTime.now().difference(date).inDays;
  }
}

/// Memory statistics for a user
class MemoryStats {
  final int totalConcepts;
  final int masteredConcepts;
  final int weakConcepts;
  final int dueForReview;
  final double averageMastery;

  const MemoryStats({
    required this.totalConcepts,
    required this.masteredConcepts,
    required this.weakConcepts,
    required this.dueForReview,
    required this.averageMastery,
  });

  factory MemoryStats.empty() {
    return const MemoryStats(
      totalConcepts: 0,
      masteredConcepts: 0,
      weakConcepts: 0,
      dueForReview: 0,
      averageMastery: 0,
    );
  }

  /// Mastery percentage
  double get masteryPercentage {
    if (totalConcepts == 0) return 0;
    return (masteredConcepts / totalConcepts * 100);
  }

  /// Weak concepts percentage
  double get weakPercentage {
    if (totalConcepts == 0) return 0;
    return (weakConcepts / totalConcepts * 100);
  }

  @override
  String toString() {
    return 'MemoryStats(total: $totalConcepts, mastered: $masteredConcepts, weak: $weakConcepts, due: $dueForReview, avgMastery: ${(averageMastery * 100).toStringAsFixed(0)}%)';
  }
}
