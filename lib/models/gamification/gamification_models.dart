/// Comprehensive gamification system with achievements, levels, and leaderboards
library;

/// Achievement tier enumeration
enum AchievementTier {
  bronze,
  silver,
  gold,
  platinum,
  diamond,
}

extension AchievementTierExtension on AchievementTier {
  String get displayName {
    switch (this) {
      case AchievementTier.bronze:
        return 'Bronze';
      case AchievementTier.silver:
        return 'Silver';
      case AchievementTier.gold:
        return 'Gold';
      case AchievementTier.platinum:
        return 'Platinum';
      case AchievementTier.diamond:
        return 'Diamond';
    }
  }

  int get xpMultiplier {
    switch (this) {
      case AchievementTier.bronze:
        return 1;
      case AchievementTier.silver:
        return 2;
      case AchievementTier.gold:
        return 3;
      case AchievementTier.platinum:
        return 5;
      case AchievementTier.diamond:
        return 10;
    }
  }
}

/// Achievement category
enum AchievementCategory {
  study,
  social,
  mastery,
  streak,
  creative,
  helper,
  explorer,
  competitive,
}

/// Achievement model
class Achievement {
  final String id;
  final String name;
  final String description;
  final AchievementTier tier;
  final AchievementCategory category;
  final String iconName;
  final int xpReward;
  final bool isSecret; // Hidden until unlocked
  final Map<String, dynamic> unlockCriteria;
  final String? prerequisiteAchievementId;

  Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.tier,
    required this.category,
    required this.iconName,
    required this.xpReward,
    this.isSecret = false,
    this.unlockCriteria = const {},
    this.prerequisiteAchievementId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'tier': tier.toString().split('.').last,
      'category': category.toString().split('.').last,
      'iconName': iconName,
      'xpReward': xpReward,
      'isSecret': isSecret,
      'unlockCriteria': unlockCriteria,
      'prerequisiteAchievementId': prerequisiteAchievementId,
    };
  }

  factory Achievement.fromMap(Map<String, dynamic> map) {
    return Achievement(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      tier: AchievementTier.values.firstWhere(
        (t) => t.toString().split('.').last == map['tier'],
        orElse: () => AchievementTier.bronze,
      ),
      category: AchievementCategory.values.firstWhere(
        (c) => c.toString().split('.').last == map['category'],
        orElse: () => AchievementCategory.study,
      ),
      iconName: map['iconName'] ?? 'emoji_events',
      xpReward: map['xpReward'] ?? 0,
      isSecret: map['isSecret'] ?? false,
      unlockCriteria: Map<String, dynamic>.from(map['unlockCriteria'] ?? {}),
      prerequisiteAchievementId: map['prerequisiteAchievementId'],
    );
  }
}

/// User achievement (unlocked achievement for a user)
class UserAchievement {
  final String userId;
  final String achievementId;
  final DateTime unlockedAt;
  final double progress; // 0.0-1.0 for achievements with progress tracking

  UserAchievement({
    required this.userId,
    required this.achievementId,
    DateTime? unlockedAt,
    this.progress = 1.0,
  }) : unlockedAt = unlockedAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'achievementId': achievementId,
      'unlockedAt': unlockedAt.toIso8601String(),
      'progress': progress,
    };
  }

  factory UserAchievement.fromMap(Map<String, dynamic> map) {
    return UserAchievement(
      userId: map['userId'] ?? '',
      achievementId: map['achievementId'] ?? '',
      unlockedAt: DateTime.parse(map['unlockedAt']),
      progress: (map['progress'] ?? 1.0).toDouble(),
    );
  }
}

/// Level system
class LevelSystem {
  final int currentLevel;
  final int currentXP;
  final int xpForNextLevel;
  final String title;
  final List<String> perks;

  LevelSystem({
    this.currentLevel = 1,
    this.currentXP = 0,
    int? xpForNextLevel,
    String? title,
    this.perks = const [],
  })  : xpForNextLevel = xpForNextLevel ?? getXPForLevel(1),
        title = title ?? getLevelTitle(1);

  int get xpToNextLevel => xpForNextLevel - currentXP;
  double get progressToNextLevel => currentXP / xpForNextLevel;

  /// Calculate XP required for a specific level
  static int getXPForLevel(int level) {
    if (level <= 0) return 0;
    if (level == 1) return 100;
    if (level <= 10) return level * 100;
    if (level <= 25) return 1000 + (level - 10) * 200;
    if (level <= 50) return 4000 + (level - 25) * 500;
    if (level <= 100) return 16500 + (level - 50) * 1000;
    return 66500 + (level - 100) * 2000;
  }

  /// Get level title based on level
  static String getLevelTitle(int level) {
    if (level < 5) return 'Novice';
    if (level < 10) return 'Learner';
    if (level < 20) return 'Student';
    if (level < 30) return 'Scholar';
    if (level < 40) return 'Expert';
    if (level < 50) return 'Master';
    if (level < 75) return 'Grandmaster';
    if (level < 100) return 'Legend';
    return 'Mythic';
  }

  /// Get perks for a specific level
  static List<String> getPerksForLevel(int level) {
    final perks = <String>[];

    if (level >= 5) perks.add('Custom profile themes');
    if (level >= 10) perks.add('Group creation limit +5');
    if (level >= 15) perks.add('Advanced analytics dashboard');
    if (level >= 20) perks.add('AI study assistant');
    if (level >= 25) perks.add('Custom flashcard templates');
    if (level >= 30) perks.add('Priority support');
    if (level >= 40) perks.add('Exclusive community access');
    if (level >= 50) perks.add('Beta features access');
    if (level >= 75) perks.add('Personal study coach');
    if (level >= 100) perks.add('Lifetime premium');

    return perks;
  }

  /// Add XP and calculate new level
  LevelSystem addXP(int xp) {
    int newXP = currentXP + xp;
    int newLevel = currentLevel;

    while (newXP >= getXPForLevel(newLevel)) {
      newXP -= getXPForLevel(newLevel);
      newLevel++;
    }

    return LevelSystem(
      currentLevel: newLevel,
      currentXP: newXP,
      xpForNextLevel: getXPForLevel(newLevel),
      title: getLevelTitle(newLevel),
      perks: getPerksForLevel(newLevel),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'currentLevel': currentLevel,
      'currentXP': currentXP,
      'xpForNextLevel': xpForNextLevel,
      'title': title,
      'perks': perks,
    };
  }

  factory LevelSystem.fromMap(Map<String, dynamic> map) {
    return LevelSystem(
      currentLevel: map['currentLevel'] ?? 1,
      currentXP: map['currentXP'] ?? 0,
      xpForNextLevel: map['xpForNextLevel'],
      title: map['title'],
      perks: List<String>.from(map['perks'] ?? []),
    );
  }
}

/// XP sources and multipliers
enum XPSource {
  flashcardReview,
  quizCompletion,
  studySession,
  helpfulAnswer,
  flashcardCreation,
  groupParticipation,
  streakMaintained,
  achievementUnlocked,
  perfectScore,
  teachingOthers,
}

extension XPSourceExtension on XPSource {
  int get baseXP {
    switch (this) {
      case XPSource.flashcardReview:
        return 5;
      case XPSource.quizCompletion:
        return 20;
      case XPSource.studySession:
        return 10;
      case XPSource.helpfulAnswer:
        return 15;
      case XPSource.flashcardCreation:
        return 8;
      case XPSource.groupParticipation:
        return 3;
      case XPSource.streakMaintained:
        return 25;
      case XPSource.achievementUnlocked:
        return 50;
      case XPSource.perfectScore:
        return 30;
      case XPSource.teachingOthers:
        return 20;
    }
  }
}

/// Leaderboard entry
class LeaderboardEntry {
  final String userId;
  final String username;
  final String? avatarUrl;
  final int rank;
  final int previousRank;
  final int score;
  final int level;
  final Map<String, dynamic> stats;

  LeaderboardEntry({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.rank,
    this.previousRank = 0,
    required this.score,
    required this.level,
    this.stats = const {},
  });

  int get rankChange => previousRank - rank;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'avatarUrl': avatarUrl,
      'rank': rank,
      'previousRank': previousRank,
      'score': score,
      'level': level,
      'stats': stats,
    };
  }

  factory LeaderboardEntry.fromMap(Map<String, dynamic> map) {
    return LeaderboardEntry(
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      avatarUrl: map['avatarUrl'],
      rank: map['rank'] ?? 0,
      previousRank: map['previousRank'] ?? 0,
      score: map['score'] ?? 0,
      level: map['level'] ?? 1,
      stats: Map<String, dynamic>.from(map['stats'] ?? {}),
    );
  }
}

/// Leaderboard type
enum LeaderboardType {
  global,
  friends,
  subject,
  weekly,
  monthly,
  allTime,
}

/// Database of all achievements (100+ achievements)
class AchievementsDatabase {
  static List<Achievement> getAllAchievements() {
    return [
      ...getStudyAchievements(),
      ...getSocialAchievements(),
      ...getMasteryAchievements(),
      ...getStreakAchievements(),
      ...getCreativeAchievements(),
      ...getHelperAchievements(),
      ...getExplorerAchievements(),
      ...getCompetitiveAchievements(),
    ];
  }

  /// Study achievements (20 achievements)
  static List<Achievement> getStudyAchievements() {
    return [
      Achievement(
        id: 'study_first_session',
        name: 'First Steps',
        description: 'Complete your first study session',
        tier: AchievementTier.bronze,
        category: AchievementCategory.study,
        iconName: 'school',
        xpReward: 50,
        unlockCriteria: {'studySessions': 1},
      ),
      Achievement(
        id: 'study_1hr',
        name: 'Hour of Power',
        description: 'Study for 1 hour in a single session',
        tier: AchievementTier.bronze,
        category: AchievementCategory.study,
        iconName: 'schedule',
        xpReward: 100,
        unlockCriteria: {'sessionMinutes': 60},
      ),
      Achievement(
        id: 'study_10hrs',
        name: 'Dedicated Learner',
        description: 'Accumulate 10 hours of study time',
        tier: AchievementTier.silver,
        category: AchievementCategory.study,
        iconName: 'timer',
        xpReward: 200,
        unlockCriteria: {'totalHours': 10},
      ),
      Achievement(
        id: 'study_100hrs',
        name: 'Century Scholar',
        description: 'Reach 100 hours of total study time',
        tier: AchievementTier.gold,
        category: AchievementCategory.study,
        iconName: 'auto_stories',
        xpReward: 500,
        unlockCriteria: {'totalHours': 100},
      ),
      Achievement(
        id: 'study_1000hrs',
        name: 'Master of Time',
        description: 'Achieve 1000 hours of study',
        tier: AchievementTier.platinum,
        category: AchievementCategory.study,
        iconName: 'military_tech',
        xpReward: 2000,
        unlockCriteria: {'totalHours': 1000},
      ),
      Achievement(
        id: 'study_perfect_focus',
        name: 'Laser Focus',
        description: 'Maintain 100% focus score for 30 minutes',
        tier: AchievementTier.silver,
        category: AchievementCategory.study,
        iconName: 'visibility',
        xpReward: 150,
        unlockCriteria: {'focusScore': 1.0, 'duration': 30},
      ),
      Achievement(
        id: 'study_early_bird',
        name: 'Early Bird',
        description: 'Study before 7 AM for 7 days',
        tier: AchievementTier.bronze,
        category: AchievementCategory.study,
        iconName: 'wb_sunny',
        xpReward: 100,
        unlockCriteria: {'earlyStudyDays': 7},
      ),
      Achievement(
        id: 'study_night_owl',
        name: 'Night Owl',
        description: 'Study after 10 PM for 7 days',
        tier: AchievementTier.bronze,
        category: AchievementCategory.study,
        iconName: 'nights_stay',
        xpReward: 100,
        unlockCriteria: {'lateStudyDays': 7},
      ),
      Achievement(
        id: 'study_marathon',
        name: 'Study Marathon',
        description: 'Study for 5 hours in one day',
        tier: AchievementTier.gold,
        category: AchievementCategory.study,
        iconName: 'fitness_center',
        xpReward: 300,
        unlockCriteria: {'dailyHours': 5},
      ),
      Achievement(
        id: 'study_polymath',
        name: 'Polymath',
        description: 'Study 10 different subjects',
        tier: AchievementTier.platinum,
        category: AchievementCategory.study,
        iconName: 'category',
        xpReward: 1000,
        unlockCriteria: {'uniqueSubjects': 10},
      ),
      // Add 10 more study achievements...
    ];
  }

  /// Streak achievements (15 achievements)
  static List<Achievement> getStreakAchievements() {
    return [
      Achievement(
        id: 'streak_3day',
        name: '3-Day Streak',
        description: 'Study for 3 consecutive days',
        tier: AchievementTier.bronze,
        category: AchievementCategory.streak,
        iconName: 'local_fire_department',
        xpReward: 75,
        unlockCriteria: {'streak': 3},
      ),
      Achievement(
        id: 'streak_7day',
        name: 'Week Warrior',
        description: 'Maintain a 7-day study streak',
        tier: AchievementTier.bronze,
        category: AchievementCategory.streak,
        iconName: 'whatshot',
        xpReward: 150,
        unlockCriteria: {'streak': 7},
        prerequisiteAchievementId: 'streak_3day',
      ),
      Achievement(
        id: 'streak_30day',
        name: 'Monthly Mastery',
        description: 'Keep a 30-day streak alive',
        tier: AchievementTier.silver,
        category: AchievementCategory.streak,
        iconName: 'whatshot',
        xpReward: 500,
        unlockCriteria: {'streak': 30},
        prerequisiteAchievementId: 'streak_7day',
      ),
      Achievement(
        id: 'streak_100day',
        name: 'Centurion',
        description: '100 days of consistent learning',
        tier: AchievementTier.gold,
        category: AchievementCategory.streak,
        iconName: 'emoji_events',
        xpReward: 1000,
        unlockCriteria: {'streak': 100},
        prerequisiteAchievementId: 'streak_30day',
      ),
      Achievement(
        id: 'streak_365day',
        name: 'Year of Excellence',
        description: 'A full year of dedication',
        tier: AchievementTier.platinum,
        category: AchievementCategory.streak,
        iconName: 'star',
        xpReward: 5000,
        unlockCriteria: {'streak': 365},
        prerequisiteAchievementId: 'streak_100day',
      ),
      Achievement(
        id: 'streak_1000day',
        name: 'Eternal Scholar',
        description: '1000 days of unbroken learning',
        tier: AchievementTier.diamond,
        category: AchievementCategory.streak,
        iconName: 'diamond',
        xpReward: 10000,
        isSecret: true,
        unlockCriteria: {'streak': 1000},
        prerequisiteAchievementId: 'streak_365day',
      ),
      // Add 9 more streak achievements...
    ];
  }

  /// Mastery achievements (25 achievements)
  static List<Achievement> getMasteryAchievements() {
    return [
      Achievement(
        id: 'mastery_first_card',
        name: 'Card Collector',
        description: 'Review your first flashcard',
        tier: AchievementTier.bronze,
        category: AchievementCategory.mastery,
        iconName: 'style',
        xpReward: 25,
        unlockCriteria: {'cardsReviewed': 1},
      ),
      Achievement(
        id: 'mastery_100_cards',
        name: 'Memory Builder',
        description: 'Review 100 flashcards',
        tier: AchievementTier.bronze,
        category: AchievementCategory.mastery,
        iconName: 'library_books',
        xpReward: 200,
        unlockCriteria: {'cardsReviewed': 100},
      ),
      Achievement(
        id: 'mastery_1000_cards',
        name: 'Knowledge Bank',
        description: 'Review 1000 flashcards',
        tier: AchievementTier.silver,
        category: AchievementCategory.mastery,
        iconName: 'account_balance',
        xpReward: 1000,
        unlockCriteria: {'cardsReviewed': 1000},
      ),
      Achievement(
        id: 'mastery_perfect_deck',
        name: 'Perfect Recall',
        description: 'Get 100% accuracy on a 50-card deck',
        tier: AchievementTier.gold,
        category: AchievementCategory.mastery,
        iconName: 'psychology',
        xpReward: 500,
        unlockCriteria: {'deckAccuracy': 1.0, 'deckSize': 50},
      ),
      Achievement(
        id: 'mastery_subject_100',
        name: 'Subject Expert',
        description: 'Reach 100% mastery in any subject',
        tier: AchievementTier.platinum,
        category: AchievementCategory.mastery,
        iconName: 'workspace_premium',
        xpReward: 1500,
        unlockCriteria: {'subjectMastery': 1.0},
      ),
      // Add 20 more mastery achievements...
    ];
  }

  /// Social achievements (15 achievements)
  static List<Achievement> getSocialAchievements() {
    return [
      Achievement(
        id: 'social_first_message',
        name: 'Breaking the Ice',
        description: 'Send your first message in a study group',
        tier: AchievementTier.bronze,
        category: AchievementCategory.social,
        iconName: 'chat',
        xpReward: 50,
        unlockCriteria: {'messagesSent': 1},
      ),
      Achievement(
        id: 'social_join_group',
        name: 'Team Player',
        description: 'Join your first study group',
        tier: AchievementTier.bronze,
        category: AchievementCategory.social,
        iconName: 'group_add',
        xpReward: 75,
        unlockCriteria: {'groupsJoined': 1},
      ),
      Achievement(
        id: 'social_create_group',
        name: 'Community Builder',
        description: 'Create a study group',
        tier: AchievementTier.silver,
        category: AchievementCategory.social,
        iconName: 'groups',
        xpReward: 200,
        unlockCriteria: {'groupsCreated': 1},
      ),
      Achievement(
        id: 'social_100_messages',
        name: 'Conversationalist',
        description: 'Send 100 messages in study groups',
        tier: AchievementTier.silver,
        category: AchievementCategory.social,
        iconName: 'forum',
        xpReward: 250,
        unlockCriteria: {'messagesSent': 100},
      ),
      Achievement(
        id: 'social_influencer',
        name: 'Study Influencer',
        description: 'Get 100 helpful votes on your answers',
        tier: AchievementTier.gold,
        category: AchievementCategory.social,
        iconName: 'thumb_up',
        xpReward: 750,
        unlockCriteria: {'helpfulVotes': 100},
      ),
      // Add 10 more social achievements...
    ];
  }

  /// Helper achievements (10 achievements)
  static List<Achievement> getHelperAchievements() {
    return [
      Achievement(
        id: 'helper_first_answer',
        name: 'First Helper',
        description: 'Answer your first question',
        tier: AchievementTier.bronze,
        category: AchievementCategory.helper,
        iconName: 'help',
        xpReward: 100,
        unlockCriteria: {'answersProvided': 1},
      ),
      Achievement(
        id: 'helper_10_answers',
        name: 'Helpful Hand',
        description: 'Provide 10 helpful answers',
        tier: AchievementTier.silver,
        category: AchievementCategory.helper,
        iconName: 'support_agent',
        xpReward: 300,
        unlockCriteria: {'answersProvided': 10},
      ),
      Achievement(
        id: 'helper_mentor',
        name: 'Mentor',
        description: 'Help 50 students with their questions',
        tier: AchievementTier.gold,
        category: AchievementCategory.helper,
        iconName: 'school',
        xpReward: 1000,
        unlockCriteria: {'answersProvided': 50},
      ),
      // Add 7 more helper achievements...
    ];
  }

  /// Creative achievements (10 achievements)
  static List<Achievement> getCreativeAchievements() {
    return [
      Achievement(
        id: 'creative_first_card',
        name: 'Card Creator',
        description: 'Create your first flashcard',
        tier: AchievementTier.bronze,
        category: AchievementCategory.creative,
        iconName: 'create',
        xpReward: 50,
        unlockCriteria: {'cardsCreated': 1},
      ),
      Achievement(
        id: 'creative_100_cards',
        name: 'Content Creator',
        description: 'Create 100 flashcards',
        tier: AchievementTier.gold,
        category: AchievementCategory.creative,
        iconName: 'inventory',
        xpReward: 500,
        unlockCriteria: {'cardsCreated': 100},
      ),
      // Add 8 more creative achievements...
    ];
  }

  /// Explorer achievements (5 achievements)
  static List<Achievement> getExplorerAchievements() {
    return [
      Achievement(
        id: 'explorer_first_subject',
        name: 'Curious Mind',
        description: 'Start learning your first subject',
        tier: AchievementTier.bronze,
        category: AchievementCategory.explorer,
        iconName: 'explore',
        xpReward: 50,
        unlockCriteria: {'subjectsStarted': 1},
      ),
      // Add 4 more explorer achievements...
    ];
  }

  /// Competitive achievements (10 achievements)
  static List<Achievement> getCompetitiveAchievements() {
    return [
      Achievement(
        id: 'competitive_top_100',
        name: 'Rising Star',
        description: 'Reach top 100 on global leaderboard',
        tier: AchievementTier.silver,
        category: AchievementCategory.competitive,
        iconName: 'trending_up',
        xpReward: 500,
        unlockCriteria: {'globalRank': 100},
      ),
      Achievement(
        id: 'competitive_top_10',
        name: 'Elite',
        description: 'Break into top 10',
        tier: AchievementTier.gold,
        category: AchievementCategory.competitive,
        iconName: 'emoji_events',
        xpReward: 2000,
        unlockCriteria: {'globalRank': 10},
      ),
      Achievement(
        id: 'competitive_number_1',
        name: 'Champion',
        description: 'Reach #1 on global leaderboard',
        tier: AchievementTier.diamond,
        category: AchievementCategory.competitive,
        iconName: 'emoji_events',
        xpReward: 10000,
        unlockCriteria: {'globalRank': 1},
      ),
      // Add 7 more competitive achievements...
    ];
  }
}
