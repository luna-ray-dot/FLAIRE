import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'advanced_analytics_service.dart';

/// Types of interventions that can be triggered
enum InterventionType {
  fallingBehind, // Behind study plan schedule
  forgettingRisk, // Haven't reviewed in 7+ days
  strugglingTopic, // <70% accuracy needs immediate focus
  recommendReview, // Optimal review timing based on spaced repetition
  motivationalBoost, // Encourage continuation of good habits
}

/// Represents a predictive intervention alert
class Intervention {
  const Intervention({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.description,
    required this.actionItems,
    required this.priority,
    required this.createdAt,
    this.expiresAt,
    this.isDismissed = false,
    this.topic,
    this.subject,
  });

  factory Intervention.fromMap(Map<String, dynamic> map) {
    return Intervention(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      type: InterventionType.values.firstWhere(
        (e) => e.toString() == map['type'],
        orElse: () => InterventionType.recommendReview,
      ),
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      actionItems: List<String>.from(map['actionItems'] ?? []),
      priority: map['priority'] ?? 'medium',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (map['expiresAt'] as Timestamp?)?.toDate(),
      isDismissed: map['isDismissed'] ?? false,
      topic: map['topic'],
      subject: map['subject'],
    );
  }

  final String id;
  final String userId;
  final InterventionType type;
  final String title;
  final String description;
  final List<String> actionItems;
  final String priority; // 'high', 'medium', 'low'
  final DateTime createdAt;
  final DateTime? expiresAt;
  final bool isDismissed;
  final String? topic;
  final String? subject;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type.toString(),
      'title': title,
      'description': description,
      'actionItems': actionItems,
      'priority': priority,
      'createdAt': Timestamp.fromDate(createdAt),
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
      'isDismissed': isDismissed,
      'topic': topic,
      'subject': subject,
    };
  }
}

/// Service for detecting and creating predictive interventions
class PredictiveInterventionService {
  factory PredictiveInterventionService() => _instance;
  PredictiveInterventionService._internal();
  static final PredictiveInterventionService _instance =
      PredictiveInterventionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdvancedAnalyticsService _analyticsService = AdvancedAnalyticsService();

  /// Check for all intervention conditions and create alerts
  Future<List<Intervention>> checkAndCreateInterventions({
    required String userId,
  }) async {
    try {
      Logger.info('Checking interventions for user: $userId');

      final interventions = <Intervention>[];

      // Run all checks in parallel
      final results = await Future.wait([
        _checkFallingBehindStudyPlan(userId),
        _checkForgettingRisk(userId),
        _checkStrugglingTopics(userId),
        _checkOptimalReviewTiming(userId),
        _checkMotivationalBoost(userId),
      ]);

      // Flatten results
      for (final result in results) {
        if (result != null) {
          interventions.addAll(result);
        }
      }

      // Save interventions to Firestore
      for (final intervention in interventions) {
        await _saveIntervention(intervention);

        // Send notification for high priority interventions
        if (intervention.priority == 'high') {
          await _sendInterventionNotification(intervention);
        }
      }

      Logger.info('Created ${interventions.length} interventions');
      return interventions;
    } catch (e) {
      Logger.error('Error checking interventions: $e');
      return [];
    }
  }

  /// Check if user is falling behind their study plan
  Future<List<Intervention>?> _checkFallingBehindStudyPlan(
      String userId) async {
    try {
      // Get user's study plan from Firestore
      final planDocs = await _firestore
          .collection('study_plans')
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      if (planDocs.docs.isEmpty) return null;

      final interventions = <Intervention>[];
      final now = DateTime.now();

      for (final doc in planDocs.docs) {
        final plan = doc.data();
        final tasksCompleted = plan['tasksCompleted'] ?? 0;
        final tasksTotal = plan['tasksTotal'] ?? 1;
        final startDate =
            (plan['startDate'] as Timestamp?)?.toDate() ?? DateTime.now();
        final endDate =
            (plan['endDate'] as Timestamp?)?.toDate() ?? DateTime.now();

        // Calculate expected progress
        final totalDuration = endDate.difference(startDate).inDays;
        final daysPassed = now.difference(startDate).inDays;
        final expectedProgress =
            totalDuration > 0 ? (daysPassed / totalDuration) : 0.0;
        final actualProgress =
            tasksTotal > 0 ? (tasksCompleted / tasksTotal) : 0.0;

        // If behind by more than 20%
        if (actualProgress < expectedProgress - 0.2) {
          final behindBy = ((expectedProgress - actualProgress) * 100).round();

          interventions.add(Intervention(
            id: 'falling_behind_${doc.id}',
            userId: userId,
            type: InterventionType.fallingBehind,
            title: '⚠️ Behind Study Plan',
            description:
                'You\'re $behindBy% behind your study plan schedule. Let\'s get back on track!',
            actionItems: [
              'Complete today\'s pending tasks',
              'Review your daily schedule',
              'Consider adjusting task difficulty',
              'Set aside 30 extra minutes today',
            ],
            priority: 'high',
            createdAt: now,
            expiresAt: now.add(const Duration(days: 2)),
            subject: plan['subject'],
          ));
        }
      }

      return interventions.isEmpty ? null : interventions;
    } catch (e) {
      Logger.error('Error checking study plan progress: $e');
      return null;
    }
  }

  /// Check for concepts at risk of being forgotten
  Future<List<Intervention>?> _checkForgettingRisk(String userId) async {
    try {
      final now = DateTime.now();
      final sevenDaysAgo = now.subtract(const Duration(days: 7));

      // Get flashcards not reviewed in 7+ days
      final reviewsSnapshot = await _firestore
          .collection('flashcard_reviews')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(100)
          .get();

      // Group by topic and find last review date
      final topicLastReview = <String, DateTime>{};
      for (final doc in reviewsSnapshot.docs) {
        final data = doc.data();
        final topic = data['topic'] ?? 'General';
        final timestamp = (data['timestamp'] as Timestamp?)?.toDate();

        if (timestamp != null) {
          if (!topicLastReview.containsKey(topic) ||
              topicLastReview[topic]!.isBefore(timestamp)) {
            topicLastReview[topic] = timestamp;
          }
        }
      }

      // Find topics not reviewed in 7+ days
      final forgettingTopics = topicLastReview.entries
          .where((entry) => entry.value.isBefore(sevenDaysAgo))
          .map((entry) => entry.key)
          .toList();

      if (forgettingTopics.isEmpty) return null;

      final intervention = Intervention(
        id: 'forgetting_risk_${now.millisecondsSinceEpoch}',
        userId: userId,
        type: InterventionType.forgettingRisk,
        title: '🧠 Review Recommended',
        description:
            'You haven\'t reviewed ${forgettingTopics.length} topic(s) in over a week. Review now to retain knowledge!',
        actionItems: [
          'Review flashcards for: ${forgettingTopics.take(3).join(", ")}',
          'Spend 15 minutes on review session',
          'Test yourself with practice questions',
          'Create new flashcards if needed',
        ],
        priority: 'medium',
        createdAt: now,
        expiresAt: now.add(const Duration(days: 3)),
      );

      return [intervention];
    } catch (e) {
      Logger.error('Error checking forgetting risk: $e');
      return null;
    }
  }

  /// Check for topics where user is struggling
  Future<List<Intervention>?> _checkStrugglingTopics(String userId) async {
    try {
      // Get detailed performance metrics
      final metrics = await _analyticsService.getDetailedPerformanceMetrics(
        userId: userId,
      );

      final weakAreas = metrics['weakAreas'] as List<dynamic>? ?? [];
      final topicMetrics =
          metrics['topicMetrics'] as Map<String, dynamic>? ?? {};

      if (weakAreas.isEmpty) return null;

      final interventions = <Intervention>[];
      final now = DateTime.now();

      for (final topic in weakAreas.take(3)) {
        // Get metrics for this topic
        final topicData = topicMetrics[topic] as Map<String, dynamic>?;
        if (topicData == null) continue;

        final accuracy = (topicData['accuracy'] as num?)?.toDouble() ?? 0.0;
        final accuracyPercent = (accuracy * 100).round();

        interventions.add(Intervention(
          id: 'struggling_${topic}_${now.millisecondsSinceEpoch}',
          userId: userId,
          type: InterventionType.strugglingTopic,
          title: '📚 Focus on $topic',
          description:
              'Your accuracy in $topic is $accuracyPercent%. Let\'s improve this together!',
          actionItems: [
            'Review $topic fundamentals',
            'Practice 10 $topic questions',
            'Watch tutorial video on $topic',
            'Create study notes for $topic',
            'Ask AI tutor for $topic help',
          ],
          priority: 'high',
          createdAt: now,
          expiresAt: now.add(const Duration(days: 5)),
          topic: topic,
        ));
      }

      return interventions.isEmpty ? null : interventions;
    } catch (e) {
      Logger.error('Error checking struggling topics: $e');
      return null;
    }
  }

  /// Check for optimal review timing (spaced repetition)
  Future<List<Intervention>?> _checkOptimalReviewTiming(String userId) async {
    try {
      final now = DateTime.now();

      // Get flashcards reviewed 1-3 days ago (optimal review window)
      final startDate = now.subtract(const Duration(days: 3));
      final endDate = now.subtract(const Duration(days: 1));

      final reviewsSnapshot = await _firestore
          .collection('flashcard_reviews')
          .where('userId', isEqualTo: userId)
          .where('timestamp', isGreaterThan: Timestamp.fromDate(startDate))
          .where('timestamp', isLessThan: Timestamp.fromDate(endDate))
          .get();

      if (reviewsSnapshot.docs.isEmpty) return null;

      // Group by topic
      final topicsForReview = <String>{};
      for (final doc in reviewsSnapshot.docs) {
        final topic = doc.data()['topic'] ?? 'General';
        topicsForReview.add(topic);
      }

      if (topicsForReview.isEmpty) return null;

      final intervention = Intervention(
        id: 'optimal_review_${now.millisecondsSinceEpoch}',
        userId: userId,
        type: InterventionType.recommendReview,
        title: '⏰ Perfect Time to Review',
        description:
            'Spaced repetition suggests reviewing ${topicsForReview.length} topic(s) now for better retention!',
        actionItems: [
          'Review: ${topicsForReview.take(3).join(", ")}',
          'Complete 15-minute review session',
          'Focus on recall before checking answers',
        ],
        priority: 'medium',
        createdAt: now,
        expiresAt: now.add(const Duration(days: 1)),
      );

      return [intervention];
    } catch (e) {
      Logger.error('Error checking optimal review timing: $e');
      return null;
    }
  }

  /// Check if user needs motivational boost
  Future<List<Intervention>?> _checkMotivationalBoost(String userId) async {
    try {
      final now = DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));

      // Get this week's activity
      final sessionsSnapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('startTime', isGreaterThan: Timestamp.fromDate(startOfWeek))
          .get();

      final sessionCount = sessionsSnapshot.docs.length;

      // If user has been consistently studying (5+ sessions this week)
      if (sessionCount >= 5) {
        final intervention = Intervention(
          id: 'motivation_${now.millisecondsSinceEpoch}',
          userId: userId,
          type: InterventionType.motivationalBoost,
          title: '🎉 Amazing Progress!',
          description:
              'You\'ve completed $sessionCount study sessions this week. Keep up the excellent work!',
          actionItems: [
            'Maintain your study streak',
            'Challenge yourself with a battle',
            'Share your progress with friends',
            'Set a new personal goal',
          ],
          priority: 'low',
          createdAt: now,
          expiresAt: now.add(const Duration(days: 2)),
        );

        return [intervention];
      }

      return null;
    } catch (e) {
      Logger.error('Error checking motivational boost: $e');
      return null;
    }
  }

  /// Get active interventions for a user
  Future<List<Intervention>> getActiveInterventions(String userId) async {
    try {
      final now = DateTime.now();

      final snapshot = await _firestore
          .collection('interventions')
          .where('userId', isEqualTo: userId)
          .where('isDismissed', isEqualTo: false)
          .orderBy('priority')
          .orderBy('createdAt', descending: true)
          .get();

      final interventions = snapshot.docs
          .map((doc) => Intervention.fromMap(doc.data()))
          .where((intervention) =>
              intervention.expiresAt == null ||
              intervention.expiresAt!.isAfter(now))
          .toList();

      return interventions;
    } catch (e) {
      Logger.error('Error getting active interventions: $e');
      return [];
    }
  }

  /// Dismiss an intervention
  Future<void> dismissIntervention(String interventionId) async {
    try {
      await _firestore.collection('interventions').doc(interventionId).update({
        'isDismissed': true,
        'dismissedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error dismissing intervention: $e');
    }
  }

  /// Save intervention to Firestore
  Future<void> _saveIntervention(Intervention intervention) async {
    try {
      await _firestore
          .collection('interventions')
          .doc(intervention.id)
          .set(intervention.toMap());
    } catch (e) {
      Logger.error('Error saving intervention: $e');
    }
  }

  /// Send notification for intervention
  Future<void> _sendInterventionNotification(Intervention intervention) async {
    try {
      // Use existing notification service methods
      // Implementation depends on available notification methods
      Logger.info(
          'Would send notification for intervention: ${intervention.title}');
      // await _notificationService.sendCustomNotification(
      //   userId: intervention.userId,
      //   title: intervention.title,
      //   body: intervention.description,
      // );
    } catch (e) {
      Logger.error('Error sending intervention notification: $e');
    }
  }
}
