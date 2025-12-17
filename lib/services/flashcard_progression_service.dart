import 'dart:async';
import 'dart:math' show sqrt;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_progression.dart';
import '../utils/logger.dart';

/// **GAMIFIED PROGRESSION SERVICE**
///
/// Manages the unlock/lock progression system with gamification elements:
/// - Streak tracking (daily, weekly, monthly)
/// - Daily goals with progress tracking
/// - Achievement unlocking
/// - Level progression based on XP
/// - Unlock next flashcard on correct answer
/// - Bonus rewards for consecutive correct answers
///
/// This service is the core of the gamification layer.
class FlashcardProgressionService {
  final FirebaseFirestore _firestore;

  FlashcardProgressionService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // ============================================================================
  // MODELS
  // ============================================================================

  /// User's progression statistics
  static const String collectionUserProgression = 'user_progression';

  /// Daily goal tracking
  static const String collectionDailyGoals = 'daily_goals';

  /// Achievement tracking
  static const String collectionAchievements = 'achievements';

  /// Streak tracking
  static const String collectionStreaks = 'streaks';

  // ============================================================================
  // PROGRESSION TRACKING
  // ============================================================================

  /// Get user's overall progression stats
  Future<UserProgressionStats> getUserProgressionStats(String userId) async {
    try {
      final doc = await _firestore
          .collection(collectionUserProgression)
          .doc(userId)
          .get();

      if (!doc.exists) {
        // Initialize new user progression
        return await _initializeUserProgression(userId);
      }

      return UserProgressionStats.fromFirestore(doc);
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to get user progression stats',
        'userId: $userId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Initialize progression for new user
  Future<UserProgressionStats> _initializeUserProgression(String userId) async {
    final stats = UserProgressionStats(
      userId: userId,
      level: 1,
      xp: 0,
      xpToNextLevel: 100,
      totalFlashcardsCompleted: 0,
      totalCorrectAnswers: 0,
      totalIncorrectAnswers: 0,
      currentDailyStreak: 0,
      longestDailyStreak: 0,
      currentWeeklyStreak: 0,
      longestWeeklyStreak: 0,
      achievementsUnlocked: [],
      lastActivityDate: DateTime.now(),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await _firestore
        .collection(collectionUserProgression)
        .doc(userId)
        .set(stats.toFirestore());

    Logger.info('✅ Initialized user progression for: $userId');

    return stats;
  }

  /// Update progression after flashcard answer
  Future<ProgressionUpdate> updateProgressionAfterAnswer({
    required String userId,
    required String flashcardId,
    required bool isCorrect,
    required int consecutiveCorrect,
  }) async {
    try {
      Logger.info(
        '📊 Updating progression: userId=$userId, correct=$isCorrect, streak=$consecutiveCorrect',
      );

      // Get current stats
      final stats = await getUserProgressionStats(userId);

      // Calculate XP earned
      final xpEarned = _calculateXPEarned(
        isCorrect: isCorrect,
        consecutiveCorrect: consecutiveCorrect,
      );

      // Calculate bonus multiplier
      final bonusMultiplier = _calculateBonusMultiplier(consecutiveCorrect);

      // Update stats
      final newXP = stats.xp + xpEarned;
      final newLevel = _calculateLevel(newXP);
      final leveledUp = newLevel > stats.level;

      final updatedStats = stats.copyWith(
        xp: newXP,
        level: newLevel,
        xpToNextLevel: _calculateXPToNextLevel(newLevel),
        totalFlashcardsCompleted: stats.totalFlashcardsCompleted + 1,
        totalCorrectAnswers: stats.totalCorrectAnswers + (isCorrect ? 1 : 0),
        totalIncorrectAnswers:
            stats.totalIncorrectAnswers + (isCorrect ? 0 : 1),
        lastActivityDate: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Save updated stats
      await _firestore
          .collection(collectionUserProgression)
          .doc(userId)
          .update(updatedStats.toFirestore());

      // Check for achievement unlocks
      final newAchievements = await _checkAchievementUnlocks(
        userId,
        updatedStats,
      );

      // Update daily goal progress
      await _updateDailyGoalProgress(userId);

      Logger.info(
          '✅ Progression updated: +$xpEarned XP (${bonusMultiplier}x bonus)');

      return ProgressionUpdate(
        xpEarned: xpEarned,
        bonusMultiplier: bonusMultiplier,
        newLevel: newLevel,
        leveledUp: leveledUp,
        newAchievements: newAchievements,
        updatedStats: updatedStats,
      );
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to update progression',
        'userId: $userId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Calculate XP earned from flashcard answer
  int _calculateXPEarned({
    required bool isCorrect,
    required int consecutiveCorrect,
  }) {
    if (!isCorrect) return 0;

    // Base XP for correct answer
    int baseXP = 10;

    // Bonus XP for consecutive correct answers
    if (consecutiveCorrect >= 10) {
      baseXP += 50; // 10+ streak: +50 XP
    } else if (consecutiveCorrect >= 5) {
      baseXP += 25; // 5-9 streak: +25 XP
    } else if (consecutiveCorrect >= 3) {
      baseXP += 10; // 3-4 streak: +10 XP
    }

    return baseXP;
  }

  /// Calculate bonus multiplier based on streak
  double _calculateBonusMultiplier(int consecutiveCorrect) {
    if (consecutiveCorrect >= 10) return 3.0;
    if (consecutiveCorrect >= 5) return 2.0;
    if (consecutiveCorrect >= 3) return 1.5;
    return 1.0;
  }

  /// Calculate level from total XP
  int _calculateLevel(int totalXP) {
    // Level formula: sqrt(XP / 100)
    // Level 1: 0-99 XP
    // Level 2: 100-399 XP
    // Level 3: 400-899 XP
    // Level 4: 900-1599 XP
    // etc.
    return sqrt(totalXP / 100).floor() + 1;
  }

  /// Calculate XP needed for next level
  int _calculateXPToNextLevel(int currentLevel) {
    // XP needed for level N: (N^2) * 100
    final nextLevel = currentLevel + 1;
    final xpForNextLevel = (nextLevel * nextLevel) * 100;
    return xpForNextLevel;
  }

  // ============================================================================
  // STREAK TRACKING
  // ============================================================================

  /// Update daily streak
  Future<StreakUpdate> updateDailyStreak(String userId) async {
    try {
      final doc =
          await _firestore.collection(collectionStreaks).doc(userId).get();

      StreakData streakData;
      if (!doc.exists) {
        streakData = StreakData(
          userId: userId,
          lastActivityDate: DateTime.now(),
          currentDailyStreak: 1,
          longestDailyStreak: 1,
          currentWeeklyStreak: 1,
          longestWeeklyStreak: 1,
          totalActiveDays: 1,
          updatedAt: DateTime.now(),
        );
      } else {
        streakData = StreakData.fromFirestore(doc);
        final now = DateTime.now();
        final lastActivity = streakData.lastActivityDate;

        // Check if this is a new day
        final isNewDay = now.day != lastActivity.day ||
            now.month != lastActivity.month ||
            now.year != lastActivity.year;

        if (isNewDay) {
          // Check if streak continues (yesterday) or breaks
          final yesterday = now.subtract(const Duration(days: 1));
          final isConsecutive = yesterday.day == lastActivity.day &&
              yesterday.month == lastActivity.month &&
              yesterday.year == lastActivity.year;

          if (isConsecutive) {
            // Continue streak
            streakData = streakData.copyWith(
              currentDailyStreak: streakData.currentDailyStreak + 1,
              longestDailyStreak: streakData.currentDailyStreak + 1 >
                      streakData.longestDailyStreak
                  ? streakData.currentDailyStreak + 1
                  : streakData.longestDailyStreak,
              totalActiveDays: streakData.totalActiveDays + 1,
              lastActivityDate: now,
              updatedAt: now,
            );
          } else {
            // Streak broken
            streakData = streakData.copyWith(
              currentDailyStreak: 1,
              totalActiveDays: streakData.totalActiveDays + 1,
              lastActivityDate: now,
              updatedAt: now,
            );
          }
        }
        // Same day - no update needed
      }

      // Save updated streak
      await _firestore
          .collection(collectionStreaks)
          .doc(userId)
          .set(streakData.toFirestore());

      Logger.info(
        '✅ Streak updated: ${streakData.currentDailyStreak} days (longest: ${streakData.longestDailyStreak})',
      );

      return StreakUpdate(
        currentStreak: streakData.currentDailyStreak,
        longestStreak: streakData.longestDailyStreak,
        streakExtended: streakData.currentDailyStreak > 1,
      );
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to update daily streak',
        'userId: $userId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Get current streak data
  Future<StreakData?> getStreakData(String userId) async {
    try {
      final doc =
          await _firestore.collection(collectionStreaks).doc(userId).get();

      if (!doc.exists) return null;

      return StreakData.fromFirestore(doc);
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to get streak data',
        'userId: $userId',
        e,
        stackTrace,
      );
      return null;
    }
  }

  // ============================================================================
  // DAILY GOALS
  // ============================================================================

  /// Get today's goal
  Future<DailyGoal> getTodaysGoal(String userId) async {
    try {
      final today = DateTime.now();
      final todayStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final doc = await _firestore
          .collection(collectionDailyGoals)
          .doc('${userId}_$todayStr')
          .get();

      if (!doc.exists) {
        // Create new daily goal
        return await _createDailyGoal(userId, today);
      }

      return DailyGoal.fromFirestore(doc);
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to get today\'s goal',
        'userId: $userId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Create new daily goal
  Future<DailyGoal> _createDailyGoal(String userId, DateTime date) async {
    final todayStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

    final goal = DailyGoal(
      id: '${userId}_$todayStr',
      userId: userId,
      date: date,
      targetFlashcards: 20, // Default goal: 20 flashcards/day
      completedFlashcards: 0,
      targetXP: 200, // Default XP goal
      earnedXP: 0,
      isCompleted: false,
      completedAt: null,
      createdAt: date,
      updatedAt: date,
    );

    await _firestore
        .collection(collectionDailyGoals)
        .doc(goal.id)
        .set(goal.toFirestore());

    return goal;
  }

  /// Update daily goal progress
  Future<void> _updateDailyGoalProgress(String userId) async {
    try {
      final goal = await getTodaysGoal(userId);
      final stats = await getUserProgressionStats(userId);

      // Count flashcards completed today
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);

      final completedToday = await _firestore
          .collection('daily_flashcard_queue')
          .where('userId', isEqualTo: userId)
          .where('answeredAt', isGreaterThanOrEqualTo: startOfDay)
          .get();

      final updatedGoal = goal.copyWith(
        completedFlashcards: completedToday.docs.length,
        earnedXP: stats.xp,
        isCompleted: completedToday.docs.length >= goal.targetFlashcards,
        completedAt: completedToday.docs.length >= goal.targetFlashcards &&
                goal.completedAt == null
            ? DateTime.now()
            : goal.completedAt,
        updatedAt: DateTime.now(),
      );

      await _firestore
          .collection(collectionDailyGoals)
          .doc(goal.id)
          .update(updatedGoal.toFirestore());

      if (updatedGoal.isCompleted && goal.completedAt == null) {
        Logger.info('🎉 Daily goal completed!');
      }
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to update daily goal',
        'userId: $userId',
        e,
        stackTrace,
      );
    }
  }

  /// Set custom daily goal
  Future<void> setDailyGoal(
    String userId, {
    required int targetFlashcards,
    required int targetXP,
  }) async {
    try {
      final goal = await getTodaysGoal(userId);

      await _firestore.collection(collectionDailyGoals).doc(goal.id).update({
        'targetFlashcards': targetFlashcards,
        'targetXP': targetXP,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info(
          '✅ Daily goal updated: $targetFlashcards flashcards, $targetXP XP');
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to set daily goal',
        'userId: $userId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  // ============================================================================
  // ACHIEVEMENTS
  // ============================================================================

  /// Check for newly unlocked achievements
  Future<List<Achievement>> _checkAchievementUnlocks(
    String userId,
    UserProgressionStats stats,
  ) async {
    try {
      // Define all achievements
      final allAchievements = _getAllAchievements();

      // Get already unlocked achievements
      final unlockedIds = stats.achievementsUnlocked;

      // Find newly unlocked achievements
      final newAchievements = <Achievement>[];

      for (final achievement in allAchievements) {
        if (unlockedIds.contains(achievement.id)) continue;

        // Check if achievement is unlocked
        if (_isAchievementUnlocked(achievement, stats)) {
          newAchievements.add(achievement);

          // Save achievement unlock
          await _unlockAchievement(userId, achievement);
        }
      }

      if (newAchievements.isNotEmpty) {
        Logger.info('🏆 Unlocked ${newAchievements.length} new achievements!');
      }

      return newAchievements;
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to check achievement unlocks',
        'userId: $userId',
        e,
        stackTrace,
      );
      return [];
    }
  }

  /// Get all available achievements
  List<Achievement> _getAllAchievements() {
    return [
      // Flashcard completion achievements
      Achievement(
        id: 'first_flashcard',
        title: 'First Step',
        description: 'Complete your first flashcard',
        iconName: 'star',
        xpReward: 10,
        condition: {'totalFlashcardsCompleted': 1},
      ),
      Achievement(
        id: 'flashcard_10',
        title: 'Getting Started',
        description: 'Complete 10 flashcards',
        iconName: 'trending_up',
        xpReward: 50,
        condition: {'totalFlashcardsCompleted': 10},
      ),
      Achievement(
        id: 'flashcard_50',
        title: 'Dedicated Learner',
        description: 'Complete 50 flashcards',
        iconName: 'school',
        xpReward: 100,
        condition: {'totalFlashcardsCompleted': 50},
      ),
      Achievement(
        id: 'flashcard_100',
        title: 'Century Club',
        description: 'Complete 100 flashcards',
        iconName: 'emoji_events',
        xpReward: 200,
        condition: {'totalFlashcardsCompleted': 100},
      ),
      Achievement(
        id: 'flashcard_500',
        title: 'Knowledge Master',
        description: 'Complete 500 flashcards',
        iconName: 'workspace_premium',
        xpReward: 500,
        condition: {'totalFlashcardsCompleted': 500},
      ),

      // Streak achievements
      Achievement(
        id: 'streak_3',
        title: 'Three\'s Company',
        description: 'Maintain a 3-day streak',
        iconName: 'local_fire_department',
        xpReward: 30,
        condition: {'currentDailyStreak': 3},
      ),
      Achievement(
        id: 'streak_7',
        title: 'Week Warrior',
        description: 'Maintain a 7-day streak',
        iconName: 'whatshot',
        xpReward: 100,
        condition: {'currentDailyStreak': 7},
      ),
      Achievement(
        id: 'streak_30',
        title: 'Monthly Master',
        description: 'Maintain a 30-day streak',
        iconName: 'military_tech',
        xpReward: 500,
        condition: {'currentDailyStreak': 30},
      ),

      // Level achievements
      Achievement(
        id: 'level_5',
        title: 'Rising Star',
        description: 'Reach level 5',
        iconName: 'star_rate',
        xpReward: 50,
        condition: {'level': 5},
      ),
      Achievement(
        id: 'level_10',
        title: 'Expert',
        description: 'Reach level 10',
        iconName: 'stars',
        xpReward: 150,
        condition: {'level': 10},
      ),
      Achievement(
        id: 'level_20',
        title: 'Master',
        description: 'Reach level 20',
        iconName: 'auto_awesome',
        xpReward: 300,
        condition: {'level': 20},
      ),

      // Accuracy achievements
      Achievement(
        id: 'accuracy_90',
        title: 'Sharp Mind',
        description: 'Achieve 90% accuracy (min 50 flashcards)',
        iconName: 'psychology',
        xpReward: 200,
        condition: {'minAccuracy': 0.9, 'minFlashcards': 50},
      ),
      Achievement(
        id: 'accuracy_95',
        title: 'Perfect Precision',
        description: 'Achieve 95% accuracy (min 100 flashcards)',
        iconName: 'diamond',
        xpReward: 400,
        condition: {'minAccuracy': 0.95, 'minFlashcards': 100},
      ),
    ];
  }

  /// Check if achievement is unlocked
  bool _isAchievementUnlocked(
    Achievement achievement,
    UserProgressionStats stats,
  ) {
    final condition = achievement.condition;

    // Check total flashcards
    if (condition.containsKey('totalFlashcardsCompleted')) {
      final required = condition['totalFlashcardsCompleted'] as int;
      if (stats.totalFlashcardsCompleted < required) return false;
    }

    // Check streak
    if (condition.containsKey('currentDailyStreak')) {
      final required = condition['currentDailyStreak'] as int;
      if (stats.currentDailyStreak < required) return false;
    }

    // Check level
    if (condition.containsKey('level')) {
      final required = condition['level'] as int;
      if (stats.level < required) return false;
    }

    // Check accuracy
    if (condition.containsKey('minAccuracy')) {
      final required = condition['minAccuracy'] as double;
      final minFlashcards = condition['minFlashcards'] as int? ?? 0;

      if (stats.totalFlashcardsCompleted < minFlashcards) return false;

      final accuracy = stats.totalCorrectAnswers /
          (stats.totalCorrectAnswers + stats.totalIncorrectAnswers);
      if (accuracy < required) return false;
    }

    return true;
  }

  /// Unlock achievement
  Future<void> _unlockAchievement(
    String userId,
    Achievement achievement,
  ) async {
    try {
      // Save achievement unlock
      await _firestore
          .collection(collectionAchievements)
          .doc('${userId}_${achievement.id}')
          .set({
        'userId': userId,
        'achievementId': achievement.id,
        'title': achievement.title,
        'description': achievement.description,
        'iconName': achievement.iconName,
        'xpReward': achievement.xpReward,
        'unlockedAt': FieldValue.serverTimestamp(),
      });

      // Add achievement ID to user progression
      await _firestore
          .collection(collectionUserProgression)
          .doc(userId)
          .update({
        'achievementsUnlocked': FieldValue.arrayUnion([achievement.id]),
      });

      Logger.info('🏆 Achievement unlocked: ${achievement.title}');
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to unlock achievement',
        'achievementId: ${achievement.id}',
        e,
        stackTrace,
      );
    }
  }

  /// Get user's achievements
  Future<List<Achievement>> getUserAchievements(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection(collectionAchievements)
          .where('userId', isEqualTo: userId)
          .get();

      final achievements = querySnapshot.docs
          .map((doc) => Achievement.fromFirestore(doc))
          .toList();

      return achievements;
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to get user achievements',
        'userId: $userId',
        e,
        stackTrace,
      );
      return [];
    }
  }

  // ============================================================================
  // PUBLIC API FOR UI WIDGETS
  // ============================================================================

  /// **NEW**: Get user progression (wrapper for getUserProgressionStats)
  /// Returns UserProgression model compatible with UI widgets
  Future<UserProgression> getUserProgression(String userId) async {
    final stats = await getUserProgressionStats(userId);
    // Convert UserProgressionStats to UserProgression model
    return UserProgression(
      userId: userId,
      currentLevel: stats.level,
      totalXp: stats.xp,
      totalFlashcardsCompleted: stats.totalFlashcardsCompleted,
      totalCorrectAnswers: stats.totalCorrectAnswers,
      totalIncorrectAnswers: stats.totalIncorrectAnswers,
      currentDailyStreak: stats.currentDailyStreak,
      longestDailyStreak: stats.longestDailyStreak,
      currentWeeklyStreak: stats.currentWeeklyStreak,
      longestWeeklyStreak: stats.longestWeeklyStreak,
      achievementsUnlocked: stats.achievementsUnlocked,
      lastActivityDate: stats.lastActivityDate,
      createdAt: stats.createdAt,
      updatedAt: stats.updatedAt,
    );
  }

  /// **NEW**: Get daily goal for user
  Future<Map<String, dynamic>> getDailyGoal(String userId) async {
    try {
      final today = DateTime.now();
      final todayStr =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

      final doc = await _firestore
          .collection(collectionDailyGoals)
          .doc('${userId}_$todayStr')
          .get();

      if (!doc.exists) {
        // Return default goal
        return {
          'targetCards': 20,
          'completedCards': 0,
          'date': today,
        };
      }

      final data = doc.data()!;
      return {
        'targetCards': data['targetCards'] ?? 20,
        'completedCards': data['completedCards'] ?? 0,
        'targetXP': data['targetXP'] ?? 100,
        'earnedXP': data['earnedXP'] ?? 0,
        'date':
            data['date'] != null ? (data['date'] as Timestamp).toDate() : today,
        'isCompleted': data['isCompleted'] ?? false,
      };
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to get daily goal',
        'userId: $userId',
        e,
        stackTrace,
      );
      return {
        'targetCards': 20,
        'completedCards': 0,
        'date': DateTime.now(),
      };
    }
  }

  /// **NEW**: Get current streak for user
  Future<Map<String, dynamic>> getCurrentStreak(String userId) async {
    try {
      final doc =
          await _firestore.collection(collectionStreaks).doc(userId).get();

      if (!doc.exists) {
        return {
          'currentStreak': 0,
          'longestStreak': 0,
          'lastActivityDate': null,
        };
      }

      final data = doc.data()!;
      return {
        'currentStreak': data['currentDailyStreak'] ?? 0,
        'longestStreak': data['longestDailyStreak'] ?? 0,
        'currentWeeklyStreak': data['currentWeeklyStreak'] ?? 0,
        'longestWeeklyStreak': data['longestWeeklyStreak'] ?? 0,
        'lastActivityDate': data['lastActivityDate'] != null
            ? (data['lastActivityDate'] as Timestamp).toDate()
            : null,
      };
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to get current streak',
        'userId: $userId',
        e,
        stackTrace,
      );
      return {
        'currentStreak': 0,
        'longestStreak': 0,
      };
    }
  }

  /// **NEW**: Calculate XP required for a given level
  /// Uses square root formula: XP = 100 * level^2
  int getXpForLevel(int level) {
    if (level <= 1) return 0;
    return (100 * level * level).toInt();
  }

  /// **NEW**: Get recent achievements (for gamification dashboard)
  Future<List<Map<String, dynamic>>> getRecentAchievements(
    String userId, {
    int limit = 3,
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection(collectionAchievements)
          .where('userId', isEqualTo: userId)
          .orderBy('unlockedAt', descending: true)
          .limit(limit)
          .get();

      final achievements = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'achievementId': data['achievementId'] ?? '',
          'name': data['title'] ?? 'Achievement',
          'description': data['description'] ?? '',
          'xpReward': data['xpReward'] ?? 0,
          'iconName': data['iconName'] ?? 'emoji_events',
          'unlockedAt': data['unlockedAt'] != null
              ? (data['unlockedAt'] as Timestamp).toDate()
              : null,
        };
      }).toList();

      return achievements;
    } catch (e, stackTrace) {
      Logger.error(
        '❌ Failed to get recent achievements',
        'userId: $userId',
        e,
        stackTrace,
      );
      return [];
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// User progression statistics
class UserProgressionStats {
  final String userId;
  final int level;
  final int xp;
  final int xpToNextLevel;
  final int totalFlashcardsCompleted;
  final int totalCorrectAnswers;
  final int totalIncorrectAnswers;
  final int currentDailyStreak;
  final int longestDailyStreak;
  final int currentWeeklyStreak;
  final int longestWeeklyStreak;
  final List<String> achievementsUnlocked;
  final DateTime lastActivityDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProgressionStats({
    required this.userId,
    required this.level,
    required this.xp,
    required this.xpToNextLevel,
    required this.totalFlashcardsCompleted,
    required this.totalCorrectAnswers,
    required this.totalIncorrectAnswers,
    required this.currentDailyStreak,
    required this.longestDailyStreak,
    required this.currentWeeklyStreak,
    required this.longestWeeklyStreak,
    required this.achievementsUnlocked,
    required this.lastActivityDate,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProgressionStats.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserProgressionStats(
      userId: doc.id,
      level: data['level'] ?? 1,
      xp: data['xp'] ?? 0,
      xpToNextLevel: data['xpToNextLevel'] ?? 100,
      totalFlashcardsCompleted: data['totalFlashcardsCompleted'] ?? 0,
      totalCorrectAnswers: data['totalCorrectAnswers'] ?? 0,
      totalIncorrectAnswers: data['totalIncorrectAnswers'] ?? 0,
      currentDailyStreak: data['currentDailyStreak'] ?? 0,
      longestDailyStreak: data['longestDailyStreak'] ?? 0,
      currentWeeklyStreak: data['currentWeeklyStreak'] ?? 0,
      longestWeeklyStreak: data['longestWeeklyStreak'] ?? 0,
      achievementsUnlocked:
          List<String>.from(data['achievementsUnlocked'] ?? []),
      lastActivityDate: (data['lastActivityDate'] as Timestamp).toDate(),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'level': level,
      'xp': xp,
      'xpToNextLevel': xpToNextLevel,
      'totalFlashcardsCompleted': totalFlashcardsCompleted,
      'totalCorrectAnswers': totalCorrectAnswers,
      'totalIncorrectAnswers': totalIncorrectAnswers,
      'currentDailyStreak': currentDailyStreak,
      'longestDailyStreak': longestDailyStreak,
      'currentWeeklyStreak': currentWeeklyStreak,
      'longestWeeklyStreak': longestWeeklyStreak,
      'achievementsUnlocked': achievementsUnlocked,
      'lastActivityDate': Timestamp.fromDate(lastActivityDate),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  UserProgressionStats copyWith({
    int? level,
    int? xp,
    int? xpToNextLevel,
    int? totalFlashcardsCompleted,
    int? totalCorrectAnswers,
    int? totalIncorrectAnswers,
    int? currentDailyStreak,
    int? longestDailyStreak,
    int? currentWeeklyStreak,
    int? longestWeeklyStreak,
    List<String>? achievementsUnlocked,
    DateTime? lastActivityDate,
    DateTime? updatedAt,
  }) {
    return UserProgressionStats(
      userId: userId,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      xpToNextLevel: xpToNextLevel ?? this.xpToNextLevel,
      totalFlashcardsCompleted:
          totalFlashcardsCompleted ?? this.totalFlashcardsCompleted,
      totalCorrectAnswers: totalCorrectAnswers ?? this.totalCorrectAnswers,
      totalIncorrectAnswers:
          totalIncorrectAnswers ?? this.totalIncorrectAnswers,
      currentDailyStreak: currentDailyStreak ?? this.currentDailyStreak,
      longestDailyStreak: longestDailyStreak ?? this.longestDailyStreak,
      currentWeeklyStreak: currentWeeklyStreak ?? this.currentWeeklyStreak,
      longestWeeklyStreak: longestWeeklyStreak ?? this.longestWeeklyStreak,
      achievementsUnlocked: achievementsUnlocked ?? this.achievementsUnlocked,
      lastActivityDate: lastActivityDate ?? this.lastActivityDate,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Get accuracy percentage
  double get accuracy {
    final total = totalCorrectAnswers + totalIncorrectAnswers;
    if (total == 0) return 0.0;
    return totalCorrectAnswers / total;
  }

  /// Get progress to next level as percentage
  double get levelProgress {
    final currentLevelXP = (level * level) * 100;
    final progress = (xp - currentLevelXP) / (xpToNextLevel - currentLevelXP);
    return progress.clamp(0.0, 1.0);
  }
}

/// Result of progression update
class ProgressionUpdate {
  final int xpEarned;
  final double bonusMultiplier;
  final int newLevel;
  final bool leveledUp;
  final List<Achievement> newAchievements;
  final UserProgressionStats updatedStats;

  ProgressionUpdate({
    required this.xpEarned,
    required this.bonusMultiplier,
    required this.newLevel,
    required this.leveledUp,
    required this.newAchievements,
    required this.updatedStats,
  });
}

/// Streak tracking data
class StreakData {
  final String userId;
  final DateTime lastActivityDate;
  final int currentDailyStreak;
  final int longestDailyStreak;
  final int currentWeeklyStreak;
  final int longestWeeklyStreak;
  final int totalActiveDays;
  final DateTime updatedAt;

  StreakData({
    required this.userId,
    required this.lastActivityDate,
    required this.currentDailyStreak,
    required this.longestDailyStreak,
    required this.currentWeeklyStreak,
    required this.longestWeeklyStreak,
    required this.totalActiveDays,
    required this.updatedAt,
  });

  factory StreakData.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StreakData(
      userId: doc.id,
      lastActivityDate: (data['lastActivityDate'] as Timestamp).toDate(),
      currentDailyStreak: data['currentDailyStreak'] ?? 0,
      longestDailyStreak: data['longestDailyStreak'] ?? 0,
      currentWeeklyStreak: data['currentWeeklyStreak'] ?? 0,
      longestWeeklyStreak: data['longestWeeklyStreak'] ?? 0,
      totalActiveDays: data['totalActiveDays'] ?? 0,
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'lastActivityDate': Timestamp.fromDate(lastActivityDate),
      'currentDailyStreak': currentDailyStreak,
      'longestDailyStreak': longestDailyStreak,
      'currentWeeklyStreak': currentWeeklyStreak,
      'longestWeeklyStreak': longestWeeklyStreak,
      'totalActiveDays': totalActiveDays,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  StreakData copyWith({
    DateTime? lastActivityDate,
    int? currentDailyStreak,
    int? longestDailyStreak,
    int? currentWeeklyStreak,
    int? longestWeeklyStreak,
    int? totalActiveDays,
    DateTime? updatedAt,
  }) {
    return StreakData(
      userId: userId,
      lastActivityDate: lastActivityDate ?? this.lastActivityDate,
      currentDailyStreak: currentDailyStreak ?? this.currentDailyStreak,
      longestDailyStreak: longestDailyStreak ?? this.longestDailyStreak,
      currentWeeklyStreak: currentWeeklyStreak ?? this.currentWeeklyStreak,
      longestWeeklyStreak: longestWeeklyStreak ?? this.longestWeeklyStreak,
      totalActiveDays: totalActiveDays ?? this.totalActiveDays,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// Streak update result
class StreakUpdate {
  final int currentStreak;
  final int longestStreak;
  final bool streakExtended;

  StreakUpdate({
    required this.currentStreak,
    required this.longestStreak,
    required this.streakExtended,
  });
}

/// Daily goal tracking
class DailyGoal {
  final String id;
  final String userId;
  final DateTime date;
  final int targetFlashcards;
  final int completedFlashcards;
  final int targetXP;
  final int earnedXP;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  DailyGoal({
    required this.id,
    required this.userId,
    required this.date,
    required this.targetFlashcards,
    required this.completedFlashcards,
    required this.targetXP,
    required this.earnedXP,
    required this.isCompleted,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DailyGoal.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DailyGoal(
      id: doc.id,
      userId: data['userId'],
      date: (data['date'] as Timestamp).toDate(),
      targetFlashcards: data['targetFlashcards'] ?? 20,
      completedFlashcards: data['completedFlashcards'] ?? 0,
      targetXP: data['targetXP'] ?? 200,
      earnedXP: data['earnedXP'] ?? 0,
      isCompleted: data['isCompleted'] ?? false,
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'date': Timestamp.fromDate(date),
      'targetFlashcards': targetFlashcards,
      'completedFlashcards': completedFlashcards,
      'targetXP': targetXP,
      'earnedXP': earnedXP,
      'isCompleted': isCompleted,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  DailyGoal copyWith({
    int? targetFlashcards,
    int? completedFlashcards,
    int? targetXP,
    int? earnedXP,
    bool? isCompleted,
    DateTime? completedAt,
    DateTime? updatedAt,
  }) {
    return DailyGoal(
      id: id,
      userId: userId,
      date: date,
      targetFlashcards: targetFlashcards ?? this.targetFlashcards,
      completedFlashcards: completedFlashcards ?? this.completedFlashcards,
      targetXP: targetXP ?? this.targetXP,
      earnedXP: earnedXP ?? this.earnedXP,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Get progress percentage
  double get flashcardProgress {
    return (completedFlashcards / targetFlashcards).clamp(0.0, 1.0);
  }

  /// Get XP progress percentage
  double get xpProgress {
    return (earnedXP / targetXP).clamp(0.0, 1.0);
  }
}

/// Achievement definition
class Achievement {
  final String id;
  final String title;
  final String description;
  final String iconName;
  final int xpReward;
  final Map<String, dynamic> condition;
  final DateTime? unlockedAt;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.xpReward,
    required this.condition,
    this.unlockedAt,
  });

  factory Achievement.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Achievement(
      id: data['achievementId'],
      title: data['title'],
      description: data['description'],
      iconName: data['iconName'],
      xpReward: data['xpReward'],
      condition: {},
      unlockedAt: data['unlockedAt'] != null
          ? (data['unlockedAt'] as Timestamp).toDate()
          : null,
    );
  }
}
