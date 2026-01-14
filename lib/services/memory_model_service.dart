import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/memory_model.dart';
import 'forgetting_curve_calculator.dart';
import '../utils/logger.dart';

/// Core service for tracking memory and predicting forgetting
///
/// This service:
/// - Records every student interaction with content
/// - Builds individual forgetting curves for each topic
/// - Predicts when forgetting will occur
/// - Schedules preventative reviews
/// - Tracks mastery over time
class MemoryModelService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ForgettingCurveCalculator _calculator = ForgettingCurveCalculator();

  /// Record a new interaction with a topic
  ///
  /// Call this every time a student:
  /// - Learns new content
  /// - Practices flashcards
  /// - Takes a quiz
  /// - Reviews material
  Future<void> recordInteraction({
    required String userId,
    required String courseId,
    required String topicId,
    required InteractionRecord interaction,
  }) async {
    try {
      Logger.info('📝 Recording interaction for topic: $topicId');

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
        Logger.info(
            '   Found existing node with ${node.history.length} prior interactions');
      } else {
        // Create new node - fetch actual topic name from flashcard data
        final topicName = await _fetchTopicName(userId, courseId, topicId);
        node = TopicMasteryNode(
          topicId: topicId,
          topicName: topicName,
        );
        Logger.info('   Creating new mastery node for topic: $topicName');
      }

      // Add interaction to history
      final updatedHistory = [...node.history, interaction];
      node.history.clear();
      node.history.addAll(updatedHistory);

      // Update mastery level (weighted average: 70% old, 30% new)
      final newMasteryContribution = interaction.scoreAchieved / 100 * 0.3;
      final oldMasteryContribution = node.masteryLevel * 0.7;
      node.masteryLevel =
          (oldMasteryContribution + newMasteryContribution).clamp(0.0, 1.0);

      // Update or create forgetting curve
      if (node.forgettingCurve == null) {
        node.forgettingCurve = _calculator.calculateCurve(node.history);
      } else {
        node.forgettingCurve = _calculator.updateCurve(
          node.forgettingCurve!,
          interaction,
          node.lastReviewedAt ?? DateTime.now(),
        );
      }

      // Update last reviewed timestamp
      node.lastReviewedAt = DateTime.now();

      // Calculate next optimal review (when retention drops below 70%)
      if (node.forgettingCurve != null) {
        node.nextOptimalReview =
            node.forgettingCurve!.predictDropBelow(70, node.lastReviewedAt!);
      }

      // Save to Firestore
      await nodeRef.set(node.toJson());

      Logger.info('✅ Interaction recorded successfully');
      Logger.info('   Mastery: ${(node.masteryLevel * 100).toInt()}%');
      Logger.info('   Current retention: ${node.currentRetention.toInt()}%');
      Logger.info('   Next review: ${node.nextOptimalReview}');
    } catch (e, stackTrace) {
      Logger.error('Failed to record interaction: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get all topics needing review
  ///
  /// Returns recommendations for topics that:
  /// - Have retention below 70%
  /// - Will drop below 70% before exam
  /// - Are urgent (retention < 60%)
  Future<List<ReviewRecommendation>> getReviewRecommendations({
    required String userId,
    required String courseId,
    required DateTime examDate,
    double urgencyThreshold = 70.0,
  }) async {
    try {
      Logger.info('🔍 Generating review recommendations for course: $courseId');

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

        // Skip if never reviewed
        if (node.lastReviewedAt == null || node.forgettingCurve == null) {
          continue;
        }

        // Calculate predicted retention on exam day
        final predictedRetention = node.forgettingCurve!.predictRetentionAt(
          examDate,
          node.lastReviewedAt!,
        );

        // If predicted retention < threshold, schedule review
        if (predictedRetention < urgencyThreshold) {
          final dropDate = node.forgettingCurve!.predictDropBelow(
            urgencyThreshold,
            node.lastReviewedAt!,
          );

          // Determine urgency (0-1 scale)
          final urgency =
              (urgencyThreshold - predictedRetention) / urgencyThreshold;

          // Determine type
          final type = urgency > 0.5
              ? ReviewType.rescueReview
              : ReviewType.preventativeMaintenance;

          recommendations.add(ReviewRecommendation(
            topicId: node.topicId,
            topicName: node.topicName,
            scheduledDate:
                dropDate.subtract(Duration(days: 1)), // Review BEFORE drop
            urgency: urgency,
            type: type,
            reason:
                'Predicted retention on exam: ${predictedRetention.toInt()}%. Review before it drops further.',
          ));
        }
      }

      // Sort by urgency (most urgent first)
      recommendations.sort((a, b) => b.urgency.compareTo(a.urgency));

      Logger.info(
          '📋 Generated ${recommendations.length} review recommendations');
      if (recommendations.isNotEmpty) {
        Logger.info(
            '   Most urgent: ${recommendations.first.topicName} (urgency: ${(recommendations.first.urgency * 100).toInt()}%)');
      }

      return recommendations;
    } catch (e, stackTrace) {
      Logger.error('Failed to get review recommendations: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get topic mastery summary
  ///
  /// Returns current retention percentage for all topics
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
    } catch (e, stackTrace) {
      Logger.error('Failed to get mastery summary: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get detailed mastery node for a topic
  ///
  /// Returns complete information about student's knowledge of this topic
  Future<TopicMasteryNode?> getTopicMastery({
    required String userId,
    required String courseId,
    required String topicId,
  }) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('topic_mastery')
          .doc(topicId)
          .get();

      if (!doc.exists) return null;

      return TopicMasteryNode.fromJson(doc.data()!);
    } catch (e) {
      Logger.error('Failed to get topic mastery: $e');
      rethrow;
    }
  }

  /// Calculate overall course retention
  ///
  /// Weighted average of all topics, weighted by importance/coverage
  Future<double> calculateCourseRetention({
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

      if (snapshot.docs.isEmpty) return 0.0;

      var totalRetention = 0.0;
      var count = 0;

      for (final doc in snapshot.docs) {
        final node = TopicMasteryNode.fromJson(doc.data());
        totalRetention += node.currentRetention;
        count++;
      }

      return totalRetention / count;
    } catch (e) {
      Logger.error('Failed to calculate course retention: $e');
      rethrow;
    }
  }

  /// Predict exam readiness
  ///
  /// Estimates how prepared the student will be on exam day
  Future<double> predictExamReadiness({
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

      if (snapshot.docs.isEmpty) return 0.0;

      var totalPredictedRetention = 0.0;
      var count = 0;

      for (final doc in snapshot.docs) {
        final node = TopicMasteryNode.fromJson(doc.data());

        if (node.forgettingCurve != null && node.lastReviewedAt != null) {
          final predictedRetention = node.forgettingCurve!.predictRetentionAt(
            examDate,
            node.lastReviewedAt!,
          );
          totalPredictedRetention += predictedRetention;
          count++;
        } else {
          // No curve yet, use current mastery
          totalPredictedRetention += node.masteryLevel * 100;
          count++;
        }
      }

      final averageRetention = totalPredictedRetention / count;

      Logger.info('🎯 Exam readiness prediction:');
      Logger.info(
          '   Average predicted retention: ${averageRetention.toInt()}%');
      Logger.info('   Topics analyzed: $count');

      return averageRetention;
    } catch (e) {
      Logger.error('Failed to predict exam readiness: $e');
      rethrow;
    }
  }

  /// Get topics most at risk of forgetting
  ///
  /// Returns topics with lowest predicted retention
  Future<List<TopicMasteryNode>> getRiskiestTopics({
    required String userId,
    required String courseId,
    required DateTime targetDate,
    int limit = 5,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .collection('topic_mastery')
          .get();

      final nodes = snapshot.docs
          .map((doc) => TopicMasteryNode.fromJson(doc.data()))
          .toList();

      // Sort by predicted retention on target date
      nodes.sort((a, b) {
        final aRetention = a.forgettingCurve?.predictRetentionAt(
              targetDate,
              a.lastReviewedAt ?? DateTime.now(),
            ) ??
            a.masteryLevel * 100;

        final bRetention = b.forgettingCurve?.predictRetentionAt(
              targetDate,
              b.lastReviewedAt ?? DateTime.now(),
            ) ??
            b.masteryLevel * 100;

        return aRetention.compareTo(bRetention);
      });

      return nodes.take(limit).toList();
    } catch (e) {
      Logger.error('Failed to get riskiest topics: $e');
      rethrow;
    }
  }

  /// Delete mastery data (for testing/reset)
  Future<void> resetMasteryData({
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

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }

      Logger.info('🗑️ Reset mastery data for course: $courseId');
    } catch (e) {
      Logger.error('Failed to reset mastery data: $e');
      rethrow;
    }
  }

  /// Fetch actual topic name from flashcard data
  ///
  /// Searches for flashcards with matching topicId and extracts the topic name
  Future<String> _fetchTopicName(
      String userId, String courseId, String topicId) async {
    try {
      // Try to find flashcards with this topic
      final flashcardsQuery = await _firestore
          .collection('flashcards')
          .doc(userId)
          .collection('cards')
          .where('topic', isEqualTo: topicId)
          .limit(1)
          .get();

      if (flashcardsQuery.docs.isNotEmpty) {
        // Use the topic field as the name
        final cardData = flashcardsQuery.docs.first.data();
        return cardData['topic'] as String? ?? topicId;
      }

      // Try alternative: search in user's courses collection
      final courseDoc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('courses')
          .doc(courseId)
          .get();

      if (courseDoc.exists) {
        final courseData = courseDoc.data();
        if (courseData != null) {
          // Check if course has topics list with names
          final topics = courseData['topics'] as List?;
          if (topics != null) {
            for (final topic in topics) {
              if (topic is Map<String, dynamic>) {
                if (topic['id'] == topicId || topic['topicId'] == topicId) {
                  return topic['name'] as String? ?? topicId;
                }
              }
            }
          }
        }
      }

      // Fallback: Use topicId but make it more readable
      // Convert snake_case or camelCase to Title Case
      return _formatTopicId(topicId);
    } catch (e) {
      Logger.warning('Failed to fetch topic name for $topicId: $e');
      return _formatTopicId(topicId);
    }
  }

  /// Format topicId into a more readable name
  /// Converts "cell_biology" -> "Cell Biology" or "cellBiology" -> "Cell Biology"
  String _formatTopicId(String topicId) {
    // Replace underscores and split on camelCase
    final words = topicId
        .replaceAll('_', ' ')
        .replaceAllMapped(
          RegExp(r'([a-z])([A-Z])'),
          (match) => '${match.group(1)} ${match.group(2)}',
        )
        .split(' ');

    // Capitalize first letter of each word
    return words
        .map((word) =>
            word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}
