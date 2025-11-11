import 'package:cloud_firestore/cloud_firestore.dart';

/// Comprehensive battle statistics for a user
class BattleStatistics {
  final int totalBattles;
  final int wins;
  final int losses;
  final int draws;
  final double winRate;
  final double averageScore;
  final double averageAccuracy;
  final double averageResponseTime;
  final String? bestSubject;
  final String? worstSubject;
  final List<SubjectStatistics> subjectStats;
  final int currentStreak;
  final int longestStreak;
  final int totalXPEarned;
  final double averageXPPerBattle;
  final DateTime? lastBattleDate;
  final int perfectGames;
  final int comebackWins;

  BattleStatistics({
    required this.totalBattles,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.winRate,
    required this.averageScore,
    required this.averageAccuracy,
    required this.averageResponseTime,
    this.bestSubject,
    this.worstSubject,
    required this.subjectStats,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalXPEarned,
    required this.averageXPPerBattle,
    this.lastBattleDate,
    required this.perfectGames,
    required this.comebackWins,
  });

  /// Create empty statistics
  factory BattleStatistics.empty() {
    return BattleStatistics(
      totalBattles: 0,
      wins: 0,
      losses: 0,
      draws: 0,
      winRate: 0.0,
      averageScore: 0.0,
      averageAccuracy: 0.0,
      averageResponseTime: 0.0,
      subjectStats: [],
      currentStreak: 0,
      longestStreak: 0,
      totalXPEarned: 0,
      averageXPPerBattle: 0.0,
      perfectGames: 0,
      comebackWins: 0,
    );
  }

  /// Get performance rating (0-100)
  double get performanceRating {
    if (totalBattles == 0) return 0.0;

    // Win rate component (40%)
    final winComponent = winRate * 40;

    // Accuracy component (30%)
    final accuracyComponent = (averageAccuracy / 100) * 30;

    // Streak component (20%)
    final streakComponent = (currentStreak / 10).clamp(0, 1) * 20;

    // Perfect games component (10%)
    final perfectComponent = (perfectGames / totalBattles) * 10;

    return (winComponent +
            accuracyComponent +
            streakComponent +
            perfectComponent)
        .clamp(0, 100);
  }

  /// Get performance tier
  String get performanceTier {
    if (totalBattles == 0) return 'Unranked';

    final rating = performanceRating;
    if (rating >= 90) return 'Legendary';
    if (rating >= 80) return 'Master';
    if (rating >= 70) return 'Expert';
    if (rating >= 60) return 'Advanced';
    if (rating >= 50) return 'Intermediate';
    if (rating >= 40) return 'Novice';
    return 'Beginner';
  }

  /// Check if statistics show improvement
  bool get isImproving {
    return currentStreak >= 3 && winRate >= 0.5;
  }

  Map<String, dynamic> toMap() {
    return {
      'totalBattles': totalBattles,
      'wins': wins,
      'losses': losses,
      'draws': draws,
      'winRate': winRate,
      'averageScore': averageScore,
      'averageAccuracy': averageAccuracy,
      'averageResponseTime': averageResponseTime,
      'bestSubject': bestSubject,
      'worstSubject': worstSubject,
      'subjectStats': subjectStats.map((s) => s.toMap()).toList(),
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalXPEarned': totalXPEarned,
      'averageXPPerBattle': averageXPPerBattle,
      'lastBattleDate': lastBattleDate?.toIso8601String(),
      'perfectGames': perfectGames,
      'comebackWins': comebackWins,
    };
  }

  factory BattleStatistics.fromMap(Map<String, dynamic> map) {
    return BattleStatistics(
      totalBattles: map['totalBattles'] as int? ?? 0,
      wins: map['wins'] as int? ?? 0,
      losses: map['losses'] as int? ?? 0,
      draws: map['draws'] as int? ?? 0,
      winRate: (map['winRate'] as num?)?.toDouble() ?? 0.0,
      averageScore: (map['averageScore'] as num?)?.toDouble() ?? 0.0,
      averageAccuracy: (map['averageAccuracy'] as num?)?.toDouble() ?? 0.0,
      averageResponseTime:
          (map['averageResponseTime'] as num?)?.toDouble() ?? 0.0,
      bestSubject: map['bestSubject'] as String?,
      worstSubject: map['worstSubject'] as String?,
      subjectStats: (map['subjectStats'] as List<dynamic>?)
              ?.map((s) => SubjectStatistics.fromMap(s as Map<String, dynamic>))
              .toList() ??
          [],
      currentStreak: map['currentStreak'] as int? ?? 0,
      longestStreak: map['longestStreak'] as int? ?? 0,
      totalXPEarned: map['totalXPEarned'] as int? ?? 0,
      averageXPPerBattle:
          (map['averageXPPerBattle'] as num?)?.toDouble() ?? 0.0,
      lastBattleDate: map['lastBattleDate'] != null
          ? DateTime.parse(map['lastBattleDate'] as String)
          : null,
      perfectGames: map['perfectGames'] as int? ?? 0,
      comebackWins: map['comebackWins'] as int? ?? 0,
    );
  }
}

/// Statistics for a specific subject
class SubjectStatistics {
  final String subject;
  final int totalBattles;
  final int wins;
  final int losses;
  final int draws;
  final double winRate;
  final double averageScore;
  final double averageAccuracy;
  final int bestScore;
  final int worstScore;
  final DateTime? lastPlayedDate;

  SubjectStatistics({
    required this.subject,
    required this.totalBattles,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.winRate,
    required this.averageScore,
    required this.averageAccuracy,
    required this.bestScore,
    required this.worstScore,
    this.lastPlayedDate,
  });

  /// Get subject emoji icon
  String get subjectIcon {
    switch (subject.toLowerCase()) {
      case 'math':
      case 'mathematics':
        return '🔢';
      case 'science':
        return '🔬';
      case 'history':
        return '📚';
      case 'geography':
        return '🌍';
      case 'english':
      case 'language':
        return '📖';
      case 'art':
        return '🎨';
      case 'music':
        return '🎵';
      default:
        return '📝';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'subject': subject,
      'totalBattles': totalBattles,
      'wins': wins,
      'losses': losses,
      'draws': draws,
      'winRate': winRate,
      'averageScore': averageScore,
      'averageAccuracy': averageAccuracy,
      'bestScore': bestScore,
      'worstScore': worstScore,
      'lastPlayedDate': lastPlayedDate?.toIso8601String(),
    };
  }

  factory SubjectStatistics.fromMap(Map<String, dynamic> map) {
    return SubjectStatistics(
      subject: map['subject'] as String,
      totalBattles: map['totalBattles'] as int? ?? 0,
      wins: map['wins'] as int? ?? 0,
      losses: map['losses'] as int? ?? 0,
      draws: map['draws'] as int? ?? 0,
      winRate: (map['winRate'] as num?)?.toDouble() ?? 0.0,
      averageScore: (map['averageScore'] as num?)?.toDouble() ?? 0.0,
      averageAccuracy: (map['averageAccuracy'] as num?)?.toDouble() ?? 0.0,
      bestScore: map['bestScore'] as int? ?? 0,
      worstScore: map['worstScore'] as int? ?? 0,
      lastPlayedDate: map['lastPlayedDate'] != null
          ? DateTime.parse(map['lastPlayedDate'] as String)
          : null,
    );
  }
}

/// Individual battle history item
class BattleHistoryItem {
  final String battleId;
  final String opponentId;
  final String opponentName;
  final String? opponentPhotoURL;
  final BattleResult result;
  final int myScore;
  final int opponentScore;
  final String subject;
  final String difficulty;
  final DateTime completedAt;
  final int xpEarned;
  final double accuracy;
  final int questionsCorrect;
  final int totalQuestions;
  final double averageResponseTime;
  final bool wasPerfectGame;

  BattleHistoryItem({
    required this.battleId,
    required this.opponentId,
    required this.opponentName,
    this.opponentPhotoURL,
    required this.result,
    required this.myScore,
    required this.opponentScore,
    required this.subject,
    required this.difficulty,
    required this.completedAt,
    required this.xpEarned,
    required this.accuracy,
    required this.questionsCorrect,
    required this.totalQuestions,
    required this.averageResponseTime,
    required this.wasPerfectGame,
  });

  /// Get result icon
  String get resultIcon {
    switch (result) {
      case BattleResult.win:
        return '🏆';
      case BattleResult.loss:
        return '😢';
      case BattleResult.draw:
        return '🤝';
    }
  }

  /// Get result text
  String get resultText {
    switch (result) {
      case BattleResult.win:
        return 'Victory';
      case BattleResult.loss:
        return 'Defeat';
      case BattleResult.draw:
        return 'Draw';
    }
  }

  /// Get score difference
  int get scoreDifference => (myScore - opponentScore).abs();

  /// Get relative time string
  String get relativeTime {
    final now = DateTime.now();
    final difference = now.difference(completedAt);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    if (difference.inDays < 30) {
      return '${(difference.inDays / 7).floor()}w ago';
    }
    return '${(difference.inDays / 30).floor()}mo ago';
  }

  Map<String, dynamic> toMap() {
    return {
      'battleId': battleId,
      'opponentId': opponentId,
      'opponentName': opponentName,
      'opponentPhotoURL': opponentPhotoURL,
      'result': result.name,
      'myScore': myScore,
      'opponentScore': opponentScore,
      'subject': subject,
      'difficulty': difficulty,
      'completedAt': Timestamp.fromDate(completedAt),
      'xpEarned': xpEarned,
      'accuracy': accuracy,
      'questionsCorrect': questionsCorrect,
      'totalQuestions': totalQuestions,
      'averageResponseTime': averageResponseTime,
      'wasPerfectGame': wasPerfectGame,
    };
  }

  factory BattleHistoryItem.fromMap(Map<String, dynamic> map) {
    return BattleHistoryItem(
      battleId: map['battleId'] as String,
      opponentId: map['opponentId'] as String,
      opponentName: map['opponentName'] as String,
      opponentPhotoURL: map['opponentPhotoURL'] as String?,
      result: BattleResult.values.firstWhere(
        (e) => e.name == map['result'],
        orElse: () => BattleResult.loss,
      ),
      myScore: map['myScore'] as int,
      opponentScore: map['opponentScore'] as int,
      subject: map['subject'] as String,
      difficulty: map['difficulty'] as String,
      completedAt: (map['completedAt'] as Timestamp).toDate(),
      xpEarned: map['xpEarned'] as int? ?? 0,
      accuracy: (map['accuracy'] as num?)?.toDouble() ?? 0.0,
      questionsCorrect: map['questionsCorrect'] as int? ?? 0,
      totalQuestions: map['totalQuestions'] as int? ?? 0,
      averageResponseTime:
          (map['averageResponseTime'] as num?)?.toDouble() ?? 0.0,
      wasPerfectGame: map['wasPerfectGame'] as bool? ?? false,
    );
  }
}

/// Battle result enum
enum BattleResult {
  win,
  loss,
  draw,
}

/// Performance trend data point
class PerformanceTrend {
  final DateTime date;
  final double winRate;
  final double accuracy;
  final double averageScore;
  final int battlesPlayed;

  PerformanceTrend({
    required this.date,
    required this.winRate,
    required this.accuracy,
    required this.averageScore,
    required this.battlesPlayed,
  });

  /// Get date label for charts
  String get dateLabel {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) return 'Today';
    if (difference.inDays == 1) return 'Yesterday';
    if (difference.inDays < 7) return '${difference.inDays}d ago';

    return '${date.month}/${date.day}';
  }

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'winRate': winRate,
      'accuracy': accuracy,
      'averageScore': averageScore,
      'battlesPlayed': battlesPlayed,
    };
  }

  factory PerformanceTrend.fromMap(Map<String, dynamic> map) {
    return PerformanceTrend(
      date: (map['date'] as Timestamp).toDate(),
      winRate: (map['winRate'] as num?)?.toDouble() ?? 0.0,
      accuracy: (map['accuracy'] as num?)?.toDouble() ?? 0.0,
      averageScore: (map['averageScore'] as num?)?.toDouble() ?? 0.0,
      battlesPlayed: map['battlesPlayed'] as int? ?? 0,
    );
  }
}

/// Battle achievement
class BattleAchievement {
  final String id;
  final String name;
  final String description;
  final String icon;
  final AchievementRarity rarity;
  final bool isUnlocked;
  final int progress;
  final int target;
  final DateTime? unlockedAt;

  BattleAchievement({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.rarity,
    required this.isUnlocked,
    required this.progress,
    required this.target,
    this.unlockedAt,
  });

  /// Get progress percentage
  double get progressPercentage {
    if (target == 0) return 0.0;
    return (progress / target * 100).clamp(0, 100);
  }

  /// Get rarity color
  String get rarityColor {
    switch (rarity) {
      case AchievementRarity.common:
        return '#9E9E9E';
      case AchievementRarity.uncommon:
        return '#4CAF50';
      case AchievementRarity.rare:
        return '#2196F3';
      case AchievementRarity.epic:
        return '#9C27B0';
      case AchievementRarity.legendary:
        return '#FF9800';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'rarity': rarity.name,
      'isUnlocked': isUnlocked,
      'progress': progress,
      'target': target,
      'unlockedAt': unlockedAt != null ? Timestamp.fromDate(unlockedAt!) : null,
    };
  }

  factory BattleAchievement.fromMap(Map<String, dynamic> map) {
    return BattleAchievement(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      icon: map['icon'] as String,
      rarity: AchievementRarity.values.firstWhere(
        (e) => e.name == map['rarity'],
        orElse: () => AchievementRarity.common,
      ),
      isUnlocked: map['isUnlocked'] as bool? ?? false,
      progress: map['progress'] as int? ?? 0,
      target: map['target'] as int? ?? 0,
      unlockedAt: map['unlockedAt'] != null
          ? (map['unlockedAt'] as Timestamp).toDate()
          : null,
    );
  }
}

/// Achievement rarity levels
enum AchievementRarity {
  common,
  uncommon,
  rare,
  epic,
  legendary,
}
