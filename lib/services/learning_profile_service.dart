import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Learning profile service for adaptive difficulty
///
/// Builds comprehensive learning profiles by tracking:
/// - Quiz scores and performance
/// - Time spent on topics
/// - Diagram replay frequency
/// - Feedback patterns
/// - Struggle indicators
///
/// All tracking happens in background - zero user awareness needed
/// Profiles used by AdaptiveDifficultyEngine for automatic adjustment
///
/// Philosophy: Silent profiling, automatic adaptation, no UI
class LearningProfileService {
  final FirebaseFirestore _firestore;

  // In-memory cache for quick access
  final Map<String, LearningProfile> _profileCache = {};

  // Stream controller for profile updates
  final _profileController = StreamController<LearningProfile>.broadcast();

  LearningProfileService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Stream of profile updates
  Stream<LearningProfile> get profileStream => _profileController.stream;

  /// Get learning profile for a user
  ///
  /// Returns cached profile if available, otherwise loads from Firestore
  /// Creates new profile if user doesn't have one yet
  Future<LearningProfile> getProfile(String userId) async {
    try {
      // Check cache first
      if (_profileCache.containsKey(userId)) {
        return _profileCache[userId]!;
      }

      // Load from Firestore
      final doc =
          await _firestore.collection('learning_profiles').doc(userId).get();

      if (doc.exists && doc.data() != null) {
        final profile = LearningProfile.fromJson({
          'userId': userId,
          ...doc.data()!,
        });

        // Cache for quick access
        _profileCache[userId] = profile;

        return profile;
      }

      // Create new profile
      final newProfile = LearningProfile.createNew(userId);
      await _saveProfile(newProfile);

      _profileCache[userId] = newProfile;

      return newProfile;
    } catch (e) {
      debugPrint('❌ Error getting learning profile: $e');

      // Return default profile on error
      return LearningProfile.createNew(userId);
    }
  }

  /// Track quiz performance (background)
  ///
  /// Updates comprehension level and subject proficiency
  /// Called automatically after quiz completion
  Future<void> trackQuizPerformance({
    required String userId,
    required String subject,
    required String topic,
    required double score, // 0.0 - 1.0
    required int questionsCount,
    required Duration timeSpent,
  }) async {
    try {
      final profile = await getProfile(userId);

      // Update subject proficiency
      final currentProficiency = profile.subjectProficiency[subject] ?? 0.5;
      final newProficiency = _calculateNewProficiency(
        current: currentProficiency,
        quizScore: score,
      );

      profile.subjectProficiency[subject] = newProficiency;

      // Update overall comprehension level
      profile.comprehensionLevel = _calculateComprehensionLevel(
        profile.subjectProficiency,
      );

      // Track topic
      profile.topicsStudied.add(topic);

      // Update average time per topic
      profile.averageTimePerTopic = _updateAverageTime(
        current: profile.averageTimePerTopic,
        newTime: timeSpent,
        count: profile.topicsStudied.length,
      );

      // Update last activity
      profile.lastActivityAt = DateTime.now();

      // Save and broadcast
      await _saveProfile(profile);
      _profileController.add(profile);

      debugPrint(
          '✅ Quiz performance tracked: $subject - ${(score * 100).toInt()}%');
    } catch (e) {
      debugPrint('❌ Error tracking quiz performance: $e');
    }
  }

  /// Track time spent on topic (background)
  ///
  /// Updates learning pace indicators
  /// Called automatically when user leaves topic
  Future<void> trackTimeSpent({
    required String userId,
    required String subject,
    required String topic,
    required Duration timeSpent,
  }) async {
    try {
      final profile = await getProfile(userId);

      // Update average time per topic
      profile.averageTimePerTopic = _updateAverageTime(
        current: profile.averageTimePerTopic,
        newTime: timeSpent,
        count: profile.topicsStudied.length,
      );

      // Track if user is struggling (spending too much time)
      if (timeSpent.inMinutes > 30) {
        profile.struggledTopics.add(topic);
      }

      // Update last activity
      profile.lastActivityAt = DateTime.now();

      // Save and broadcast
      await _saveProfile(profile);
      _profileController.add(profile);

      debugPrint('✅ Time tracked: $topic - ${timeSpent.inMinutes}min');
    } catch (e) {
      debugPrint('❌ Error tracking time spent: $e');
    }
  }

  /// Track diagram replay (background)
  ///
  /// Indicates topic difficulty or interest
  /// Called automatically when user replays diagram
  Future<void> trackDiagramReplay({
    required String userId,
    required String subject,
    required String topic,
  }) async {
    try {
      final profile = await getProfile(userId);

      // Track struggled topic (replaying = struggling)
      if (!profile.struggledTopics.contains(topic)) {
        profile.struggledTopics.add(topic);
      }

      // Lower subject proficiency slightly (needs reinforcement)
      final currentProficiency = profile.subjectProficiency[subject] ?? 0.5;
      profile.subjectProficiency[subject] = currentProficiency * 0.95;

      // Update comprehension level
      profile.comprehensionLevel = _calculateComprehensionLevel(
        profile.subjectProficiency,
      );

      // Update last activity
      profile.lastActivityAt = DateTime.now();

      // Save and broadcast
      await _saveProfile(profile);
      _profileController.add(profile);

      debugPrint('✅ Diagram replay tracked: $topic');
    } catch (e) {
      debugPrint('❌ Error tracking diagram replay: $e');
    }
  }

  /// Track feedback pattern (background)
  ///
  /// Positive/negative feedback indicates difficulty level
  /// Called automatically when user provides feedback
  Future<void> trackFeedback({
    required String userId,
    required String subject,
    required String topic,
    required bool isPositive,
  }) async {
    try {
      final profile = await getProfile(userId);

      if (!isPositive) {
        // Negative feedback = struggling
        profile.struggledTopics.add(topic);

        // Lower subject proficiency slightly
        final currentProficiency = profile.subjectProficiency[subject] ?? 0.5;
        profile.subjectProficiency[subject] = currentProficiency * 0.97;
      } else {
        // Positive feedback = mastery
        final currentProficiency = profile.subjectProficiency[subject] ?? 0.5;
        profile.subjectProficiency[subject] =
            (currentProficiency * 1.03).clamp(0.0, 1.0);
      }

      // Update comprehension level
      profile.comprehensionLevel = _calculateComprehensionLevel(
        profile.subjectProficiency,
      );

      // Update last activity
      profile.lastActivityAt = DateTime.now();

      // Save and broadcast
      await _saveProfile(profile);
      _profileController.add(profile);

      debugPrint('✅ Feedback tracked: ${isPositive ? '👍' : '👎'}');
    } catch (e) {
      debugPrint('❌ Error tracking feedback: $e');
    }
  }

  /// Calculate new proficiency based on quiz score
  double _calculateNewProficiency({
    required double current,
    required double quizScore,
  }) {
    // Weighted average: 70% current, 30% new score
    final weighted = (current * 0.7) + (quizScore * 0.3);
    return weighted.clamp(0.0, 1.0);
  }

  /// Calculate overall comprehension level from subject proficiencies
  double _calculateComprehensionLevel(Map<String, double> proficiencies) {
    if (proficiencies.isEmpty) return 0.5;

    final sum = proficiencies.values.reduce((a, b) => a + b);
    return (sum / proficiencies.length).clamp(0.0, 1.0);
  }

  /// Update average time per topic
  Duration _updateAverageTime({
    required Duration current,
    required Duration newTime,
    required int count,
  }) {
    if (count <= 1) return newTime;

    final totalSeconds = (current.inSeconds * (count - 1)) + newTime.inSeconds;
    return Duration(seconds: (totalSeconds / count).round());
  }

  /// Get proficiency level for subject
  ///
  /// Returns proficiency score 0.0 - 1.0
  /// Used by AdaptiveDifficultyEngine to determine appropriate complexity
  Future<double> getSubjectProficiency({
    required String userId,
    required String subject,
  }) async {
    final profile = await getProfile(userId);
    return profile.subjectProficiency[subject] ??
        0.5; // Default to intermediate
  }

  /// Check if topic is struggled
  ///
  /// Used to provide additional support or simpler explanations
  Future<bool> isStruggledTopic({
    required String userId,
    required String topic,
  }) async {
    final profile = await getProfile(userId);
    return profile.struggledTopics.contains(topic);
  }

  /// Get learning statistics for analytics (optional)
  ///
  /// Returns aggregated stats for monitoring/improvement
  Future<Map<String, dynamic>> getStatistics(String userId) async {
    try {
      final profile = await getProfile(userId);

      return {
        'comprehensionLevel': profile.comprehensionLevel,
        'topicsStudied': profile.topicsStudied.length,
        'averageTimePerTopic': profile.averageTimePerTopic.inMinutes,
        'struggledTopics': profile.struggledTopics.length,
        'subjectsCount': profile.subjectProficiency.length,
        'highestProficiency': profile.subjectProficiency.values.isEmpty
            ? 0.0
            : profile.subjectProficiency.values.reduce((a, b) => a > b ? a : b),
        'lowestProficiency': profile.subjectProficiency.values.isEmpty
            ? 0.0
            : profile.subjectProficiency.values.reduce((a, b) => a < b ? a : b),
        'lastActivity': profile.lastActivityAt.toIso8601String(),
      };
    } catch (e) {
      debugPrint('❌ Error getting statistics: $e');
      return {};
    }
  }

  /// Save profile to Firestore
  Future<void> _saveProfile(LearningProfile profile) async {
    try {
      await _firestore
          .collection('learning_profiles')
          .doc(profile.userId)
          .set(profile.toJson(), SetOptions(merge: true));

      // Update cache
      _profileCache[profile.userId] = profile;
    } catch (e) {
      debugPrint('❌ Error saving learning profile: $e');
    }
  }

  /// Clear cached profile (useful for logout)
  void clearCache(String userId) {
    _profileCache.remove(userId);
  }

  /// Clear all caches
  void clearAllCaches() {
    _profileCache.clear();
  }

  /// Dispose resources
  void dispose() {
    _profileController.close();
    _profileCache.clear();
  }
}

/// Learning profile for a user
///
/// Tracks learning progress across all subjects and topics
/// Built automatically through background tracking
class LearningProfile {
  final String userId;

  // Overall comprehension level (0.0 - 1.0)
  // 0.0-0.3: Beginner, 0.3-0.7: Intermediate, 0.7-1.0: Advanced
  double comprehensionLevel;

  // Subject-specific proficiency (subject -> proficiency 0.0-1.0)
  Map<String, double> subjectProficiency;

  // Average time spent per topic
  Duration averageTimePerTopic;

  // Topics the user has studied
  Set<String> topicsStudied;

  // Topics where user struggled (replays, negative feedback, long time)
  Set<String> struggledTopics;

  // Last activity timestamp
  DateTime lastActivityAt;

  // Profile creation timestamp
  final DateTime createdAt;

  LearningProfile({
    required this.userId,
    required this.comprehensionLevel,
    required this.subjectProficiency,
    required this.averageTimePerTopic,
    required this.topicsStudied,
    required this.struggledTopics,
    required this.lastActivityAt,
    required this.createdAt,
  });

  /// Create new profile with default values
  factory LearningProfile.createNew(String userId) {
    return LearningProfile(
      userId: userId,
      comprehensionLevel: 0.5, // Start at intermediate
      subjectProficiency: {},
      averageTimePerTopic: const Duration(minutes: 10),
      topicsStudied: {},
      struggledTopics: {},
      lastActivityAt: DateTime.now(),
      createdAt: DateTime.now(),
    );
  }

  /// Convert to JSON for Firestore
  Map<String, dynamic> toJson() => {
        'userId': userId,
        'comprehensionLevel': comprehensionLevel,
        'subjectProficiency': subjectProficiency,
        'averageTimePerTopic': averageTimePerTopic.inSeconds,
        'topicsStudied': topicsStudied.toList(),
        'struggledTopics': struggledTopics.toList(),
        'lastActivityAt': lastActivityAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  /// Create from JSON
  factory LearningProfile.fromJson(Map<String, dynamic> json) {
    return LearningProfile(
      userId: json['userId'] as String,
      comprehensionLevel:
          (json['comprehensionLevel'] as num?)?.toDouble() ?? 0.5,
      subjectProficiency: Map<String, double>.from(
        (json['subjectProficiency'] as Map<String, dynamic>?)?.map(
              (key, value) => MapEntry(key, (value as num).toDouble()),
            ) ??
            {},
      ),
      averageTimePerTopic: Duration(
        seconds: json['averageTimePerTopic'] as int? ?? 600,
      ),
      topicsStudied: Set<String>.from(json['topicsStudied'] as List? ?? []),
      struggledTopics: Set<String>.from(json['struggledTopics'] as List? ?? []),
      lastActivityAt: json['lastActivityAt'] != null
          ? DateTime.parse(json['lastActivityAt'] as String)
          : DateTime.now(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  /// Get difficulty level recommendation
  ///
  /// Returns 'beginner', 'intermediate', or 'advanced'
  String getDifficultyLevel() {
    if (comprehensionLevel < 0.3) return 'beginner';
    if (comprehensionLevel < 0.7) return 'intermediate';
    return 'advanced';
  }

  /// Check if user is active
  bool get isActive {
    final daysSinceActivity = DateTime.now().difference(lastActivityAt).inDays;
    return daysSinceActivity < 7;
  }

  /// Get activity streak (days)
  int get activityStreak {
    final daysSinceActivity = DateTime.now().difference(lastActivityAt).inDays;
    return daysSinceActivity == 0 ? 1 : 0;
  }
}
