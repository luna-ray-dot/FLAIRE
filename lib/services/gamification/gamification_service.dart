import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../social/social_sharing_service.dart';

/// Gamification Service
/// Handles enhanced achievements, leaderboards, daily challenges, streaks, and rewards
class GamificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SocialSharingService _sharingService;

  GamificationService(this._sharingService);

  // ============================================================================
  // ENHANCED ACHIEVEMENT SYSTEM
  // ============================================================================

  /// Check and award achievements automatically
  Future<List<Achievement>> checkAndAwardAchievements(String userId) async {
    final userStats = await _getUserStats(userId);
    final unlockedAchievements = <Achievement>[];

    for (final achievement in _allAchievements) {
      // Check if already unlocked
      final existing = await _firestore
          .collection('user_achievements')
          .where('userId', isEqualTo: userId)
          .where('achievementId', isEqualTo: achievement.id)
          .get();

      if (existing.docs.isNotEmpty) continue;

      // Check if unlocked now
      if (_checkAchievementCriteria(achievement, userStats)) {
        await _unlockAchievement(userId, achievement);
        unlockedAchievements.add(achievement);
      }
    }

    return unlockedAchievements;
  }

  Future<void> _unlockAchievement(
      String userId, Achievement achievement) async {
    await _firestore.collection('user_achievements').add({
      'userId': userId,
      'achievementId': achievement.id,
      'title': achievement.title,
      'description': achievement.description,
      'icon': achievement.icon,
      'rarity': achievement.rarity.toString(),
      'xpReward': achievement.xpReward,
      'unlockedAt': FieldValue.serverTimestamp(),
    });

    // Award XP
    await _firestore.collection('users').doc(userId).update({
      'totalXP': FieldValue.increment(achievement.xpReward),
    });

    // Auto-share to feed if rare or legendary
    if (achievement.rarity == AchievementRarity.rare ||
        achievement.rarity == AchievementRarity.legendary) {
      await _sharingService.shareAchievement(
        userId: userId,
        achievementId: achievement.id,
        achievementTitle: achievement.title,
        achievementDescription: achievement.description,
        achievementIcon: achievement.icon,
      );
    }
  }

  bool _checkAchievementCriteria(
      Achievement achievement, Map<String, dynamic> stats) {
    switch (achievement.id) {
      // Battle achievements
      case 'first_battle':
        return (stats['battlesPlayed'] as int? ?? 0) >= 1;
      case 'battle_veteran':
        return (stats['battlesPlayed'] as int? ?? 0) >= 100;
      case 'battle_master':
        return (stats['battlesWon'] as int? ?? 0) >= 500;
      case 'perfect_10':
        return (stats['consecutiveWins'] as int? ?? 0) >= 10;
      case 'undefeated':
        return (stats['consecutiveWins'] as int? ?? 0) >= 50;

      // Study achievements
      case 'first_study':
        return (stats['studySessions'] as int? ?? 0) >= 1;
      case 'knowledge_seeker':
        return (stats['studySessions'] as int? ?? 0) >= 100;
      case 'study_master':
        return (stats['totalStudyHours'] as double? ?? 0) >= 100;
      case 'night_owl':
        return (stats['lateNightStudies'] as int? ?? 0) >= 50;
      case 'early_bird':
        return (stats['earlyMorningStudies'] as int? ?? 0) >= 50;

      // Social achievements
      case 'first_friend':
        return (stats['friendCount'] as int? ?? 0) >= 1;
      case 'popular':
        return (stats['friendCount'] as int? ?? 0) >= 50;
      case 'influencer':
        return (stats['friendCount'] as int? ?? 0) >= 200;
      case 'group_founder':
        return (stats['groupsCreated'] as int? ?? 0) >= 1;
      case 'group_leader':
        return (stats['groupsCreated'] as int? ?? 0) >= 10;

      // Creator achievements
      case 'first_course':
        return (stats['coursesCreated'] as int? ?? 0) >= 1;
      case 'prolific_creator':
        return (stats['coursesCreated'] as int? ?? 0) >= 10;
      case 'master_educator':
        return (stats['coursesCreated'] as int? ?? 0) >= 50;
      case 'first_sale':
        return (stats['itemsSold'] as int? ?? 0) >= 1;
      case 'entrepreneur':
        return (stats['totalRevenue'] as double? ?? 0) >= 1000;
      case 'top_seller':
        return (stats['totalRevenue'] as double? ?? 0) >= 10000;

      // Quality achievements
      case 'five_star':
        return (stats['averageRating'] as double? ?? 0) >= 5.0 &&
            (stats['totalReviews'] as int? ?? 0) >= 10;
      case 'highly_rated':
        return (stats['averageRating'] as double? ?? 0) >= 4.5 &&
            (stats['totalReviews'] as int? ?? 0) >= 100;
      case 'perfectionist':
        return (stats['perfectScores'] as int? ?? 0) >= 50;

      // Streak achievements
      case 'week_warrior':
        return (stats['currentStreak'] as int? ?? 0) >= 7;
      case 'month_master':
        return (stats['currentStreak'] as int? ?? 0) >= 30;
      case 'year_legend':
        return (stats['currentStreak'] as int? ?? 0) >= 365;

      default:
        return false;
    }
  }

  Future<Map<String, dynamic>> _getUserStats(String userId) async {
    // Aggregate stats from multiple collections
    final userDoc = await _firestore.collection('users').doc(userId).get();
    final battleStats = await _getBattleStats(userId);
    final studyStats = await _getStudyStats(userId);
    final socialStats = await _getSocialStats(userId);
    final creatorStats = await _getCreatorStats(userId);

    return {
      ...userDoc.data() ?? {},
      ...battleStats,
      ...studyStats,
      ...socialStats,
      ...creatorStats,
    };
  }

  Future<Map<String, int>> _getBattleStats(String userId) async {
    final snapshot = await _firestore
        .collection('battles')
        .where('participants', arrayContains: userId)
        .get();

    int won = 0, played = snapshot.docs.length;
    int currentStreak = 0, maxStreak = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['winnerId'] == userId) {
        won++;
        currentStreak++;
        maxStreak = max(maxStreak, currentStreak);
      } else {
        currentStreak = 0;
      }
    }

    return {
      'battlesPlayed': played,
      'battlesWon': won,
      'consecutiveWins': maxStreak,
    };
  }

  Future<Map<String, dynamic>> _getStudyStats(String userId) async {
    final snapshot = await _firestore
        .collection('study_sessions')
        .where('userId', isEqualTo: userId)
        .get();

    double totalHours = 0;
    int lateNight = 0, earlyMorning = 0;

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final duration = (data['duration'] as num?)?.toDouble() ?? 0;
      totalHours += duration / 3600; // Convert seconds to hours

      final hour = (data['startTime'] as Timestamp?)?.toDate().hour ?? 0;
      if (hour >= 22 || hour <= 4) lateNight++;
      if (hour >= 5 && hour <= 7) earlyMorning++;
    }

    return {
      'studySessions': snapshot.docs.length,
      'totalStudyHours': totalHours,
      'lateNightStudies': lateNight,
      'earlyMorningStudies': earlyMorning,
    };
  }

  Future<Map<String, int>> _getSocialStats(String userId) async {
    final friendsSnapshot = await _firestore
        .collection('friendships')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'accepted')
        .get();

    final groupsSnapshot = await _firestore
        .collection('study_groups')
        .where('creatorId', isEqualTo: userId)
        .get();

    return {
      'friendCount': friendsSnapshot.docs.length,
      'groupsCreated': groupsSnapshot.docs.length,
    };
  }

  Future<Map<String, dynamic>> _getCreatorStats(String userId) async {
    final coursesSnapshot = await _firestore
        .collection('courses')
        .where('creatorId', isEqualTo: userId)
        .get();

    final salesSnapshot = await _firestore
        .collection('marketplace_transactions')
        .where('sellerId', isEqualTo: userId)
        .get();

    double totalRevenue = 0;
    for (final doc in salesSnapshot.docs) {
      totalRevenue += (doc.data()['amount'] as num?)?.toDouble() ?? 0;
    }

    // Get average rating
    final reviewsSnapshot = await _firestore
        .collection('reviews')
        .where('creatorId', isEqualTo: userId)
        .get();

    double avgRating = 0;
    if (reviewsSnapshot.docs.isNotEmpty) {
      double sum = 0;
      for (final doc in reviewsSnapshot.docs) {
        sum += (doc.data()['rating'] as num?)?.toDouble() ?? 0;
      }
      avgRating = sum / reviewsSnapshot.docs.length;
    }

    return {
      'coursesCreated': coursesSnapshot.docs.length,
      'itemsSold': salesSnapshot.docs.length,
      'totalRevenue': totalRevenue,
      'averageRating': avgRating,
      'totalReviews': reviewsSnapshot.docs.length,
    };
  }

  /// Get user's unlocked achievements
  Future<List<Map<String, dynamic>>> getUserAchievements(String userId) async {
    final snapshot = await _firestore
        .collection('user_achievements')
        .where('userId', isEqualTo: userId)
        .orderBy('unlockedAt', descending: true)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  // ============================================================================
  // LEADERBOARDS
  // ============================================================================

  /// Get global leaderboard
  Future<List<LeaderboardEntry>> getLeaderboard({
    required LeaderboardType type,
    required LeaderboardPeriod period,
    int limit = 100,
  }) async {
    final now = DateTime.now();

    // Note: Period filtering would be implemented based on timestamp field in query
    // For simplicity, we return top performers across all time
    // ignore: unused_local_variable
    DateTime startDate;

    switch (period) {
      case LeaderboardPeriod.daily:
        startDate = DateTime(now.year, now.month, now.day);
        break;
      case LeaderboardPeriod.weekly:
        startDate = now.subtract(Duration(days: now.weekday - 1));
        break;
      case LeaderboardPeriod.monthly:
        startDate = DateTime(now.year, now.month, 1);
        break;
      case LeaderboardPeriod.allTime:
        startDate = DateTime(2020, 1, 1); // App launch date
        break;
    }

    Query query;
    String scoreField;

    switch (type) {
      case LeaderboardType.xp:
        query = _firestore.collection('users');
        scoreField = 'totalXP';
        break;
      case LeaderboardType.battles:
        query = _firestore.collection('users');
        scoreField = 'battlesWon';
        break;
      case LeaderboardType.revenue:
        query = _firestore.collection('users');
        scoreField = 'totalRevenue';
        break;
      case LeaderboardType.students:
        query = _firestore.collection('users');
        scoreField = 'totalStudents';
        break;
      case LeaderboardType.streak:
        query = _firestore.collection('users');
        scoreField = 'currentStreak';
        break;
    }

    final snapshot =
        await query.orderBy(scoreField, descending: true).limit(limit).get();

    final entries = <LeaderboardEntry>[];
    int rank = 1;

    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      entries.add(LeaderboardEntry(
        rank: rank++,
        userId: doc.id,
        username: data['username'] as String? ?? 'Unknown',
        avatarUrl: data['avatarUrl'] as String?,
        score: (data[scoreField] as num?)?.toDouble() ?? 0,
        level: (data['level'] as int?) ?? 1,
      ));
    }

    return entries;
  }

  /// Get user's rank on leaderboard
  Future<int> getUserRank({
    required String userId,
    required LeaderboardType type,
  }) async {
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) return 0;

    final userData = userDoc.data()!;
    String scoreField;

    switch (type) {
      case LeaderboardType.xp:
        scoreField = 'totalXP';
        break;
      case LeaderboardType.battles:
        scoreField = 'battlesWon';
        break;
      case LeaderboardType.revenue:
        scoreField = 'totalRevenue';
        break;
      case LeaderboardType.students:
        scoreField = 'totalStudents';
        break;
      case LeaderboardType.streak:
        scoreField = 'currentStreak';
        break;
    }

    final userScore = (userData[scoreField] as num?)?.toDouble() ?? 0;

    // Count users with higher score
    final snapshot = await _firestore
        .collection('users')
        .where(scoreField, isGreaterThan: userScore)
        .get();

    return snapshot.docs.length + 1;
  }

  // ============================================================================
  // DAILY CHALLENGES
  // ============================================================================

  /// Get today's challenges for user
  Future<List<DailyChallenge>> getTodaysChallenges(String userId) async {
    final today = DateTime.now();
    final todayStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    // Check if challenges exist for today
    final existingSnapshot = await _firestore
        .collection('daily_challenges')
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: todayStr)
        .get();

    if (existingSnapshot.docs.isNotEmpty) {
      return existingSnapshot.docs
          .map((doc) => DailyChallenge.fromMap(doc.data()))
          .toList();
    }

    // Generate new challenges
    final challenges = await _generateDailyChallenges(userId);

    // Save to Firestore
    final batch = _firestore.batch();
    for (final challenge in challenges) {
      final ref = _firestore.collection('daily_challenges').doc();
      batch.set(ref, {
        ...challenge.toMap(),
        'challengeId': ref.id,
        'userId': userId,
        'date': todayStr,
      });
    }
    await batch.commit();

    return challenges;
  }

  Future<List<DailyChallenge>> _generateDailyChallenges(String userId) async {
    final random = Random(DateTime.now().day);
    final challenges = <DailyChallenge>[];

    // Select 3 random challenge types
    final allTypes = ChallengeType.values.toList()..shuffle(random);
    final selectedTypes = allTypes.take(3).toList();

    for (final type in selectedTypes) {
      challenges.add(_createChallenge(type));
    }

    return challenges;
  }

  DailyChallenge _createChallenge(ChallengeType type) {
    switch (type) {
      case ChallengeType.winBattles:
        return DailyChallenge(
          id: '',
          type: type,
          title: 'Battle Champion',
          description: 'Win 5 battles today',
          targetValue: 5,
          currentValue: 0,
          xpReward: 100,
          lpReward: 50,
          expiresAt: DateTime.now().add(const Duration(days: 1)),
        );
      case ChallengeType.studyMinutes:
        return DailyChallenge(
          id: '',
          type: type,
          title: 'Study Session',
          description: 'Study for 30 minutes',
          targetValue: 30,
          currentValue: 0,
          xpReward: 75,
          lpReward: 30,
          expiresAt: DateTime.now().add(const Duration(days: 1)),
        );
      case ChallengeType.perfectScore:
        return DailyChallenge(
          id: '',
          type: type,
          title: 'Perfectionist',
          description: 'Get 3 perfect scores',
          targetValue: 3,
          currentValue: 0,
          xpReward: 150,
          lpReward: 75,
          expiresAt: DateTime.now().add(const Duration(days: 1)),
        );
      case ChallengeType.completeQuest:
        return DailyChallenge(
          id: '',
          type: type,
          title: 'Quest Master',
          description: 'Complete 2 quests',
          targetValue: 2,
          currentValue: 0,
          xpReward: 100,
          lpReward: 50,
          expiresAt: DateTime.now().add(const Duration(days: 1)),
        );
      case ChallengeType.helpFriends:
        return DailyChallenge(
          id: '',
          type: type,
          title: 'Team Player',
          description: 'Help 3 friends',
          targetValue: 3,
          currentValue: 0,
          xpReward: 80,
          lpReward: 40,
          expiresAt: DateTime.now().add(const Duration(days: 1)),
        );
    }
  }

  /// Update challenge progress
  Future<void> updateChallengeProgress({
    required String userId,
    required ChallengeType type,
    required int increment,
  }) async {
    final today = DateTime.now();
    final todayStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';

    final snapshot = await _firestore
        .collection('daily_challenges')
        .where('userId', isEqualTo: userId)
        .where('date', isEqualTo: todayStr)
        .where('type', isEqualTo: type.toString())
        .get();

    if (snapshot.docs.isEmpty) return;

    final challengeDoc = snapshot.docs.first;
    final data = challengeDoc.data();
    final currentValue = (data['currentValue'] as int?) ?? 0;
    final targetValue = (data['targetValue'] as int?) ?? 0;
    final completed = data['completed'] as bool? ?? false;

    if (completed) return; // Already completed

    final newValue = currentValue + increment;

    if (newValue >= targetValue) {
      // Challenge completed!
      await challengeDoc.reference.update({
        'currentValue': newValue,
        'completed': true,
        'completedAt': FieldValue.serverTimestamp(),
      });

      // Award rewards
      final xpReward = (data['xpReward'] as int?) ?? 0;
      final lpReward = (data['lpReward'] as int?) ?? 0;

      await _firestore.collection('users').doc(userId).update({
        'totalXP': FieldValue.increment(xpReward),
        'learningPoints': FieldValue.increment(lpReward),
      });
    } else {
      await challengeDoc.reference.update({
        'currentValue': newValue,
      });
    }
  }

  // ============================================================================
  // STREAK TRACKING
  // ============================================================================

  /// Update user's daily streak
  Future<StreakResult> updateStreak(String userId) async {
    final userRef = _firestore.collection('users').doc(userId);
    final userDoc = await userRef.get();

    if (!userDoc.exists) {
      return StreakResult(currentStreak: 0, newMilestone: false);
    }

    final data = userDoc.data()!;
    final lastActiveDate = (data['lastActiveDate'] as Timestamp?)?.toDate();
    final currentStreak = (data['currentStreak'] as int?) ?? 0;
    final maxStreak = (data['maxStreak'] as int?) ?? 0;

    final today = DateTime.now();
    final todayStart = DateTime(today.year, today.month, today.day);

    int newStreak = currentStreak;
    bool newMilestone = false;

    if (lastActiveDate == null) {
      // First time
      newStreak = 1;
    } else {
      final lastActiveStart = DateTime(
          lastActiveDate.year, lastActiveDate.month, lastActiveDate.day);
      final daysDiff = todayStart.difference(lastActiveStart).inDays;

      if (daysDiff == 0) {
        // Already active today
        newStreak = currentStreak;
      } else if (daysDiff == 1) {
        // Consecutive day
        newStreak = currentStreak + 1;
      } else {
        // Streak broken
        newStreak = 1;
      }
    }

    // Check for milestones
    if (newStreak == 7 ||
        newStreak == 30 ||
        newStreak == 100 ||
        newStreak == 365) {
      newMilestone = true;
      await _sharingService.shareStreak(
        userId: userId,
        streakDays: newStreak,
        streakType: 'Daily Activity',
      );
    }

    // Update Firestore
    await userRef.update({
      'currentStreak': newStreak,
      'maxStreak': max(newStreak, maxStreak),
      'lastActiveDate': FieldValue.serverTimestamp(),
    });

    return StreakResult(currentStreak: newStreak, newMilestone: newMilestone);
  }

  // ============================================================================
  // REWARD MULTIPLIERS
  // ============================================================================

  /// Calculate XP multiplier based on active boosts
  Future<double> getXPMultiplier(String userId) async {
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) return 1.0;

    final data = userDoc.data()!;
    double multiplier = 1.0;

    // Streak bonus
    final streak = (data['currentStreak'] as int?) ?? 0;
    if (streak >= 7) multiplier += 0.1;
    if (streak >= 30) multiplier += 0.2;
    if (streak >= 100) multiplier += 0.3;

    // Premium bonus
    final isPremium = data['isPremium'] as bool? ?? false;
    if (isPremium) multiplier += 0.5;

    // Time-limited boost
    final boostExpiry = (data['xpBoostExpiry'] as Timestamp?)?.toDate();
    if (boostExpiry != null && boostExpiry.isAfter(DateTime.now())) {
      multiplier += (data['xpBoostAmount'] as num?)?.toDouble() ?? 0;
    }

    return multiplier;
  }

  /// Activate XP boost
  Future<void> activateXPBoost({
    required String userId,
    required double amount,
    required Duration duration,
  }) async {
    final expiry = DateTime.now().add(duration);

    await _firestore.collection('users').doc(userId).update({
      'xpBoostAmount': amount,
      'xpBoostExpiry': Timestamp.fromDate(expiry),
    });
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final AchievementRarity rarity;
  final int xpReward;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.rarity,
    required this.xpReward,
  });
}

enum AchievementRarity { common, uncommon, rare, legendary }

final List<Achievement> _allAchievements = [
  // Battle achievements
  Achievement(
      id: 'first_battle',
      title: 'First Battle',
      description: 'Complete your first battle',
      icon: '⚔️',
      rarity: AchievementRarity.common,
      xpReward: 50),
  Achievement(
      id: 'battle_veteran',
      title: 'Battle Veteran',
      description: 'Play 100 battles',
      icon: '🎖️',
      rarity: AchievementRarity.uncommon,
      xpReward: 500),
  Achievement(
      id: 'battle_master',
      title: 'Battle Master',
      description: 'Win 500 battles',
      icon: '👑',
      rarity: AchievementRarity.rare,
      xpReward: 2000),
  Achievement(
      id: 'perfect_10',
      title: 'Perfect 10',
      description: 'Win 10 battles in a row',
      icon: '🔟',
      rarity: AchievementRarity.rare,
      xpReward: 1000),
  Achievement(
      id: 'undefeated',
      title: 'Undefeated',
      description: 'Win 50 battles in a row',
      icon: '👑',
      rarity: AchievementRarity.legendary,
      xpReward: 5000),

  // Study achievements
  Achievement(
      id: 'first_study',
      title: 'First Steps',
      description: 'Complete your first study session',
      icon: '📚',
      rarity: AchievementRarity.common,
      xpReward: 50),
  Achievement(
      id: 'knowledge_seeker',
      title: 'Knowledge Seeker',
      description: 'Complete 100 study sessions',
      icon: '🎓',
      rarity: AchievementRarity.uncommon,
      xpReward: 500),
  Achievement(
      id: 'study_master',
      title: 'Study Master',
      description: 'Study for 100 hours',
      icon: '📖',
      rarity: AchievementRarity.rare,
      xpReward: 2000),
  Achievement(
      id: 'night_owl',
      title: 'Night Owl',
      description: 'Study 50 times after 10 PM',
      icon: '🦉',
      rarity: AchievementRarity.uncommon,
      xpReward: 300),
  Achievement(
      id: 'early_bird',
      title: 'Early Bird',
      description: 'Study 50 times before 7 AM',
      icon: '🐦',
      rarity: AchievementRarity.uncommon,
      xpReward: 300),

  // Social achievements
  Achievement(
      id: 'first_friend',
      title: 'Making Friends',
      description: 'Add your first friend',
      icon: '👋',
      rarity: AchievementRarity.common,
      xpReward: 50),
  Achievement(
      id: 'popular',
      title: 'Popular',
      description: 'Have 50 friends',
      icon: '🌟',
      rarity: AchievementRarity.uncommon,
      xpReward: 500),
  Achievement(
      id: 'influencer',
      title: 'Influencer',
      description: 'Have 200 friends',
      icon: '💫',
      rarity: AchievementRarity.rare,
      xpReward: 2000),
  Achievement(
      id: 'group_founder',
      title: 'Group Founder',
      description: 'Create a study group',
      icon: '👥',
      rarity: AchievementRarity.common,
      xpReward: 100),
  Achievement(
      id: 'group_leader',
      title: 'Group Leader',
      description: 'Create 10 study groups',
      icon: '👑',
      rarity: AchievementRarity.uncommon,
      xpReward: 1000),

  // Creator achievements
  Achievement(
      id: 'first_course',
      title: 'First Course',
      description: 'Create your first course',
      icon: '🎨',
      rarity: AchievementRarity.common,
      xpReward: 100),
  Achievement(
      id: 'prolific_creator',
      title: 'Prolific Creator',
      description: 'Create 10 courses',
      icon: '🏆',
      rarity: AchievementRarity.uncommon,
      xpReward: 1000),
  Achievement(
      id: 'master_educator',
      title: 'Master Educator',
      description: 'Create 50 courses',
      icon: '👨‍🏫',
      rarity: AchievementRarity.rare,
      xpReward: 5000),
  Achievement(
      id: 'first_sale',
      title: 'First Sale',
      description: 'Make your first sale',
      icon: '💰',
      rarity: AchievementRarity.common,
      xpReward: 100),
  Achievement(
      id: 'entrepreneur',
      title: 'Entrepreneur',
      description: 'Earn 1,000 LP',
      icon: '💼',
      rarity: AchievementRarity.uncommon,
      xpReward: 1000),
  Achievement(
      id: 'top_seller',
      title: 'Top Seller',
      description: 'Earn 10,000 LP',
      icon: '💎',
      rarity: AchievementRarity.rare,
      xpReward: 5000),

  // Quality achievements
  Achievement(
      id: 'five_star',
      title: 'Five Star',
      description: 'Get 10 5-star ratings',
      icon: '⭐',
      rarity: AchievementRarity.uncommon,
      xpReward: 500),
  Achievement(
      id: 'highly_rated',
      title: 'Highly Rated',
      description: 'Maintain 4.5+ rating with 100 reviews',
      icon: '🌟',
      rarity: AchievementRarity.rare,
      xpReward: 2000),
  Achievement(
      id: 'perfectionist',
      title: 'Perfectionist',
      description: 'Get 50 perfect scores',
      icon: '💯',
      rarity: AchievementRarity.rare,
      xpReward: 1500),

  // Streak achievements
  Achievement(
      id: 'week_warrior',
      title: 'Week Warrior',
      description: '7 day streak',
      icon: '🔥',
      rarity: AchievementRarity.common,
      xpReward: 200),
  Achievement(
      id: 'month_master',
      title: 'Month Master',
      description: '30 day streak',
      icon: '🔥🔥',
      rarity: AchievementRarity.uncommon,
      xpReward: 1000),
  Achievement(
      id: 'year_legend',
      title: 'Year Legend',
      description: '365 day streak',
      icon: '🔥🔥🔥',
      rarity: AchievementRarity.legendary,
      xpReward: 10000),
];

enum LeaderboardType { xp, battles, revenue, students, streak }

enum LeaderboardPeriod { daily, weekly, monthly, allTime }

class LeaderboardEntry {
  final int rank;
  final String userId;
  final String username;
  final String? avatarUrl;
  final double score;
  final int level;

  LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.score,
    required this.level,
  });
}

enum ChallengeType {
  winBattles,
  studyMinutes,
  perfectScore,
  completeQuest,
  helpFriends
}

class DailyChallenge {
  final String id;
  final ChallengeType type;
  final String title;
  final String description;
  final int targetValue;
  final int currentValue;
  final int xpReward;
  final int lpReward;
  final DateTime expiresAt;
  final bool completed;

  DailyChallenge({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.targetValue,
    required this.currentValue,
    required this.xpReward,
    required this.lpReward,
    required this.expiresAt,
    this.completed = false,
  });

  double get progress => (currentValue / targetValue * 100).clamp(0, 100);
  bool get isCompleted => completed || currentValue >= targetValue;

  Map<String, dynamic> toMap() {
    return {
      'type': type.toString(),
      'title': title,
      'description': description,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'xpReward': xpReward,
      'lpReward': lpReward,
      'expiresAt': Timestamp.fromDate(expiresAt),
      'completed': completed,
    };
  }

  factory DailyChallenge.fromMap(Map<String, dynamic> map) {
    return DailyChallenge(
      id: map['challengeId'] as String? ?? '',
      type: ChallengeType.values.firstWhere((e) => e.toString() == map['type']),
      title: map['title'] as String,
      description: map['description'] as String,
      targetValue: (map['targetValue'] as num).toInt(),
      currentValue: (map['currentValue'] as num?)?.toInt() ?? 0,
      xpReward: (map['xpReward'] as num).toInt(),
      lpReward: (map['lpReward'] as num).toInt(),
      expiresAt: (map['expiresAt'] as Timestamp).toDate(),
      completed: map['completed'] as bool? ?? false,
    );
  }
}

class StreakResult {
  final int currentStreak;
  final bool newMilestone;

  StreakResult({
    required this.currentStreak,
    required this.newMilestone,
  });
}
