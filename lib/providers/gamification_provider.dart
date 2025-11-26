import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/sound_service.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';

class GamificationProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _error;
  String? _currentUserId;
  Map<String, dynamic> _userProgress = {};
  List<Map<String, dynamic>> _achievements = [];
  List<Map<String, dynamic>> _rewards = [];

  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic> get userProgress => _userProgress;
  List<Map<String, dynamic>> get achievements => _achievements;
  List<Map<String, dynamic>> get rewards => _rewards;

  /// Set current user ID
  set currentUserId(String userId) {
    _currentUserId = userId;
  }

  // Load user progress
  Future<void> loadUserProgress(String userId) async {
    try {
      _setLoading(true);
      _clearError();

      // Load user progress
      await _loadUserProgress(userId);

      // Load achievements
      await _loadAchievements(userId);

      // Load rewards
      await _loadRewards(userId);

      Logger.info('Gamification data loaded for user: $userId');
    } catch (e) {
      Logger.error('Error loading gamification data: $e');
      _setError('Failed to load gamification data');
    } finally {
      _setLoading(false);
    }
  }

  // Load user progress
  Future<void> _loadUserProgress(String userId) async {
    try {
      final snapshot =
          await _firestore.collection('user_progress').doc(userId).get();

      if (snapshot.exists) {
        final data = snapshot.data()!;
        _userProgress = {
          'level': data['level'] ?? 1,
          'totalXP': data['totalXP'] ?? 0,
          'currentXP': data['currentXP'] ?? 0,
          'nextLevelXP': data['nextLevelXP'] ?? 1000,
          'title': data['title'] ?? 'Beginner',
          'username': data['username'] ?? 'User',
          'streak': data['streak'] ?? 0,
          'rank': data['rank'] ?? 999,
          'stats': {
            'studySessions': data['studySessions'] ?? 0,
            'flashcardsReviewed': data['flashcardsReviewed'] ?? 0,
            'examsTaken': data['examsTaken'] ?? 0,
            'battlesWon': data['battlesWon'] ?? 0,
            'achievementsUnlocked': data['achievementsUnlocked'] ?? 0,
          },
        };
      } else {
        // Initialize default progress
        _userProgress = {
          'level': 1,
          'totalXP': 0,
          'currentXP': 0,
          'nextLevelXP': 1000,
          'title': 'Beginner',
          'username': 'User',
          'streak': 0,
          'rank': 999,
          'stats': {
            'studySessions': 0,
            'flashcardsReviewed': 0,
            'examsTaken': 0,
            'battlesWon': 0,
            'achievementsUnlocked': 0,
          },
        };
      }
    } catch (e) {
      Logger.error('Error loading user progress: $e');
      _userProgress = {};
    }
  }

  // Load achievements
  Future<void> _loadAchievements(String userId) async {
    try {
      final snapshot = await _firestore.collection('achievements').get();

      _achievements = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] ?? 'Unknown Achievement',
          'description': data['description'] ?? '',
          'isUnlocked': data['isUnlocked'] ?? false,
          'xpReward': data['xpReward'] ?? 0,
          'unlockedAt': data['unlockedAt'],
        };
      }).toList();
    } catch (e) {
      Logger.error('Error loading achievements: $e');
      _achievements = [];
    }
  }

  // Load rewards
  Future<void> _loadRewards(String userId) async {
    try {
      final snapshot = await _firestore.collection('rewards').get();

      _rewards = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'title': data['title'] ?? 'Unknown Reward',
          'description': data['description'] ?? '',
          'type': data['type'] ?? 'badge',
          'points': data['points'] ?? 0,
          'isRedeemed': data['isRedeemed'] ?? false,
          'redeemedDate': data['redeemedDate'],
        };
      }).toList();
    } catch (e) {
      Logger.error('Error loading rewards: $e');
      _rewards = [];
    }
  }

  // Get achievement overview
  Map<String, dynamic> getAchievementOverview() {
    final unlocked = _achievements.where((a) => a['isUnlocked']).length;
    final inProgress = _achievements.where((a) => !a['isUnlocked']).length;
    final total = _achievements.length;

    return {
      'unlocked': unlocked,
      'inProgress': inProgress,
      'locked': total - unlocked,
      'total': total,
    };
  }

  // Get rewards overview
  Map<String, dynamic> getRewardsOverview() {
    final available = _rewards.where((r) => !r['isRedeemed']).length;
    final redeemed = _rewards.where((r) => r['isRedeemed']).length;
    final total = _rewards.length;
    final points = _userProgress['totalXP'] ?? 0;

    return {
      'available': available,
      'redeemed': redeemed,
      'points': points,
      'total': total,
    };
  }

  // Get progress overview
  Map<String, dynamic> getProgressOverview() {
    final stats = _userProgress['stats'] ?? {};
    return {
      'studyTime': (stats['studySessions'] ?? 0) * 0.5, // Estimate hours
      'flashcards': stats['flashcardsReviewed'] ?? 0,
      'exams': stats['examsTaken'] ?? 0,
      'battles': stats['battlesWon'] ?? 0,
    };
  }

  // Get streak information
  Map<String, dynamic> getStreakInfo() {
    return {
      'current': _userProgress['streak'] ?? 0,
      'longest': _getLongestStreak(),
    };
  }

  // Get goals
  List<Map<String, dynamic>> getGoals() {
    return [
      {
        'title': 'Study 2 hours daily',
        'current': _getDailyStudyTime(),
        'target': 2.0,
        'unit': 'hours',
      },
      {
        'title': 'Review 50 flashcards',
        'current': _getDailyFlashcards(),
        'target': 50,
        'unit': 'cards',
      },
      {
        'title': 'Complete 3 exams',
        'current': _getWeeklyExams(),
        'target': 3,
        'unit': 'exams',
      },
    ];
  }

  // Get recent achievements
  List<Map<String, dynamic>> getRecentAchievements() {
    return _achievements
        .where((achievement) => achievement['isUnlocked'])
        .take(3)
        .toList();
  }

  // Get next steps
  List<String> getNextSteps() {
    final nextSteps = <String>[];

    if (_userProgress['streak'] == 0) {
      nextSteps.add('Start your first study streak');
    } else {
      nextSteps.add('Maintain your study streak');
    }

    nextSteps.addAll([
      'Complete your daily study goal',
      'Review pending flashcards',
      'Take the next exam in your path',
      'Join a study group session',
    ]);

    return nextSteps;
  }

  // Award XP
  Future<void> awardXP(String userId, int xp, String reason) async {
    try {
      final currentXP = _userProgress['currentXP'] ?? 0;
      final totalXP = _userProgress['totalXP'] ?? 0;
      final newCurrentXP = currentXP + xp;
      final newTotalXP = totalXP + xp;

      // Check for level up
      final currentLevel = _userProgress['level'] ?? 1;
      final nextLevelXP = _userProgress['nextLevelXP'] ?? 1000;

      if (newCurrentXP >= nextLevelXP) {
        // Level up
        final newLevel = currentLevel + 1;
        final newNextLevelXP = nextLevelXP * 1.5; // Increase XP requirement

        // Play level up sound
        await SoundService().playLevelUp();

        await _firestore.collection('user_progress').doc(userId).update({
          'level': newLevel,
          'currentXP': newCurrentXP - nextLevelXP,
          'totalXP': newTotalXP,
          'nextLevelXP': newNextLevelXP.toInt(),
          'lastUpdated': FieldValue.serverTimestamp(),
        });

        _userProgress['level'] = newLevel;
        _userProgress['currentXP'] = newCurrentXP - nextLevelXP;
        _userProgress['totalXP'] = newTotalXP;
        _userProgress['nextLevelXP'] = newNextLevelXP.toInt();

        // Send level up notification
        await NotificationIntegration.levelUp(
          userId: userId,
          newLevel: newLevel,
        );

        Logger.info('User leveled up to level $newLevel');
      } else {
        // Just add XP
        // Play XP gain sound
        await SoundService().playXpGain();

        await _firestore.collection('user_progress').doc(userId).update({
          'currentXP': newCurrentXP,
          'totalXP': newTotalXP,
          'lastUpdated': FieldValue.serverTimestamp(),
        });

        _userProgress['currentXP'] = newCurrentXP;
        _userProgress['totalXP'] = newTotalXP;
      }

      // Send XP earned notification for significant XP
      if (xp >= 50) {
        await NotificationIntegration.xpEarned(
          userId: userId,
          amount: xp,
          source: reason,
        );
      }

      // Check for XP milestones
      final milestones = [
        100,
        500,
        1000,
        2500,
        5000,
        10000,
        25000,
        50000,
        100000
      ];
      for (final milestone in milestones) {
        if (totalXP < milestone && newTotalXP >= milestone) {
          await NotificationIntegration.xpMilestone(
            userId: userId,
            totalXp: newTotalXP,
            milestone: milestone,
          );
          break;
        }
      }

      // Log XP award
      await _firestore.collection('xp_logs').add({
        'userId': userId,
        'xp': xp,
        'reason': reason,
        'timestamp': FieldValue.serverTimestamp(),
      });

      notifyListeners();
      Logger.info('Awarded $xp XP for: $reason');
    } catch (e) {
      Logger.error('Error awarding XP: $e');
    }
  }

  // Update streak
  Future<void> updateStreak(String userId, int streak) async {
    try {
      final previousStreak = _userProgress['streak'] ?? 0;

      // Play achievement sound for streak milestones
      if (streak % 7 == 0 && streak > 0) {
        // Weekly milestones
        await SoundService().playAchievementUnlock();

        // Send streak achievement notification
        await NotificationIntegration.streakAchieved(
          userId: userId,
          streakDays: streak,
          bonusXp: streak * 10, // 10 XP per day in streak
        );
      }

      // Check if streak was lost
      if (streak == 0 && previousStreak > 0) {
        await NotificationIntegration.streakLost(
          userId: userId,
          previousStreak: previousStreak,
        );
      }

      await _firestore.collection('user_progress').doc(userId).update({
        'streak': streak,
        'lastStreakUpdate': FieldValue.serverTimestamp(),
      });

      _userProgress['streak'] = streak;
      notifyListeners();

      Logger.info('Streak updated to $streak days');
    } catch (e) {
      Logger.error('Error updating streak: $e');
    }
  }

  // Redeem reward
  Future<void> redeemReward(String rewardId, String userId) async {
    try {
      final reward = _rewards.firstWhere((r) => r['id'] == rewardId);
      final points = reward['points'] ?? 0;
      final userPoints = _userProgress['totalXP'] ?? 0;

      if (userPoints >= points) {
        // Play achievement sound for reward redemption
        await SoundService().playAchievementUnlock();

        await _firestore.collection('rewards').doc(rewardId).update({
          'isRedeemed': true,
          'redeemedDate': FieldValue.serverTimestamp(),
          'redeemedBy': userId,
        });

        // Update local data
        final index = _rewards.indexWhere((r) => r['id'] == rewardId);
        if (index != -1) {
          _rewards[index]['isRedeemed'] = true;
          _rewards[index]['redeemedDate'] = DateTime.now().toString();
        }

        notifyListeners();
        Logger.info('Reward redeemed: ${reward['title']}');
      } else {
        throw Exception('Insufficient points');
      }
    } catch (e) {
      Logger.error('Error redeeming reward: $e');
      rethrow;
    }
  }

  // Helper methods - Real data from Firestore
  Future<int> _getLongestStreak() async {
    try {
      final query = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: _currentUserId)
          .orderBy('date', descending: true)
          .get();

      if (query.docs.isEmpty) return 0;

      int currentStreak = 0;
      int longestStreak = 0;
      DateTime? lastDate;

      for (final doc in query.docs) {
        final data = doc.data();
        final date = (data['date'] as Timestamp).toDate();

        if (lastDate == null) {
          currentStreak = 1;
          longestStreak = 1;
        } else {
          final daysDifference = lastDate.difference(date).inDays;
          if (daysDifference == 1) {
            currentStreak++;
            longestStreak =
                currentStreak > longestStreak ? currentStreak : longestStreak;
          } else {
            currentStreak = 1;
          }
        }
        lastDate = date;
      }

      return longestStreak;
    } catch (e) {
      Logger.error('Error getting longest streak: $e');
      return 0;
    }
  }

  Future<double> _getDailyStudyTime() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final query = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: _currentUserId)
          .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('date', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      double totalMinutes = 0;
      for (final doc in query.docs) {
        final data = doc.data();
        final duration = data['duration'] as int? ?? 0;
        totalMinutes += duration;
      }

      return totalMinutes / 60.0; // Convert to hours
    } catch (e) {
      Logger.error('Error getting daily study time: $e');
      return 0.0;
    }
  }

  Future<int> _getDailyFlashcards() async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final query = await _firestore
          .collection('flashcard_reviews')
          .where('userId', isEqualTo: _currentUserId)
          .where('reviewedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .where('reviewedAt', isLessThan: Timestamp.fromDate(endOfDay))
          .get();

      return query.docs.length;
    } catch (e) {
      Logger.error('Error getting daily flashcards: $e');
      return 0;
    }
  }

  Future<int> _getWeeklyExams() async {
    try {
      final now = DateTime.now();
      final weekAgo = now.subtract(const Duration(days: 7));

      final query = await _firestore
          .collection('exams')
          .where('userId', isEqualTo: _currentUserId)
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .get();

      return query.docs.length;
    } catch (e) {
      Logger.error('Error getting weekly exams: $e');
      return 0;
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}
