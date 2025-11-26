import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Diagram Feedback Service
/// Phase 2 - Enhancement #6
///
/// Collects and analyzes user feedback on diagrams in the background.
/// Minimal UI footprint - just thumbs up/down buttons.
/// All analytics computed silently in the background.
///
/// Features:
/// - Simple thumbs up/down feedback collection
/// - Background feedback aggregation
/// - Silent trend analysis
/// - Feedback-based quality insights
/// - No intrusive UI or screens
class DiagramFeedbackService {
  static final DiagramFeedbackService _instance =
      DiagramFeedbackService._internal();
  factory DiagramFeedbackService() => _instance;
  DiagramFeedbackService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Feedback cache (in-memory for quick access)
  final Map<String, UserFeedback> _feedbackCache = {};

  // User's recent feedback (to prevent duplicate feedback)
  final Map<String, FeedbackRating> _userRecentFeedback = {};

  /// Initialize the service
  Future<void> initialize() async {
    Logger.info('DiagramFeedbackService: Initializing');
    await _loadUserRecentFeedback();
  }

  /// Submit user feedback (thumbs up/down)
  /// This is the only user-facing action - everything else is background
  Future<void> submitFeedback({
    required String userId,
    required String prompt,
    required String subject,
    required String topic,
    required FeedbackRating rating,
    String? comment,
    Map<String, dynamic>? metadata,
  }) async {
    Logger.info('User feedback: $rating for $topic');

    final feedbackKey = _getFeedbackKey(userId, prompt, subject, topic);

    // Check if user already provided feedback recently (prevent spam)
    if (_userRecentFeedback.containsKey(feedbackKey)) {
      final existingRating = _userRecentFeedback[feedbackKey];
      if (existingRating == rating) {
        Logger.info('Duplicate feedback prevented');
        return; // Same feedback already submitted
      }
    }

    // Create feedback record
    final feedback = UserFeedback(
      userId: userId,
      prompt: prompt,
      subject: subject,
      topic: topic,
      rating: rating,
      comment: comment,
      timestamp: DateTime.now(),
      metadata: metadata,
    );

    // Save to cache
    _userRecentFeedback[feedbackKey] = rating;
    _feedbackCache[feedbackKey] = feedback;

    // Save to Firestore (background, fire and forget)
    _saveFeedback(feedback);

    Logger.info('Feedback submitted successfully');
  }

  /// Check if user has already provided feedback for this diagram
  Future<FeedbackRating?> getUserFeedback({
    required String userId,
    required String prompt,
    required String subject,
    required String topic,
  }) async {
    final feedbackKey = _getFeedbackKey(userId, prompt, subject, topic);

    // Check cache first
    if (_userRecentFeedback.containsKey(feedbackKey)) {
      return _userRecentFeedback[feedbackKey];
    }

    // Query Firestore
    try {
      final snapshot = await _firestore
          .collection('diagram_feedback')
          .where('userId', isEqualTo: userId)
          .where('prompt', isEqualTo: prompt)
          .where('subject', isEqualTo: subject)
          .where('topic', isEqualTo: topic)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();
        final rating = FeedbackRating.values.firstWhere(
          (e) => e.name == data['rating'],
          orElse: () => FeedbackRating.neutral,
        );
        _userRecentFeedback[feedbackKey] = rating;
        return rating;
      }
    } catch (e) {
      Logger.error('Failed to get user feedback: $e');
    }

    return null;
  }

  /// Get feedback aggregation for a diagram (background analytics)
  Future<FeedbackAggregation> getFeedbackAggregation({
    required String prompt,
    String? subject,
    String? topic,
  }) async {
    try {
      var query = _firestore
          .collection('diagram_feedback')
          .where('prompt', isEqualTo: prompt);

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }
      if (topic != null) {
        query = query.where('topic', isEqualTo: topic);
      }

      final snapshot = await query.get();

      int positiveCount = 0;
      int negativeCount = 0;
      int neutralCount = 0;
      final comments = <String>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final rating = data['rating'] as String;

        switch (rating) {
          case 'positive':
            positiveCount++;
            break;
          case 'negative':
            negativeCount++;
            break;
          case 'neutral':
            neutralCount++;
            break;
        }

        if (data['comment'] != null && (data['comment'] as String).isNotEmpty) {
          comments.add(data['comment'] as String);
        }
      }

      return FeedbackAggregation(
        totalFeedback: snapshot.docs.length,
        positiveCount: positiveCount,
        negativeCount: negativeCount,
        neutralCount: neutralCount,
        comments: comments,
      );
    } catch (e) {
      Logger.error('Failed to get feedback aggregation: $e');
      return FeedbackAggregation.empty();
    }
  }

  /// Get subject-level feedback statistics (background analytics)
  Future<SubjectFeedbackStats> getSubjectFeedbackStats(String subject) async {
    try {
      final snapshot = await _firestore
          .collection('diagram_feedback')
          .where('subject', isEqualTo: subject)
          .orderBy('timestamp', descending: true)
          .limit(200)
          .get();

      int positiveCount = 0;
      int negativeCount = 0;

      for (final doc in snapshot.docs) {
        final rating = doc.data()['rating'] as String;
        if (rating == 'positive') {
          positiveCount++;
        } else if (rating == 'negative') {
          negativeCount++;
        }
      }

      final totalCount = snapshot.docs.length;
      final satisfactionRate =
          totalCount > 0 ? (positiveCount / totalCount * 100) : 0.0;

      return SubjectFeedbackStats(
        subject: subject,
        totalFeedback: totalCount,
        positiveCount: positiveCount,
        negativeCount: negativeCount,
        satisfactionRate: satisfactionRate,
      );
    } catch (e) {
      Logger.error('Failed to get subject feedback stats: $e');
      return SubjectFeedbackStats.empty(subject);
    }
  }

  /// Get topics that need improvement (negative feedback analysis)
  /// Background monitoring - no UI
  Future<List<TopicFeedbackInsight>> getTopicsNeedingImprovement({
    String? subject,
    int limit = 10,
  }) async {
    try {
      Query<Map<String, dynamic>> query =
          _firestore.collection('diagram_feedback');

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query
          .where('rating', isEqualTo: 'negative')
          .orderBy('timestamp', descending: true)
          .limit(limit * 3) // Get more to analyze
          .get();

      // Group by topic
      final topicFeedback = <String, List<String>>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final topic = data['topic'] as String;
        final comment = data['comment'] as String?;

        topicFeedback.putIfAbsent(topic, () => []);
        if (comment != null && comment.isNotEmpty) {
          topicFeedback[topic]!.add(comment);
        }
      }

      // Convert to insights
      final insights = topicFeedback.entries.map((entry) {
        return TopicFeedbackInsight(
          topic: entry.key,
          negativeCount: entry.value.length,
          commonIssues: entry.value,
        );
      }).toList()
        ..sort((a, b) => b.negativeCount.compareTo(a.negativeCount));

      return insights.take(limit).toList();
    } catch (e) {
      Logger.error('Failed to get topics needing improvement: $e');
      return [];
    }
  }

  /// Get feedback trend over time (background monitoring)
  Future<List<FeedbackTrendPoint>> getFeedbackTrend({
    String? subject,
    int daysBack = 7,
  }) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysBack));

      var query = _firestore
          .collection('diagram_feedback')
          .where('timestamp', isGreaterThan: Timestamp.fromDate(cutoffDate))
          .orderBy('timestamp');

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();

      final trendData = <DateTime, Map<String, int>>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final timestamp = (data['timestamp'] as Timestamp).toDate();
        final rating = data['rating'] as String;

        final dateKey =
            DateTime(timestamp.year, timestamp.month, timestamp.day);
        trendData.putIfAbsent(
            dateKey, () => {'positive': 0, 'negative': 0, 'neutral': 0});
        trendData[dateKey]![rating] = (trendData[dateKey]![rating] ?? 0) + 1;
      }

      return trendData.entries.map((entry) {
        final total = (entry.value['positive'] ?? 0) +
            (entry.value['negative'] ?? 0) +
            (entry.value['neutral'] ?? 0);

        final positiveRate =
            total > 0 ? (entry.value['positive']! / total * 100) : 0.0;

        return FeedbackTrendPoint(
          date: entry.key,
          positiveCount: entry.value['positive'] ?? 0,
          negativeCount: entry.value['negative'] ?? 0,
          neutralCount: entry.value['neutral'] ?? 0,
          positiveRate: positiveRate,
        );
      }).toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    } catch (e) {
      Logger.error('Failed to get feedback trend: $e');
      return [];
    }
  }

  // ========== Private Helper Methods ==========

  String _getFeedbackKey(
      String userId, String prompt, String subject, String topic) {
    return '$userId:$subject:$topic:${prompt.hashCode}';
  }

  Future<void> _saveFeedback(UserFeedback feedback) async {
    try {
      await _firestore.collection('diagram_feedback').add(feedback.toMap());
      Logger.info('Feedback saved to Firestore');
    } catch (e) {
      Logger.error('Failed to save feedback: $e');
    }
  }

  Future<void> _loadUserRecentFeedback() async {
    // Initialize feedback cache - actual feedback loaded on-demand from Firestore
    // This prevents large memory footprint at startup
    Logger.info('User feedback cache initialized');
  }

  /// Dispose resources
  void dispose() {
    _feedbackCache.clear();
    _userRecentFeedback.clear();
  }
}

/// User feedback record
class UserFeedback {
  final String userId;
  final String prompt;
  final String subject;
  final String topic;
  final FeedbackRating rating;
  final String? comment;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  const UserFeedback({
    required this.userId,
    required this.prompt,
    required this.subject,
    required this.topic,
    required this.rating,
    this.comment,
    required this.timestamp,
    this.metadata,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'prompt': prompt,
      'subject': subject,
      'topic': topic,
      'rating': rating.name,
      'comment': comment,
      'timestamp': Timestamp.fromDate(timestamp),
      'metadata': metadata,
    };
  }

  factory UserFeedback.fromMap(Map<String, dynamic> map) {
    return UserFeedback(
      userId: map['userId'] ?? '',
      prompt: map['prompt'] ?? '',
      subject: map['subject'] ?? '',
      topic: map['topic'] ?? '',
      rating: FeedbackRating.values.firstWhere(
        (e) => e.name == map['rating'],
        orElse: () => FeedbackRating.neutral,
      ),
      comment: map['comment'],
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      metadata: map['metadata'],
    );
  }
}

/// Feedback rating (simple thumbs up/down/neutral)
enum FeedbackRating {
  positive, // Thumbs up
  negative, // Thumbs down
  neutral, // No strong opinion
}

/// Feedback aggregation for a diagram
class FeedbackAggregation {
  final int totalFeedback;
  final int positiveCount;
  final int negativeCount;
  final int neutralCount;
  final List<String> comments;

  const FeedbackAggregation({
    required this.totalFeedback,
    required this.positiveCount,
    required this.negativeCount,
    required this.neutralCount,
    required this.comments,
  });

  factory FeedbackAggregation.empty() {
    return const FeedbackAggregation(
      totalFeedback: 0,
      positiveCount: 0,
      negativeCount: 0,
      neutralCount: 0,
      comments: [],
    );
  }

  double get positiveRate =>
      totalFeedback > 0 ? (positiveCount / totalFeedback * 100) : 0.0;

  double get negativeRate =>
      totalFeedback > 0 ? (negativeCount / totalFeedback * 100) : 0.0;

  double get satisfactionScore =>
      totalFeedback > 0 ? (positiveCount / totalFeedback) : 0.0;

  bool get hasEnoughFeedback => totalFeedback >= 5;
}

/// Subject-level feedback statistics
class SubjectFeedbackStats {
  final String subject;
  final int totalFeedback;
  final int positiveCount;
  final int negativeCount;
  final double satisfactionRate;

  const SubjectFeedbackStats({
    required this.subject,
    required this.totalFeedback,
    required this.positiveCount,
    required this.negativeCount,
    required this.satisfactionRate,
  });

  factory SubjectFeedbackStats.empty(String subject) {
    return SubjectFeedbackStats(
      subject: subject,
      totalFeedback: 0,
      positiveCount: 0,
      negativeCount: 0,
      satisfactionRate: 0.0,
    );
  }
}

/// Topic feedback insight (for improvement analysis)
class TopicFeedbackInsight {
  final String topic;
  final int negativeCount;
  final List<String> commonIssues;

  const TopicFeedbackInsight({
    required this.topic,
    required this.negativeCount,
    required this.commonIssues,
  });
}

/// Feedback trend data point
class FeedbackTrendPoint {
  final DateTime date;
  final int positiveCount;
  final int negativeCount;
  final int neutralCount;
  final double positiveRate;

  const FeedbackTrendPoint({
    required this.date,
    required this.positiveCount,
    required this.negativeCount,
    required this.neutralCount,
    required this.positiveRate,
  });

  int get totalCount => positiveCount + negativeCount + neutralCount;
}
