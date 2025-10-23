import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Enhanced gamification service for FLAIRE
/// New Features:
/// - Streak milestones (7, 30, 100 days)
/// - Streak freeze mechanism (2 freezes per month)
/// - Standardized point values across all actions
/// - Milestone notifications and badges
class GamificationEnhancementService {
  factory GamificationEnhancementService() => _instance;
  GamificationEnhancementService._internal();
  static final GamificationEnhancementService _instance =
      GamificationEnhancementService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Standardized point values
  static const Map<String, int> pointValues = {
    'document_upload': 50,
    'flashcard_create': 10,
    'flashcard_review': 5,
    'flashcard_master': 15,
    'test_complete': 30,
    'test_perfect_score': 100,
    'study_session_complete': 20,
    'daily_streak': 25,
    'timetable_adherence': 15,
    'group_participation': 10,
    'help_peer': 20,
    'ai_chat_engagement': 5,
    'note_creation': 10,
    'resource_share': 15,
  };

  // Streak milestone thresholds
  static const List<int> streakMilestones = [7, 30, 100];

  /// Award points for an action and check for milestones
  Future<void> awardPoints(String action, {int? customPoints}) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final points = customPoints ?? pointValues[action] ?? 0;
      if (points == 0) {
        Logger.warning('Unknown action or zero points: $action');
        return;
      }

      Logger.info('Awarding $points points for action: $action');

      // Update user's total points
      final userRef = _firestore.collection('users').doc(userId);
      await userRef.update({
        'gamification.totalPoints': FieldValue.increment(points),
        'gamification.lastPointsEarned': points,
        'gamification.lastPointsAction': action,
        'gamification.lastPointsTimestamp': FieldValue.serverTimestamp(),
      });

      // Check for level up
      await _checkLevelUp(userId);

      // Record points history
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('pointsHistory')
          .add({
        'action': action,
        'points': points,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Logger.info('Points awarded successfully');
    } catch (e) {
      Logger.error('Error awarding points: $e');
    }
  }

  /// Check and award streak milestones
  Future<void> checkStreakMilestones(int currentStreak) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      Logger.info('Checking streak milestones for streak: $currentStreak');

      final userRef = _firestore.collection('users').doc(userId);
      final userData = await userRef.get();
      final achievedMilestones = List<int>.from(
        userData.data()?['gamification']?['achievedStreakMilestones'] ?? [],
      );

      // Check each milestone
      for (final milestone in streakMilestones) {
        if (currentStreak >= milestone &&
            !achievedMilestones.contains(milestone)) {
          await _awardStreakMilestone(userId, milestone);
          achievedMilestones.add(milestone);
        }
      }

      // Update achieved milestones
      await userRef.update({
        'gamification.achievedStreakMilestones': achievedMilestones,
      });
    } catch (e) {
      Logger.error('Error checking streak milestones: $e');
    }
  }

  /// Award streak milestone badge and points
  Future<void> _awardStreakMilestone(String userId, int milestone) async {
    try {
      Logger.info('Awarding $milestone-day streak milestone');

      // Award bonus points
      final bonusPoints = milestone * 10; // 70, 300, 1000 points
      await _firestore.collection('users').doc(userId).update({
        'gamification.totalPoints': FieldValue.increment(bonusPoints),
      });

      // Create achievement badge in Firestore
      final achievementId = 'streak_${milestone}_days';
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('achievements')
          .doc(achievementId)
          .set({
        'id': achievementId,
        'title': '$milestone-Day Streak Champion! 🔥',
        'description':
            'You\'ve maintained a study streak for $milestone consecutive days! Keep the momentum going!',
        'points': bonusPoints,
        'category': 'streak',
        'unlocked': true,
        'unlockedAt': FieldValue.serverTimestamp(),
      });

      // Create notification in Firestore for user to see
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add({
        'title': '🎉 Streak Milestone Unlocked!',
        'message':
            'Congratulations! You\'ve reached a $milestone-day study streak! +$bonusPoints points',
        'type': 'achievement',
        'read': false,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Logger.info('Streak milestone awarded successfully');
    } catch (e) {
      Logger.error('Error awarding streak milestone: $e');
    }
  }

  /// Use a streak freeze to protect current streak
  Future<bool> useStreakFreeze() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      Logger.info('Attempting to use streak freeze');

      final userRef = _firestore.collection('users').doc(userId);
      final userData = await userRef.get();
      final data = userData.data();

      // Check current month
      final now = DateTime.now();
      final currentMonth =
          '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final lastResetMonth =
          data?['gamification']?['streakFreezeLastReset'] ?? '';

      // Reset freeze count if new month
      int freezesUsed = 0;
      if (lastResetMonth != currentMonth) {
        await userRef.update({
          'gamification.streakFreezeCount': 0,
          'gamification.streakFreezeLastReset': currentMonth,
        });
      } else {
        freezesUsed = data?['gamification']?['streakFreezeCount'] ?? 0;
      }

      // Check if user has freezes remaining
      const maxFreezesPerMonth = 2;
      if (freezesUsed >= maxFreezesPerMonth) {
        Logger.warning('No streak freezes remaining this month');

        // Create notification in Firestore
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('notifications')
            .add({
          'title': '❄️ No Freezes Remaining',
          'message':
              'You\'ve used all $maxFreezesPerMonth streak freezes this month. Study today to maintain your streak!',
          'type': 'warning',
          'read': false,
          'timestamp': FieldValue.serverTimestamp(),
        });

        return false;
      }

      // Use a freeze
      await userRef.update({
        'gamification.streakFreezeCount': FieldValue.increment(1),
        'gamification.lastStreakFreezeUsed': FieldValue.serverTimestamp(),
      });

      // Extend streak grace period by 1 day
      await userRef.update({
        'gamification.streakGracePeriod': FieldValue.serverTimestamp(),
      });

      // Send confirmation notification
      final freezesRemaining = maxFreezesPerMonth - (freezesUsed + 1);
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add({
        'title': '❄️ Streak Freeze Activated!',
        'message':
            'Your streak is protected for today. $freezesRemaining freeze(s) remaining this month.',
        'type': 'info',
        'read': false,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Logger.info('Streak freeze used successfully');
      return true;
    } catch (e) {
      Logger.error('Error using streak freeze: $e');
      return false;
    }
  }

  /// Get remaining streak freezes for current month
  Future<int> getRemainingStreakFreezes() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return 0;

      final userRef = _firestore.collection('users').doc(userId);
      final userData = await userRef.get();
      final data = userData.data();

      final now = DateTime.now();
      final currentMonth =
          '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final lastResetMonth =
          data?['gamification']?['streakFreezeLastReset'] ?? '';

      // If new month, return max freezes
      if (lastResetMonth != currentMonth) {
        return 2;
      }

      // Return remaining freezes
      final used = (data?['gamification']?['streakFreezeCount'] ?? 0) as int;
      return 2 - used;
    } catch (e) {
      Logger.error('Error getting remaining freezes: $e');
      return 0;
    }
  }

  /// Check for level up based on total points
  Future<void> _checkLevelUp(String userId) async {
    try {
      final userRef = _firestore.collection('users').doc(userId);
      final userData = await userRef.get();
      final data = userData.data();

      final totalPoints = data?['gamification']?['totalPoints'] ?? 0;
      final currentLevel = data?['gamification']?['level'] ?? 1;

      // Level thresholds: 100, 300, 600, 1000, 1500, 2100, 2800, 3600, 4500, 5500...
      final nextLevelPoints = _calculateLevelThreshold(currentLevel + 1);

      if (totalPoints >= nextLevelPoints) {
        final newLevel = currentLevel + 1;

        await userRef.update({
          'gamification.level': newLevel,
          'gamification.levelUpTimestamp': FieldValue.serverTimestamp(),
        });

        // Award level up badge in Firestore
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('achievements')
            .doc('level_$newLevel')
            .set({
          'id': 'level_$newLevel',
          'title': 'Level $newLevel Achieved! ⭐',
          'description':
              'You\'ve reached level $newLevel! Your dedication is paying off!',
          'points': newLevel * 50,
          'category': 'level',
          'unlocked': true,
          'unlockedAt': FieldValue.serverTimestamp(),
        });

        // Send notification
        await _firestore
            .collection('users')
            .doc(userId)
            .collection('notifications')
            .add({
          'title': '⭐ Level Up!',
          'message': 'Congratulations! You\'ve reached Level $newLevel!',
          'type': 'achievement',
          'read': false,
          'timestamp': FieldValue.serverTimestamp(),
        });

        Logger.info('User leveled up to level $newLevel');
      }
    } catch (e) {
      Logger.error('Error checking level up: $e');
    }
  }

  /// Calculate points required for a specific level
  int _calculateLevelThreshold(int level) {
    // Progressive difficulty: level 2 = 100, level 3 = 300, level 4 = 600, etc.
    return (level - 1) * (level - 1) * 100;
  }

  /// Get user's current level and progress
  Future<Map<String, dynamic>> getLevelProgress() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        return {
          'level': 1,
          'totalPoints': 0,
          'currentLevelPoints': 0,
          'nextLevelPoints': 100,
          'progressPercent': 0.0,
        };
      }

      final userRef = _firestore.collection('users').doc(userId);
      final userData = await userRef.get();
      final data = userData.data();

      final totalPoints = data?['gamification']?['totalPoints'] ?? 0;
      final currentLevel = data?['gamification']?['level'] ?? 1;

      final currentLevelPoints = _calculateLevelThreshold(currentLevel);
      final nextLevelPoints = _calculateLevelThreshold(currentLevel + 1);
      final pointsInCurrentLevel = totalPoints - currentLevelPoints;
      final pointsNeededForLevel = nextLevelPoints - currentLevelPoints;
      final progressPercent =
          (pointsInCurrentLevel / pointsNeededForLevel) * 100;

      return {
        'level': currentLevel,
        'totalPoints': totalPoints,
        'currentLevelPoints': pointsInCurrentLevel,
        'nextLevelPoints': pointsNeededForLevel,
        'progressPercent': progressPercent.clamp(0.0, 100.0),
      };
    } catch (e) {
      Logger.error('Error getting level progress: $e');
      return {
        'level': 1,
        'totalPoints': 0,
        'currentLevelPoints': 0,
        'nextLevelPoints': 100,
        'progressPercent': 0.0,
      };
    }
  }

  /// Get leaderboard rankings
  Future<List<Map<String, dynamic>>> getLeaderboard({
    int limit = 10,
    String period = 'all-time', // 'all-time', 'weekly', 'monthly'
  }) async {
    try {
      Logger.info('Fetching leaderboard: $period');

      Query query = _firestore.collection('users');

      // Filter by time period if needed
      if (period == 'weekly') {
        final weekAgo = DateTime.now().subtract(const Duration(days: 7));
        query = query.where('gamification.lastPointsTimestamp',
            isGreaterThan: Timestamp.fromDate(weekAgo));
      } else if (period == 'monthly') {
        final monthAgo = DateTime.now().subtract(const Duration(days: 30));
        query = query.where('gamification.lastPointsTimestamp',
            isGreaterThan: Timestamp.fromDate(monthAgo));
      }

      // Order by total points
      query = query
          .orderBy('gamification.totalPoints', descending: true)
          .limit(limit);

      final snapshot = await query.get();

      final leaderboard = <Map<String, dynamic>>[];
      for (var i = 0; i < snapshot.docs.length; i++) {
        final doc = snapshot.docs[i];
        final data = doc.data() as Map<String, dynamic>;

        leaderboard.add({
          'rank': i + 1,
          'userId': doc.id,
          'name': data['name'] ?? 'Anonymous',
          'profilePicture': data['profilePicture'],
          'totalPoints': data['gamification']?['totalPoints'] ?? 0,
          'level': data['gamification']?['level'] ?? 1,
          'streak': data['gamification']?['currentStreak'] ?? 0,
        });
      }

      Logger.info('Leaderboard fetched: ${leaderboard.length} users');
      return leaderboard;
    } catch (e) {
      Logger.error('Error fetching leaderboard: $e');
      return [];
    }
  }

  /// Initialize gamification data for new user
  Future<void> initializeGamificationData(String userId) async {
    try {
      Logger.info('Initializing gamification data for user: $userId');

      final now = DateTime.now();
      final currentMonth =
          '${now.year}-${now.month.toString().padLeft(2, '0')}';

      await _firestore.collection('users').doc(userId).update({
        'gamification': {
          'totalPoints': 0,
          'level': 1,
          'currentStreak': 0,
          'longestStreak': 0,
          'achievedStreakMilestones': [],
          'streakFreezeCount': 0,
          'streakFreezeLastReset': currentMonth,
          'lastPointsEarned': 0,
          'lastPointsAction': '',
          'lastPointsTimestamp': FieldValue.serverTimestamp(),
          'levelUpTimestamp': FieldValue.serverTimestamp(),
        }
      });

      Logger.info('Gamification data initialized successfully');
    } catch (e) {
      Logger.error('Error initializing gamification data: $e');
    }
  }
}
