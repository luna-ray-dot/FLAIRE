import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/notification_integration.dart';

/// AI Suggestion Service
///
/// Generates and sends proactive AI-powered learning suggestions to users:
/// - Personalized study topic recommendations
/// - Skill gap identification
/// - Performance-based suggestions
/// - Engagement prompts
///
/// Called by background scheduler to send daily personalized suggestions
class AISuggestionService {
  factory AISuggestionService() => _instance;
  AISuggestionService._internal();
  static final AISuggestionService _instance = AISuggestionService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Generate and send daily AI suggestions to all users
  /// Called by background scheduler
  static Future<void> sendDailyAISuggestions() async {
    final firestore = FirebaseFirestore.instance;

    try {
      // Get users who have AI suggestions enabled
      final usersSnapshot = await firestore.collection('users').get();

      for (final userDoc in usersSnapshot.docs) {
        final userData = userDoc.data();
        final userId = userDoc.id;

        // Check notification preferences
        final notificationSettings =
            userData['notificationSettings'] as Map<String, dynamic>? ?? {};
        final aiSuggestionsEnabled =
            notificationSettings['aiSuggestions'] ?? true;

        if (!aiSuggestionsEnabled) continue;

        // Generate personalized suggestion
        final suggestion =
            await _generatePersonalizedSuggestion(userId, userData);

        if (suggestion != null) {
          await NotificationIntegration.aiSuggestion(
            userId: userId,
            suggestionText: suggestion,
          );
        }
      }
    } catch (e) {
      // Silently fail
    }
  }

  /// Generate a personalized suggestion for a user
  static Future<String?> _generatePersonalizedSuggestion(
    String userId,
    Map<String, dynamic> userData,
  ) async {
    final firestore = FirebaseFirestore.instance;

    try {
      final currentStreak = userData['currentStreak'] as int? ?? 0;
      final lastStudyDate = userData['lastStudyDate'];
      final level = userData['level'] as int? ?? 1;

      // Get user's weak subjects
      final weakSubjects = await _getWeakSubjects(userId);

      // Get user's recent activity
      final recentSessions = await _getRecentStudySessions(userId);

      // Get user's pending flashcards
      final pendingFlashcards = await _getPendingFlashcardsCount(userId);

      // Generate suggestion based on analysis
      return _buildSuggestion(
        streak: currentStreak,
        weakSubjects: weakSubjects,
        recentSessions: recentSessions,
        pendingFlashcards: pendingFlashcards,
        level: level,
        lastStudyDate: lastStudyDate,
      );
    } catch (e) {
      return null;
    }
  }

  /// Get user's weak subjects based on quiz performance
  static Future<List<String>> _getWeakSubjects(String userId) async {
    final firestore = FirebaseFirestore.instance;

    try {
      // Get recent quiz results
      final quizSnapshot = await firestore
          .collection('quiz_results')
          .where('userId', isEqualTo: userId)
          .orderBy('completedAt', descending: true)
          .limit(20)
          .get();

      // Analyze performance by subject
      final subjectScores = <String, List<int>>{};

      for (final doc in quizSnapshot.docs) {
        final data = doc.data();
        final subject = data['subject'] as String? ?? 'Unknown';
        final score = data['score'] as int? ?? 0;
        final maxScore = data['maxScore'] as int? ?? 100;
        final percentage = (score * 100 / maxScore).round();

        subjectScores.putIfAbsent(subject, () => []);
        subjectScores[subject]!.add(percentage);
      }

      // Find subjects with average below 70%
      final weakSubjects = <String>[];
      for (final entry in subjectScores.entries) {
        final average =
            entry.value.reduce((a, b) => a + b) / entry.value.length;
        if (average < 70) {
          weakSubjects.add(entry.key);
        }
      }

      return weakSubjects.take(3).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get recent study sessions count
  static Future<int> _getRecentStudySessions(String userId) async {
    final firestore = FirebaseFirestore.instance;
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));

    try {
      final snapshot = await firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('startTime', isGreaterThan: Timestamp.fromDate(weekAgo))
          .get();

      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  /// Get count of pending flashcards due for review
  static Future<int> _getPendingFlashcardsCount(String userId) async {
    final firestore = FirebaseFirestore.instance;
    final now = DateTime.now();

    try {
      final snapshot = await firestore
          .collection('users')
          .doc(userId)
          .collection('flashcards')
          .where('nextReviewDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .where('isArchived', isEqualTo: false)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      return 0;
    }
  }

  /// Build suggestion text based on analysis
  static String? _buildSuggestion({
    required int streak,
    required List<String> weakSubjects,
    required int recentSessions,
    required int pendingFlashcards,
    required int level,
    dynamic lastStudyDate,
  }) {
    final suggestions = <String>[];

    // Priority 1: Pending flashcards
    if (pendingFlashcards > 10) {
      suggestions.add(
          '📚 You have $pendingFlashcards flashcards due for review. A quick 10-minute session can help retain your knowledge!');
    }

    // Priority 2: Weak subjects
    if (weakSubjects.isNotEmpty) {
      final subject = weakSubjects.first;
      suggestions.add(
          '🎯 Your $subject performance could use a boost. Try a focused study session today!');
    }

    // Priority 3: Low activity
    if (recentSessions < 3) {
      suggestions.add(
          '⚡ You\'ve only had $recentSessions study sessions this week. Increasing to 5 sessions can boost retention by 40%!');
    }

    // Priority 4: Streak encouragement
    if (streak >= 7 && streak % 7 == 0) {
      suggestions.add(
          '🔥 Amazing $streak-day streak! Keep the momentum going - consistency is the key to mastery!');
    } else if (streak > 0 && streak < 7) {
      suggestions.add(
          '✨ You\'re on a $streak-day streak! Just ${7 - streak} more days to reach a full week!');
    }

    // Priority 5: Level-based challenges
    if (level < 5) {
      suggestions.add(
          '🚀 Ready to level up? Try a Battle Mode challenge to earn XP faster!');
    } else if (level >= 10) {
      suggestions.add(
          '🏆 As a Level $level learner, consider creating study materials to help others and earn LP!');
    }

    // Return random suggestion from applicable ones
    if (suggestions.isEmpty) {
      return '💡 Take a moment to review your goals. Small daily progress leads to big achievements!';
    }

    // Rotate suggestions based on day of week for variety
    final dayOfWeek = DateTime.now().weekday;
    return suggestions[dayOfWeek % suggestions.length];
  }

  /// Generate a specific suggestion for an event (can be called on-demand)
  Future<void> sendTargetedSuggestion({
    required String userId,
    required SuggestionTrigger trigger,
  }) async {
    String? suggestion;

    switch (trigger) {
      case SuggestionTrigger.lowPerformance:
        suggestion =
            '📈 Based on your recent results, reviewing the fundamentals could help. Try the basics quiz!';
        break;
      case SuggestionTrigger.inactivity:
        suggestion =
            '👋 We miss you! Even 5 minutes of study today can help maintain your progress.';
        break;
      case SuggestionTrigger.achievementNear:
        suggestion =
            '🎯 You\'re close to unlocking a new achievement! Complete one more session to claim it.';
        break;
      case SuggestionTrigger.newContent:
        suggestion =
            '✨ New study materials are available in your subjects! Check them out.';
        break;
      case SuggestionTrigger.battleOpportunity:
        suggestion =
            '⚔️ Friends are online! Challenge them to a Battle for bonus XP.';
        break;
    }

    if (suggestion != null) {
      await NotificationIntegration.aiSuggestion(
        userId: userId,
        suggestionText: suggestion,
      );
    }
  }
}

/// Triggers for targeted AI suggestions
enum SuggestionTrigger {
  lowPerformance,
  inactivity,
  achievementNear,
  newContent,
  battleOpportunity,
}
