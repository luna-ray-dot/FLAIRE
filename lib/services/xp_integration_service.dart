import 'package:flutter/foundation.dart';
import 'dart:async';

/// Types of events that award XP in the application
enum XPEventType {
  // Study-related events
  cardStudied,
  deckCompleted,
  studySessionCompleted,
  perfectCard,

  // Battle-related events
  battleWon,
  battleLost,
  perfectBattle,
  battleStreak,

  // Quest-related events
  questCompleted,
  dailyQuestsCompleted,
  weeklyQuestCompleted,

  // Achievement events
  achievementUnlocked,
  firstTimeAchievement,
  rareAchievement,

  // Streak events
  streakMaintained,
  weeklyStreak,
  monthlyStreak,

  // Social events
  friendAdded,
  groupCreated,
  helpedFriend,

  // Mastery events
  topicMastered,
  perfectScore,
  speedBonus,

  // Special events
  dailyLogin,
  comeback,
  milestone,
}

/// Configuration for XP awards
class XPEventConfig {
  final XPEventType type;
  final int baseXP;
  final double multiplier;
  final String description;
  final bool notifyUser;

  const XPEventConfig({
    required this.type,
    required this.baseXP,
    this.multiplier = 1.0,
    required this.description,
    this.notifyUser = true,
  });
}

/// Service that integrates XP rewards across all app activities
/// Centralized XP management with event-based architecture
class XPIntegrationService extends ChangeNotifier {
  static final XPIntegrationService _instance =
      XPIntegrationService._internal();
  factory XPIntegrationService() => _instance;
  XPIntegrationService._internal() {
    _initializeEventConfigs();
  }

  bool _isInitialized = false;
  final Map<XPEventType, XPEventConfig> _eventConfigs = {};
  final StreamController<XPEventNotification> _xpEventController =
      StreamController.broadcast();

  // Statistics tracking
  final Map<String, int> _dailyXPByType = {};
  final Map<String, int> _totalXPByType = {};
  int _sessionXP = 0;

  /// Initialize the integration service
  Future<void> initialize() async {
    if (_isInitialized) return;

    _isInitialized = true;

    debugPrint(
        'XPIntegrationService: Initialized with ${_eventConfigs.length} event types');
  }

  /// Stream of XP events for UI notifications
  Stream<XPEventNotification> get xpEventStream => _xpEventController.stream;

  /// Initialize XP event configurations
  void _initializeEventConfigs() {
    _eventConfigs.addAll({
      // Study events
      XPEventType.cardStudied: const XPEventConfig(
        type: XPEventType.cardStudied,
        baseXP: 10,
        description: 'Studied a flashcard',
        notifyUser: false,
      ),
      XPEventType.deckCompleted: const XPEventConfig(
        type: XPEventType.deckCompleted,
        baseXP: 50,
        description: 'Completed a deck',
      ),
      XPEventType.studySessionCompleted: const XPEventConfig(
        type: XPEventType.studySessionCompleted,
        baseXP: 30,
        description: 'Completed study session',
      ),
      XPEventType.perfectCard: const XPEventConfig(
        type: XPEventType.perfectCard,
        baseXP: 15,
        multiplier: 1.5,
        description: 'Perfect answer!',
      ),

      // Battle events
      XPEventType.battleWon: const XPEventConfig(
        type: XPEventType.battleWon,
        baseXP: 50,
        description: 'Won a battle',
      ),
      XPEventType.battleLost: const XPEventConfig(
        type: XPEventType.battleLost,
        baseXP: 10,
        description: 'Participated in battle',
        notifyUser: false,
      ),
      XPEventType.perfectBattle: const XPEventConfig(
        type: XPEventType.perfectBattle,
        baseXP: 100,
        multiplier: 2.0,
        description: 'Perfect battle victory!',
      ),
      XPEventType.battleStreak: const XPEventConfig(
        type: XPEventType.battleStreak,
        baseXP: 75,
        multiplier: 1.5,
        description: 'Battle win streak!',
      ),

      // Quest events
      XPEventType.questCompleted: const XPEventConfig(
        type: XPEventType.questCompleted,
        baseXP: 100,
        description: 'Completed a quest',
      ),
      XPEventType.dailyQuestsCompleted: const XPEventConfig(
        type: XPEventType.dailyQuestsCompleted,
        baseXP: 200,
        multiplier: 1.5,
        description: 'Completed all daily quests!',
      ),
      XPEventType.weeklyQuestCompleted: const XPEventConfig(
        type: XPEventType.weeklyQuestCompleted,
        baseXP: 500,
        multiplier: 2.0,
        description: 'Completed weekly quest!',
      ),

      // Achievement events
      XPEventType.achievementUnlocked: const XPEventConfig(
        type: XPEventType.achievementUnlocked,
        baseXP: 150,
        description: 'Achievement unlocked',
      ),
      XPEventType.firstTimeAchievement: const XPEventConfig(
        type: XPEventType.firstTimeAchievement,
        baseXP: 200,
        multiplier: 1.5,
        description: 'First achievement unlocked!',
      ),
      XPEventType.rareAchievement: const XPEventConfig(
        type: XPEventType.rareAchievement,
        baseXP: 300,
        multiplier: 2.5,
        description: 'Rare achievement unlocked!',
      ),

      // Streak events
      XPEventType.streakMaintained: const XPEventConfig(
        type: XPEventType.streakMaintained,
        baseXP: 25,
        description: 'Streak maintained',
      ),
      XPEventType.weeklyStreak: const XPEventConfig(
        type: XPEventType.weeklyStreak,
        baseXP: 100,
        multiplier: 1.5,
        description: '7-day streak!',
      ),
      XPEventType.monthlyStreak: const XPEventConfig(
        type: XPEventType.monthlyStreak,
        baseXP: 500,
        multiplier: 3.0,
        description: '30-day streak!',
      ),

      // Social events
      XPEventType.friendAdded: const XPEventConfig(
        type: XPEventType.friendAdded,
        baseXP: 20,
        description: 'Added a friend',
      ),
      XPEventType.groupCreated: const XPEventConfig(
        type: XPEventType.groupCreated,
        baseXP: 50,
        description: 'Created a study group',
      ),
      XPEventType.helpedFriend: const XPEventConfig(
        type: XPEventType.helpedFriend,
        baseXP: 30,
        description: 'Helped a friend',
      ),

      // Mastery events
      XPEventType.topicMastered: const XPEventConfig(
        type: XPEventType.topicMastered,
        baseXP: 200,
        multiplier: 2.0,
        description: 'Topic mastered!',
      ),
      XPEventType.perfectScore: const XPEventConfig(
        type: XPEventType.perfectScore,
        baseXP: 100,
        multiplier: 1.5,
        description: 'Perfect score!',
      ),
      XPEventType.speedBonus: const XPEventConfig(
        type: XPEventType.speedBonus,
        baseXP: 50,
        description: 'Speed bonus!',
      ),

      // Special events
      XPEventType.dailyLogin: const XPEventConfig(
        type: XPEventType.dailyLogin,
        baseXP: 10,
        description: 'Daily login',
        notifyUser: false,
      ),
      XPEventType.comeback: const XPEventConfig(
        type: XPEventType.comeback,
        baseXP: 50,
        description: 'Welcome back!',
      ),
      XPEventType.milestone: const XPEventConfig(
        type: XPEventType.milestone,
        baseXP: 250,
        multiplier: 2.0,
        description: 'Milestone achieved!',
      ),
    });
  }

  /// Award XP for an event
  Future<XPEventResult> awardXP(
    XPEventType eventType, {
    int? customXP,
    double? customMultiplier,
    Map<String, dynamic>? context,
    bool silent = false,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      final config = _eventConfigs[eventType];
      if (config == null) {
        debugPrint('XPIntegration: Unknown event type: $eventType');
        return XPEventResult(success: false, xpAwarded: 0);
      }

      // Calculate XP
      final baseXP = customXP ?? config.baseXP;
      final multiplier = customMultiplier ?? config.multiplier;
      final totalXP = (baseXP * multiplier).round();

      // Track statistics
      _trackXPAwarded(eventType, totalXP);

      // Notify listeners if not silent
      if (!silent && config.notifyUser) {
        final notification = XPEventNotification(
          eventType: eventType,
          xpAwarded: totalXP,
          description: config.description,
          timestamp: DateTime.now(),
        );
        _xpEventController.add(notification);
      }

      debugPrint('XPIntegration: Awarded $totalXP XP for ${eventType.name}');

      return XPEventResult(
        success: true,
        xpAwarded: totalXP,
        description: config.description,
        leveledUp: false, // Will be checked by consuming service
      );
    } catch (e) {
      debugPrint('XPIntegration: Error awarding XP: $e');
      return XPEventResult(success: false, xpAwarded: 0);
    }
  }

  /// Award XP with custom event name (for dynamic events)
  Future<XPEventResult> awardCustomXP(
    String eventName,
    int xpAmount, {
    String? description,
    bool notify = true,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      _sessionXP += xpAmount;
      _dailyXPByType[eventName] = (_dailyXPByType[eventName] ?? 0) + xpAmount;
      _totalXPByType[eventName] = (_totalXPByType[eventName] ?? 0) + xpAmount;

      if (notify) {
        final notification = XPEventNotification(
          eventType: XPEventType.milestone, // Generic type
          xpAwarded: xpAmount,
          description: description ?? 'Earned XP: $eventName',
          timestamp: DateTime.now(),
        );
        _xpEventController.add(notification);
      }

      return XPEventResult(
        success: true,
        xpAwarded: xpAmount,
        description: description,
        leveledUp: false,
      );
    } catch (e) {
      debugPrint('XPIntegration: Error awarding custom XP: $e');
      return XPEventResult(success: false, xpAwarded: 0);
    }
  }

  /// Batch award XP for multiple events
  Future<List<XPEventResult>> batchAwardXP(
    List<Map<String, dynamic>> events,
  ) async {
    if (!_isInitialized) await initialize();

    final results = <XPEventResult>[];

    for (final event in events) {
      final eventType = event['type'] as XPEventType?;
      if (eventType == null) continue;

      final result = await awardXP(
        eventType,
        customXP: event['customXP'],
        customMultiplier: event['customMultiplier'],
        context: event['context'],
        silent: event['silent'] ?? false,
      );

      results.add(result);
    }

    debugPrint('XPIntegration: Batch awarded XP for ${results.length} events');
    return results;
  }

  /// Track XP statistics
  void _trackXPAwarded(XPEventType eventType, int xp) {
    _sessionXP += xp;

    final eventName = eventType.name;
    _dailyXPByType[eventName] = (_dailyXPByType[eventName] ?? 0) + xp;
    _totalXPByType[eventName] = (_totalXPByType[eventName] ?? 0) + xp;
  }

  /// Get session XP total
  int getSessionXP() => _sessionXP;

  /// Get daily XP by event type
  Map<String, int> getDailyXPBreakdown() => Map.from(_dailyXPByType);

  /// Get total XP by event type
  Map<String, int> getTotalXPBreakdown() => Map.from(_totalXPByType);

  /// Reset daily statistics (call at midnight)
  void resetDailyStats() {
    _dailyXPByType.clear();
    debugPrint('XPIntegration: Daily stats reset');
  }

  /// Reset session XP (call on logout)
  void resetSessionXP() {
    _sessionXP = 0;
    debugPrint('XPIntegration: Session XP reset');
  }

  /// Get event configuration
  XPEventConfig? getEventConfig(XPEventType type) => _eventConfigs[type];

  /// Get all event configurations
  Map<XPEventType, XPEventConfig> getAllEventConfigs() =>
      Map.from(_eventConfigs);

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Dispose and cleanup
  @override
  void dispose() {
    _xpEventController.close();
    super.dispose();
  }
}

/// Result of an XP award event
class XPEventResult {
  final bool success;
  final int xpAwarded;
  final String? description;
  final bool leveledUp;

  XPEventResult({
    required this.success,
    required this.xpAwarded,
    this.description,
    this.leveledUp = false,
  });
}

/// Notification for XP events
class XPEventNotification {
  final XPEventType eventType;
  final int xpAwarded;
  final String description;
  final DateTime timestamp;

  XPEventNotification({
    required this.eventType,
    required this.xpAwarded,
    required this.description,
    required this.timestamp,
  });
}
