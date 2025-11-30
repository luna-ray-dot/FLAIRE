import 'dart:math';
import 'package:flutter/foundation.dart';
import 'app_sound_notification_service.dart';

/// Advanced XP system with streaks, combos, and achievements
///
/// Features:
/// - Base XP + multipliers
/// - Streak bonuses (daily login, study streaks)
/// - Combo system (consecutive correct answers)
/// - Achievement unlocks
/// - Level progression
/// - XP boosts and power-ups

/// XP event type
enum XPEventType {
  cardStudied,
  cardMastered,
  dailyGoalReached,
  streakMaintained,
  achievementUnlocked,
  questCompleted,
  battleWon,
  perfectScore,
}

/// Achievement definition
class Achievement {
  final String id;
  final String title;
  final String description;
  final int xpReward;
  final String iconName;
  final int requirement;
  final String category;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.xpReward,
    required this.iconName,
    required this.requirement,
    required this.category,
  });
}

/// Player level info
class LevelInfo {
  final int level;
  final int currentXP;
  final int xpForNextLevel;
  final double progress;
  final String title;

  LevelInfo({
    required this.level,
    required this.currentXP,
    required this.xpForNextLevel,
    required this.progress,
    required this.title,
  });
}

/// XP transaction record
class XPTransaction {
  final DateTime timestamp;
  final XPEventType eventType;
  final int baseXP;
  final double multiplier;
  final int totalXP;
  final String description;

  XPTransaction({
    required this.timestamp,
    required this.eventType,
    required this.baseXP,
    required this.multiplier,
    required this.totalXP,
    required this.description,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'eventType': eventType.index,
        'baseXP': baseXP,
        'multiplier': multiplier,
        'totalXP': totalXP,
        'description': description,
      };

  factory XPTransaction.fromJson(Map<String, dynamic> json) {
    return XPTransaction(
      timestamp: DateTime.parse(json['timestamp']),
      eventType: XPEventType.values[json['eventType']],
      baseXP: json['baseXP'],
      multiplier: json['multiplier'].toDouble(),
      totalXP: json['totalXP'],
      description: json['description'],
    );
  }
}

/// Advanced XP service
class AdvancedXPService extends ChangeNotifier {
  int _totalXP = 0;
  int _currentStreak = 0;
  int _currentCombo = 0;
  int _maxCombo = 0;
  DateTime? _lastActivityDate;
  final List<String> _unlockedAchievements = [];
  final List<XPTransaction> _transactions = [];
  final Map<String, int> _statistics = {};

  // XP base values
  static const int _baseCardStudied = 10;
  static const int _baseCardMastered = 50;
  static const int _baseDailyGoal = 100;
  static const int _baseAchievement = 200;
  static const int _baseQuest = 150;
  static const int _baseBattle = 75;

  // Multipliers
  static const double _streakMultiplier = 0.1; // +10% per week streak
  static const double _comboMultiplier = 0.05; // +5% per combo level
  static const double _maxMultiplier = 3.0;

  int get totalXP => _totalXP;
  int get currentStreak => _currentStreak;
  int get currentCombo => _currentCombo;
  int get maxCombo => _maxCombo;

  /// Get current level info
  LevelInfo getLevelInfo() {
    final level = _calculateLevel(_totalXP);
    final xpForCurrentLevel = _getXPForLevel(level);
    final xpForNextLevel = _getXPForLevel(level + 1);
    final currentLevelXP = _totalXP - xpForCurrentLevel;
    final xpNeeded = xpForNextLevel - xpForCurrentLevel;
    final progress = currentLevelXP / xpNeeded;

    return LevelInfo(
      level: level,
      currentXP: currentLevelXP,
      xpForNextLevel: xpNeeded,
      progress: progress,
      title: _getLevelTitle(level),
    );
  }

  /// Calculate level from total XP
  int _calculateLevel(int xp) {
    // Level formula: sqrt(XP / 100)
    // Level 1: 100 XP
    // Level 2: 400 XP
    // Level 3: 900 XP
    // Level 10: 10,000 XP
    // Level 50: 250,000 XP
    return sqrt(xp / 100).floor().clamp(1, 100);
  }

  /// Get XP required for a specific level
  int _getXPForLevel(int level) {
    return (level * level * 100);
  }

  /// Get level title
  String _getLevelTitle(int level) {
    if (level >= 50) return 'Grand Master';
    if (level >= 40) return 'Master';
    if (level >= 30) return 'Expert';
    if (level >= 20) return 'Adept';
    if (level >= 10) return 'Scholar';
    if (level >= 5) return 'Apprentice';
    return 'Novice';
  }

  /// Award XP for an event
  int awardXP(XPEventType eventType, {String? description}) {
    _updateStreak();

    final baseXP = _getBaseXP(eventType);
    final multiplier = _calculateMultiplier();
    final totalXP = (baseXP * multiplier).round();

    _totalXP += totalXP;
    _updateStatistic(eventType.toString(), totalXP);

    _transactions.add(XPTransaction(
      timestamp: DateTime.now(),
      eventType: eventType,
      baseXP: baseXP,
      multiplier: multiplier,
      totalXP: totalXP,
      description: description ?? _getEventDescription(eventType),
    ));

    // Keep last 100 transactions
    if (_transactions.length > 100) {
      _transactions.removeAt(0);
    }

    _checkAchievements();
    notifyListeners();

    return totalXP;
  }

  /// Get base XP for event type
  int _getBaseXP(XPEventType eventType) {
    switch (eventType) {
      case XPEventType.cardStudied:
        return _baseCardStudied;
      case XPEventType.cardMastered:
        return _baseCardMastered;
      case XPEventType.dailyGoalReached:
        return _baseDailyGoal;
      case XPEventType.achievementUnlocked:
        return _baseAchievement;
      case XPEventType.questCompleted:
        return _baseQuest;
      case XPEventType.battleWon:
        return _baseBattle;
      case XPEventType.perfectScore:
        return _baseCardMastered * 2;
      case XPEventType.streakMaintained:
        return _currentStreak * 10;
    }
  }

  /// Calculate total multiplier
  double _calculateMultiplier() {
    double multiplier = 1.0;

    // Streak bonus: +10% per week
    final streakWeeks = (_currentStreak / 7).floor();
    multiplier += streakWeeks * _streakMultiplier;

    // Combo bonus: +5% per combo level (every 5 correct)
    final comboLevel = (_currentCombo / 5).floor();
    multiplier += comboLevel * _comboMultiplier;

    return multiplier.clamp(1.0, _maxMultiplier);
  }

  /// Update daily streak
  void _updateStreak() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (_lastActivityDate == null) {
      _currentStreak = 1;
      _lastActivityDate = today;
      return;
    }

    final lastDate = DateTime(
      _lastActivityDate!.year,
      _lastActivityDate!.month,
      _lastActivityDate!.day,
    );

    final daysDiff = today.difference(lastDate).inDays;

    if (daysDiff == 0) {
      // Same day, no change
      return;
    } else if (daysDiff == 1) {
      // Next day, increment streak
      _currentStreak++;
      _lastActivityDate = today;

      // Award streak bonus every 7 days
      if (_currentStreak % 7 == 0) {
        awardXP(XPEventType.streakMaintained,
            description: '$_currentStreak day streak!');
      }
    } else {
      // Streak broken
      _currentStreak = 1;
      _lastActivityDate = today;
    }
  }

  /// Increment combo (consecutive correct answers)
  void incrementCombo() {
    _currentCombo++;
    if (_currentCombo > _maxCombo) {
      _maxCombo = _currentCombo;
    }

    // Award bonus XP at combo milestones
    if (_currentCombo % 10 == 0) {
      final bonusXP = _currentCombo * 5;
      _totalXP += bonusXP;
      _transactions.add(XPTransaction(
        timestamp: DateTime.now(),
        eventType: XPEventType.perfectScore,
        baseXP: bonusXP,
        multiplier: 1.0,
        totalXP: bonusXP,
        description: '${_currentCombo}x Combo Bonus!',
      ));
    }

    notifyListeners();
  }

  /// Break combo
  void breakCombo() {
    _currentCombo = 0;
    notifyListeners();
  }

  /// Get event description
  String _getEventDescription(XPEventType eventType) {
    switch (eventType) {
      case XPEventType.cardStudied:
        return 'Studied a flashcard';
      case XPEventType.cardMastered:
        return 'Mastered a flashcard';
      case XPEventType.dailyGoalReached:
        return 'Reached daily goal';
      case XPEventType.achievementUnlocked:
        return 'Unlocked achievement';
      case XPEventType.questCompleted:
        return 'Completed quest';
      case XPEventType.battleWon:
        return 'Won battle';
      case XPEventType.perfectScore:
        return 'Perfect score';
      case XPEventType.streakMaintained:
        return 'Maintained streak';
    }
  }

  /// Update statistic
  void _updateStatistic(String key, int value) {
    _statistics[key] = (_statistics[key] ?? 0) + value;
  }

  /// Check and unlock achievements
  void _checkAchievements() {
    final achievements = _getAchievementDefinitions();

    for (final achievement in achievements) {
      if (_unlockedAchievements.contains(achievement.id)) {
        continue;
      }

      if (_isAchievementUnlocked(achievement)) {
        _unlockAchievement(achievement);
      }
    }
  }

  /// Check if achievement is unlocked
  bool _isAchievementUnlocked(Achievement achievement) {
    switch (achievement.category) {
      case 'streak':
        return _currentStreak >= achievement.requirement;
      case 'combo':
        return _maxCombo >= achievement.requirement;
      case 'level':
        return getLevelInfo().level >= achievement.requirement;
      case 'xp':
        return _totalXP >= achievement.requirement;
      default:
        return false;
    }
  }

  /// Unlock achievement
  void _unlockAchievement(Achievement achievement) {
    _unlockedAchievements.add(achievement.id);
    awardXP(
      XPEventType.achievementUnlocked,
      description: 'Unlocked: ${achievement.title}',
    );

    // 🔊 Play achievement sound
    AppSoundNotificationService.instance.onAchievementUnlocked(
      achievementName: achievement.title,
      userId: '', // No user ID available in this context
    );
  }

  /// Get achievement definitions
  List<Achievement> _getAchievementDefinitions() {
    return [
      Achievement(
        id: 'streak_7',
        title: 'Week Warrior',
        description: 'Maintain a 7-day streak',
        xpReward: 200,
        iconName: 'fire',
        requirement: 7,
        category: 'streak',
      ),
      Achievement(
        id: 'streak_30',
        title: 'Monthly Master',
        description: 'Maintain a 30-day streak',
        xpReward: 1000,
        iconName: 'calendar',
        requirement: 30,
        category: 'streak',
      ),
      Achievement(
        id: 'combo_10',
        title: 'Combo Starter',
        description: 'Reach a 10x combo',
        xpReward: 150,
        iconName: 'flash',
        requirement: 10,
        category: 'combo',
      ),
      Achievement(
        id: 'combo_50',
        title: 'Combo Master',
        description: 'Reach a 50x combo',
        xpReward: 500,
        iconName: 'star',
        requirement: 50,
        category: 'combo',
      ),
      Achievement(
        id: 'level_10',
        title: 'Scholar',
        description: 'Reach level 10',
        xpReward: 300,
        iconName: 'book',
        requirement: 10,
        category: 'level',
      ),
      Achievement(
        id: 'level_25',
        title: 'Expert',
        description: 'Reach level 25',
        xpReward: 750,
        iconName: 'trophy',
        requirement: 25,
        category: 'level',
      ),
    ];
  }

  /// Get all achievements with unlock status
  List<Map<String, dynamic>> getAchievements() {
    return _getAchievementDefinitions().map((achievement) {
      return {
        'achievement': achievement,
        'unlocked': _unlockedAchievements.contains(achievement.id),
        'progress': _getAchievementProgress(achievement),
      };
    }).toList();
  }

  /// Get achievement progress (0.0 to 1.0)
  double _getAchievementProgress(Achievement achievement) {
    double current = 0;

    switch (achievement.category) {
      case 'streak':
        current = _currentStreak.toDouble();
        break;
      case 'combo':
        current = _maxCombo.toDouble();
        break;
      case 'level':
        current = getLevelInfo().level.toDouble();
        break;
      case 'xp':
        current = _totalXP.toDouble();
        break;
    }

    return (current / achievement.requirement).clamp(0.0, 1.0);
  }

  /// Get recent transactions
  List<XPTransaction> getRecentTransactions({int limit = 10}) {
    return _transactions.reversed.take(limit).toList();
  }

  /// Get XP statistics
  Map<String, dynamic> getStatistics() {
    return {
      'totalXP': _totalXP,
      'currentStreak': _currentStreak,
      'maxCombo': _maxCombo,
      'currentCombo': _currentCombo,
      'level': getLevelInfo().level,
      'achievementsUnlocked': _unlockedAchievements.length,
      'currentMultiplier': _calculateMultiplier(),
    };
  }

  /// Load state from storage
  Future<void> loadState(Map<String, dynamic> data) async {
    _totalXP = data['totalXP'] ?? 0;
    _currentStreak = data['currentStreak'] ?? 0;
    _currentCombo = data['currentCombo'] ?? 0;
    _maxCombo = data['maxCombo'] ?? 0;
    _lastActivityDate = data['lastActivityDate'] != null
        ? DateTime.parse(data['lastActivityDate'])
        : null;

    if (data['unlockedAchievements'] != null) {
      _unlockedAchievements.clear();
      _unlockedAchievements.addAll(
        (data['unlockedAchievements'] as List).cast<String>(),
      );
    }

    if (data['transactions'] != null) {
      _transactions.clear();
      _transactions.addAll(
        (data['transactions'] as List)
            .map((json) => XPTransaction.fromJson(json)),
      );
    }

    notifyListeners();
  }

  /// Save state to storage
  Map<String, dynamic> saveState() {
    return {
      'totalXP': _totalXP,
      'currentStreak': _currentStreak,
      'currentCombo': _currentCombo,
      'maxCombo': _maxCombo,
      'lastActivityDate': _lastActivityDate?.toIso8601String(),
      'unlockedAchievements': _unlockedAchievements,
      'transactions': _transactions.map((t) => t.toJson()).toList(),
    };
  }
}
