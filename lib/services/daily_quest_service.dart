import 'dart:math';
import 'package:flutter/foundation.dart';
import '../utils/notification_integration.dart';

/// Daily quest system with rotating challenges
///
/// Features:
/// - Daily rotating quests
/// - Quest categories (study, streak, mastery, social)
/// - Progress tracking
/// - Reward calculation
/// - Quest completion history

/// Quest difficulty
enum QuestDifficulty {
  easy,
  medium,
  hard,
  epic,
}

/// Quest category
enum QuestCategory {
  study,
  streak,
  mastery,
  social,
  speed,
}

/// Quest definition
class Quest {
  final String id;
  final String title;
  final String description;
  final QuestCategory category;
  final QuestDifficulty difficulty;
  final int targetValue;
  final int xpReward;
  final int currentProgress;
  final DateTime expiresAt;
  final bool completed;

  Quest({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.difficulty,
    required this.targetValue,
    required this.xpReward,
    this.currentProgress = 0,
    required this.expiresAt,
    this.completed = false,
  });

  double get progress => (currentProgress / targetValue).clamp(0.0, 1.0);

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Quest copyWith({
    int? currentProgress,
    bool? completed,
  }) {
    return Quest(
      id: id,
      title: title,
      description: description,
      category: category,
      difficulty: difficulty,
      targetValue: targetValue,
      xpReward: xpReward,
      currentProgress: currentProgress ?? this.currentProgress,
      expiresAt: expiresAt,
      completed: completed ?? this.completed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.index,
        'difficulty': difficulty.index,
        'targetValue': targetValue,
        'xpReward': xpReward,
        'currentProgress': currentProgress,
        'expiresAt': expiresAt.toIso8601String(),
        'completed': completed,
      };

  factory Quest.fromJson(Map<String, dynamic> json) {
    return Quest(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      category: QuestCategory.values[json['category']],
      difficulty: QuestDifficulty.values[json['difficulty']],
      targetValue: json['targetValue'],
      xpReward: json['xpReward'],
      currentProgress: json['currentProgress'] ?? 0,
      expiresAt: DateTime.parse(json['expiresAt']),
      completed: json['completed'] ?? false,
    );
  }
}

/// Daily quest service
class DailyQuestService extends ChangeNotifier {
  final List<Quest> _activeQuests = [];
  final List<Quest> _completedQuests = [];
  DateTime? _lastQuestRefresh;
  String? _userId; // Track user for notifications

  List<Quest> get activeQuests => List.unmodifiable(_activeQuests);
  List<Quest> get completedQuests => List.unmodifiable(_completedQuests);

  /// Set user ID for notifications
  void setUserId(String userId) {
    _userId = userId;
  }

  /// Initialize daily quests
  void initializeDailyQuests({String? userId}) {
    if (userId != null) _userId = userId;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Check if quests need refresh (new day)
    if (_lastQuestRefresh == null ||
        _lastQuestRefresh!.day != now.day ||
        _lastQuestRefresh!.month != now.month ||
        _lastQuestRefresh!.year != now.year) {
      _refreshDailyQuests();
      _lastQuestRefresh = today;
    }

    // Remove expired quests
    _activeQuests.removeWhere((quest) => quest.isExpired);

    notifyListeners();
  }

  /// Refresh daily quests
  void _refreshDailyQuests() {
    _activeQuests.clear();

    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final endOfDay = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);

    // Generate 3 daily quests: 1 easy, 1 medium, 1 hard
    _activeQuests.add(_generateQuest(QuestDifficulty.easy, endOfDay));
    _activeQuests.add(_generateQuest(QuestDifficulty.medium, endOfDay));
    _activeQuests.add(_generateQuest(QuestDifficulty.hard, endOfDay));

    // 🔔 Send notifications for new daily quests
    _notifyNewQuests();
  }

  /// Send notifications for newly assigned quests
  Future<void> _notifyNewQuests() async {
    if (_userId == null) return;

    // Notify about the hardest quest to entice the user
    final hardestQuest = _activeQuests.lastWhere(
      (q) => q.difficulty == QuestDifficulty.hard,
      orElse: () =>
          _activeQuests.isNotEmpty ? _activeQuests.first : _activeQuests[0],
    );

    await NotificationIntegration.questAssigned(
      userId: _userId!,
      questName: hardestQuest.title,
      questId: hardestQuest.id,
      questDescription: hardestQuest.description,
      xpReward: hardestQuest.xpReward,
    );
  }

  /// Generate random quest
  Quest _generateQuest(QuestDifficulty difficulty, DateTime expiresAt) {
    final random = Random(DateTime.now().millisecondsSinceEpoch);
    final category =
        QuestCategory.values[random.nextInt(QuestCategory.values.length)];

    final templates = _getQuestTemplates(category, difficulty);
    final template = templates[random.nextInt(templates.length)];

    return Quest(
      id: '${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(1000)}',
      title: template['title']!,
      description: template['description']!,
      category: category,
      difficulty: difficulty,
      targetValue: template['target']!,
      xpReward: template['reward']!,
      expiresAt: expiresAt,
    );
  }

  /// Get quest templates
  List<Map<String, dynamic>> _getQuestTemplates(
    QuestCategory category,
    QuestDifficulty difficulty,
  ) {
    int target;
    int reward;

    switch (difficulty) {
      case QuestDifficulty.easy:
        target = 5;
        reward = 50;
        break;
      case QuestDifficulty.medium:
        target = 15;
        reward = 150;
        break;
      case QuestDifficulty.hard:
        target = 30;
        reward = 300;
        break;
      case QuestDifficulty.epic:
        target = 50;
        reward = 500;
        break;
    }

    switch (category) {
      case QuestCategory.study:
        return [
          {
            'title': 'Study Session',
            'description': 'Study $target flashcards',
            'target': target,
            'reward': reward,
          },
          {
            'title': 'Knowledge Builder',
            'description': 'Complete $target card reviews',
            'target': target,
            'reward': reward,
          },
        ];

      case QuestCategory.streak:
        final days = (target / 5).ceil();
        return [
          {
            'title': 'Consistency Champion',
            'description': 'Maintain your $days-day streak',
            'target': days,
            'reward': reward,
          },
        ];

      case QuestCategory.mastery:
        return [
          {
            'title': 'Perfect Performance',
            'description': 'Master $target cards today',
            'target': target,
            'reward': reward,
          },
          {
            'title': 'Accuracy Expert',
            'description': 'Achieve ${(target * 2)}% accuracy',
            'target': target * 2,
            'reward': reward,
          },
        ];

      case QuestCategory.social:
        return [
          {
            'title': 'Battle Champion',
            'description': 'Win ${(target / 5).ceil()} battles',
            'target': (target / 5).ceil(),
            'reward': reward,
          },
        ];

      case QuestCategory.speed:
        return [
          {
            'title': 'Speed Runner',
            'description': 'Complete ${target * 2} cards in under 10 minutes',
            'target': target * 2,
            'reward': reward,
          },
          {
            'title': 'Combo Master',
            'description': 'Achieve a ${target}x combo',
            'target': target,
            'reward': reward,
          },
        ];
    }
  }

  /// Update quest progress
  void updateQuestProgress(QuestCategory category, int value,
      {String? userId}) {
    if (userId != null) _userId = userId;
    bool updated = false;

    for (var i = 0; i < _activeQuests.length; i++) {
      final quest = _activeQuests[i];

      if (quest.completed || quest.category != category) {
        continue;
      }

      final newProgress = quest.currentProgress + value;
      final completed = newProgress >= quest.targetValue;

      _activeQuests[i] = quest.copyWith(
        currentProgress: newProgress.clamp(0, quest.targetValue),
        completed: completed,
      );

      if (completed) {
        _completedQuests.add(_activeQuests[i]);
        // 🔔 Send quest completed notification
        _notifyQuestCompleted(_activeQuests[i]);
      } else if (newProgress > quest.currentProgress) {
        // 🔔 Send progress notification at 50% and 75% milestones
        final oldPercent =
            (quest.currentProgress / quest.targetValue * 100).round();
        final newPercent = (newProgress / quest.targetValue * 100).round();
        if ((oldPercent < 50 && newPercent >= 50) ||
            (oldPercent < 75 && newPercent >= 75)) {
          _notifyQuestProgress(_activeQuests[i]);
        }
      }

      updated = true;
    }

    if (updated) {
      notifyListeners();
    }
  }

  /// Send quest completed notification
  Future<void> _notifyQuestCompleted(Quest quest) async {
    if (_userId == null) return;

    await NotificationIntegration.questCompleted(
      userId: _userId!,
      questName: quest.title,
      questId: quest.id,
      xpEarned: quest.xpReward,
    );
  }

  /// Send quest progress notification
  Future<void> _notifyQuestProgress(Quest quest) async {
    if (_userId == null) return;

    await NotificationIntegration.questProgress(
      userId: _userId!,
      questName: quest.title,
      questId: quest.id,
      currentProgress: quest.currentProgress,
      targetProgress: quest.targetValue,
    );
  }

  /// Complete quest manually
  void completeQuest(String questId, {String? userId}) {
    if (userId != null) _userId = userId;

    final index = _activeQuests.indexWhere((q) => q.id == questId);
    if (index == -1) return;

    final quest = _activeQuests[index];
    if (quest.completed) return;

    _activeQuests[index] = quest.copyWith(
      currentProgress: quest.targetValue,
      completed: true,
    );

    _completedQuests.add(_activeQuests[index]);

    // 🔔 Send quest completed notification
    _notifyQuestCompleted(_activeQuests[index]);

    notifyListeners();
  }

  /// Get quest statistics
  Map<String, dynamic> getStatistics() {
    final completedToday = _completedQuests.where((quest) {
      final now = DateTime.now();
      final questDate = quest.expiresAt.subtract(const Duration(days: 1));
      return questDate.day == now.day &&
          questDate.month == now.month &&
          questDate.year == now.year;
    }).length;

    final totalXPEarned =
        _completedQuests.fold<int>(0, (sum, quest) => sum + quest.xpReward);

    final completionRate =
        _activeQuests.isEmpty ? 0.0 : completedToday / _activeQuests.length;

    return {
      'activeQuests': _activeQuests.length,
      'completedToday': completedToday,
      'totalCompleted': _completedQuests.length,
      'totalXPEarned': totalXPEarned,
      'completionRate': completionRate,
    };
  }

  /// Get quests by category
  List<Quest> getQuestsByCategory(QuestCategory category) {
    return _activeQuests.where((quest) => quest.category == category).toList();
  }

  /// Get completed quests from last N days
  List<Quest> getRecentCompletedQuests({int days = 7}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return _completedQuests
        .where((quest) => quest.expiresAt.isAfter(cutoff))
        .toList();
  }

  /// Load state from storage
  Future<void> loadState(Map<String, dynamic> data) async {
    _activeQuests.clear();
    _completedQuests.clear();

    if (data['activeQuests'] != null) {
      _activeQuests.addAll(
        (data['activeQuests'] as List).map((json) => Quest.fromJson(json)),
      );
    }

    if (data['completedQuests'] != null) {
      _completedQuests.addAll(
        (data['completedQuests'] as List).map((json) => Quest.fromJson(json)),
      );
    }

    if (data['lastQuestRefresh'] != null) {
      _lastQuestRefresh = DateTime.parse(data['lastQuestRefresh']);
    }

    // Initialize quests (will refresh if needed)
    initializeDailyQuests();

    notifyListeners();
  }

  /// Save state to storage
  Map<String, dynamic> saveState() {
    return {
      'activeQuests': _activeQuests.map((q) => q.toJson()).toList(),
      'completedQuests': _completedQuests.map((q) => q.toJson()).toList(),
      'lastQuestRefresh': _lastQuestRefresh?.toIso8601String(),
    };
  }
}
