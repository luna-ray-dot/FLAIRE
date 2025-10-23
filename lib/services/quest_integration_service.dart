import 'package:flutter/foundation.dart';
import 'daily_quest_service.dart';

/// Service that integrates quest progress tracking with various app activities
/// Automatically updates quest progress when users complete activities
class QuestIntegrationService extends ChangeNotifier {
  static final QuestIntegrationService _instance =
      QuestIntegrationService._internal();
  factory QuestIntegrationService() => _instance;
  QuestIntegrationService._internal();

  final DailyQuestService _questService = DailyQuestService();

  bool _isInitialized = false;
  final Map<String, int> _sessionActivityCounts = {};

  /// Initialize the integration service
  Future<void> initialize() async {
    if (_isInitialized) return;

    _questService.initializeDailyQuests();

    _isInitialized = true;
    debugPrint('QuestIntegrationService: Initialized');
  }

  /// Called when a user studies a flashcard
  Future<void> onCardStudied({
    required String cardId,
    required String deckId,
    required int difficulty,
    bool perfect = false,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      // Update study quest progress
      _questService.updateQuestProgress(QuestCategory.study, 1);

      // Track perfect answers for mastery quests
      if (perfect) {
        _incrementSessionCount('perfect_cards');
        final perfectCount = _sessionActivityCounts['perfect_cards'] ?? 0;

        // Check mastery quest thresholds
        if (perfectCount % 5 == 0) {
          _questService.updateQuestProgress(QuestCategory.mastery, 1);
        }
      }

      // Track speed for speed quests (handled externally by timing)
      _incrementSessionCount('cards_studied');

      debugPrint('QuestIntegration: Card studied - Quest progress updated');
    } catch (e) {
      debugPrint('QuestIntegration: Error updating card study progress: $e');
    }
  }

  /// Called when a user completes a study session
  Future<void> onStudySessionCompleted({
    required String sessionId,
    required int cardsStudied,
    required int duration,
    required double accuracy,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      // Update study quest with bulk progress
      _questService.updateQuestProgress(QuestCategory.study, cardsStudied);

      // Check for speed achievements (fast sessions)
      if (duration < 300 && cardsStudied >= 10) {
        // Less than 5 minutes for 10+ cards
        _questService.updateQuestProgress(QuestCategory.speed, 1);
      }

      // Check for mastery (high accuracy sessions)
      if (accuracy >= 90.0 && cardsStudied >= 5) {
        _questService.updateQuestProgress(QuestCategory.mastery, 1);
      }

      debugPrint(
          'QuestIntegration: Study session completed - Multiple quest updates');
    } catch (e) {
      debugPrint('QuestIntegration: Error updating study session progress: $e');
    }
  }

  /// Called when a user wins a battle
  Future<void> onBattleWon({
    required String battleId,
    required String opponentId,
    required int score,
    required int opponentScore,
    bool perfect = false,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      // Update study quest (battles count as study activity)
      _questService.updateQuestProgress(QuestCategory.study, 1);

      // Track battle-specific achievements
      _incrementSessionCount('battles_won');

      // Check for perfect battles (mastery)
      if (perfect || score >= opponentScore * 2) {
        _questService.updateQuestProgress(QuestCategory.mastery, 1);
      }

      debugPrint('QuestIntegration: Battle won - Quest progress updated');
    } catch (e) {
      debugPrint('QuestIntegration: Error updating battle progress: $e');
    }
  }

  /// Called when a user's streak increases
  Future<void> onStreakIncreased({
    required int currentStreak,
    required int previousStreak,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      // Only update if streak actually increased
      if (currentStreak > previousStreak) {
        _questService.updateQuestProgress(QuestCategory.streak, 1);

        // Bonus for milestone streaks
        if (currentStreak % 7 == 0) {
          // Weekly milestone
          _questService.updateQuestProgress(QuestCategory.mastery, 1);
        }

        debugPrint(
            'QuestIntegration: Streak increased to $currentStreak - Quest updated');
      }
    } catch (e) {
      debugPrint('QuestIntegration: Error updating streak progress: $e');
    }
  }

  /// Called when a user maintains their daily streak
  Future<void> onStreakMaintained({
    required int streakDays,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      _questService.updateQuestProgress(QuestCategory.streak, 1);
      debugPrint('QuestIntegration: Streak maintained at $streakDays days');
    } catch (e) {
      debugPrint('QuestIntegration: Error updating streak maintenance: $e');
    }
  }

  /// Called when a user interacts with social features
  Future<void> onSocialInteraction({
    required String
        interactionType, // 'friend_added', 'message_sent', 'group_joined'
    Map<String, dynamic>? metadata,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      _questService.updateQuestProgress(QuestCategory.social, 1);

      _incrementSessionCount('social_interactions');

      debugPrint(
          'QuestIntegration: Social interaction ($interactionType) - Quest updated');
    } catch (e) {
      debugPrint('QuestIntegration: Error updating social progress: $e');
    }
  }

  /// Called when a user completes a quest
  Future<void> onQuestCompleted({
    required String questId,
    required int xpReward,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      _incrementSessionCount('quests_completed');

      debugPrint(
          'QuestIntegration: Quest completed - $xpReward XP will be awarded by XP service');
    } catch (e) {
      debugPrint('QuestIntegration: Error handling quest completion: $e');
    }
  }

  /// Called when a user achieves a speed-based milestone
  Future<void> onSpeedMilestone({
    required String activityType,
    required int timeSeconds,
    required int itemsCompleted,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      final itemsPerMinute = (itemsCompleted / (timeSeconds / 60.0));

      // Fast pace threshold: 2+ items per minute
      if (itemsPerMinute >= 2.0) {
        _questService.updateQuestProgress(QuestCategory.speed, 1);
        debugPrint(
            'QuestIntegration: Speed milestone - ${itemsPerMinute.toStringAsFixed(1)} items/min');
      }
    } catch (e) {
      debugPrint('QuestIntegration: Error updating speed milestone: $e');
    }
  }

  /// Called when a user achieves perfect accuracy
  Future<void> onPerfectAccuracy({
    required String activityType,
    required int itemCount,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      if (itemCount >= 5) {
        // Minimum threshold for "perfect"
        _questService.updateQuestProgress(QuestCategory.mastery, 1);
        debugPrint('QuestIntegration: Perfect accuracy on $itemCount items');
      }
    } catch (e) {
      debugPrint('QuestIntegration: Error updating perfect accuracy: $e');
    }
  }

  /// Get current session activity statistics
  Map<String, int> getSessionStats() {
    return Map.from(_sessionActivityCounts);
  }

  /// Reset session counters (call this when user logs out or at midnight)
  void resetSessionCounters() {
    _sessionActivityCounts.clear();
    debugPrint('QuestIntegration: Session counters reset');
  }

  /// Check and notify about quest progress
  Future<List<Quest>> checkQuestProgress() async {
    if (!_isInitialized) await initialize();

    try {
      final activeQuests = _questService.activeQuests;
      final completedQuests = <Quest>[];

      for (final quest in activeQuests) {
        if (quest.completed) {
          completedQuests.add(quest);
        }
      }

      if (completedQuests.isNotEmpty) {
        debugPrint(
            'QuestIntegration: ${completedQuests.length} quests completed');
      }

      return completedQuests;
    } catch (e) {
      debugPrint('QuestIntegration: Error checking quest progress: $e');
      return [];
    }
  }

  /// Batch update for multiple activities (optimization)
  Future<void> batchUpdate(List<Map<String, dynamic>> activities) async {
    if (!_isInitialized) await initialize();

    try {
      for (final activity in activities) {
        final type = activity['type'] as String?;

        switch (type) {
          case 'card_studied':
            await onCardStudied(
              cardId: activity['cardId'] ?? '',
              deckId: activity['deckId'] ?? '',
              difficulty: activity['difficulty'] ?? 3,
              perfect: activity['perfect'] ?? false,
            );
            break;
          case 'battle_won':
            await onBattleWon(
              battleId: activity['battleId'] ?? '',
              opponentId: activity['opponentId'] ?? '',
              score: activity['score'] ?? 0,
              opponentScore: activity['opponentScore'] ?? 0,
              perfect: activity['perfect'] ?? false,
            );
            break;
          case 'streak_maintained':
            await onStreakMaintained(
              streakDays: activity['streakDays'] ?? 1,
            );
            break;
          case 'social_interaction':
            await onSocialInteraction(
              interactionType: activity['interactionType'] ?? 'unknown',
              metadata: activity['metadata'],
            );
            break;
        }
      }

      debugPrint(
          'QuestIntegration: Batch update completed - ${activities.length} activities');
    } catch (e) {
      debugPrint('QuestIntegration: Error in batch update: $e');
    }
  }

  // Helper methods

  void _incrementSessionCount(String key) {
    _sessionActivityCounts[key] = (_sessionActivityCounts[key] ?? 0) + 1;
  }

  /// Get quest service instance (for direct access if needed)
  DailyQuestService get questService => _questService;

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Dispose and cleanup
  @override
  void dispose() {
    _sessionActivityCounts.clear();
    super.dispose();
  }
}
