import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/achievement.dart';
import '../utils/logger.dart';

class AchievementSystemService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Achievement templates
  static const List<Map<String, dynamic>> _achievementTemplates = [
    {
      'id': 'study_streak_7',
      'title': 'Week Warrior',
      'description': 'Study for 7 consecutive days',
      'icon': 'study_streak',
      'category': 'study',
      'targetValue': 7,
      'unit': 'days',
      'xpReward': 100,
    },
    {
      'id': 'study_streak_30',
      'title': 'Monthly Master',
      'description': 'Study for 30 consecutive days',
      'icon': 'study_streak',
      'category': 'study',
      'targetValue': 30,
      'unit': 'days',
      'xpReward': 500,
    },
    {
      'id': 'flashcard_master_100',
      'title': 'Flashcard Master',
      'description': 'Create 100 flashcards',
      'icon': 'flashcard_master',
      'category': 'study',
      'targetValue': 100,
      'unit': 'cards',
      'xpReward': 200,
    },
    {
      'id': 'battle_champion_10',
      'title': 'Battle Champion',
      'description': 'Win 10 battles',
      'icon': 'battle_champion',
      'category': 'battle',
      'targetValue': 10,
      'unit': 'wins',
      'xpReward': 300,
    },
    {
      'id': 'exam_expert_5',
      'title': 'Exam Expert',
      'description': 'Complete 5 exams with 90%+ score',
      'icon': 'exam_expert',
      'category': 'exam',
      'targetValue': 5,
      'unit': 'exams',
      'xpReward': 400,
    },
    {
      'id': 'time_master_100',
      'title': 'Time Master',
      'description': 'Study for 100 hours total',
      'icon': 'time_master',
      'category': 'study',
      'targetValue': 100,
      'unit': 'hours',
      'xpReward': 600,
    },
    {
      'id': 'subject_expert_3',
      'title': 'Subject Expert',
      'description': 'Master 3 different subjects',
      'icon': 'subject_expert',
      'category': 'study',
      'targetValue': 3,
      'unit': 'subjects',
      'xpReward': 350,
    },
    {
      'id': 'social_learner_5',
      'title': 'Social Learner',
      'description': 'Join 5 study groups',
      'icon': 'social_learner',
      'category': 'social',
      'targetValue': 5,
      'unit': 'groups',
      'xpReward': 150,
    },
    {
      'id': 'ai_tutor_fan_50',
      'title': 'AI Tutor Fan',
      'description': 'Have 50 conversations with AI tutor',
      'icon': 'ai_tutor_fan',
      'category': 'ai',
      'targetValue': 50,
      'unit': 'conversations',
      'xpReward': 250,
    },
    {
      'id': 'document_processor_10',
      'title': 'Document Processor',
      'description': 'Process 10 documents',
      'icon': 'document_processor',
      'category': 'study',
      'targetValue': 10,
      'unit': 'documents',
      'xpReward': 200,
    },
    {
      'id': 'milestone_level_10',
      'title': 'Level 10 Master',
      'description': 'Reach level 10',
      'icon': 'milestone',
      'category': 'milestone',
      'targetValue': 10,
      'unit': 'level',
      'xpReward': 1000,
    },
    {
      'id': 'milestone_xp_10000',
      'title': 'XP Collector',
      'description': 'Earn 10,000 XP',
      'icon': 'milestone',
      'category': 'milestone',
      'targetValue': 10000,
      'unit': 'XP',
      'xpReward': 500,
    },
  ];

  // Initialize achievements for a user
  Future<void> initializeUserAchievements(String userId) async {
    try {
      final userAchievementsRef = _firestore
          .collection('user_achievements')
          .where('userId', isEqualTo: userId);

      final existingAchievements = await userAchievementsRef.get();

      if (existingAchievements.docs.isEmpty) {
        // Create all achievement templates for the user
        final batch = _firestore.batch();

        for (final template in _achievementTemplates) {
          final now = DateTime.now();
          final achievement = Achievement(
            id: '${template['id']}_$userId',
            title: template['title'],
            description: template['description'],
            category: template['category'],
            difficulty: 1,
            targetValue: template['targetValue'],
            icon: template['icon'],
            xpReward: template['xpReward'],
            isEarned: false,
            earnedAt: null,
            progress: 0,
            createdAt: now,
            updatedAt: now,
          );

          final docRef = _firestore.collection('user_achievements').doc();
          batch.set(docRef, achievement.toFirestore());
        }

        await batch.commit();
        Logger.info('Initialized achievements for user: $userId');
      }
    } catch (e) {
      Logger.error('Error initializing user achievements: $e');
      rethrow;
    }
  }

  // Get all achievements for a user
  Future<List<Achievement>> getUserAchievements(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('user_achievements')
          .where('userId', isEqualTo: userId)
          .get();

      return snapshot.docs
          .map((doc) => Achievement.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting user achievements: $e');
      return [];
    }
  }

  // Update achievement progress
  Future<List<Achievement>> updateAchievementProgress({
    required String userId,
    required String achievementType,
    required int increment,
  }) async {
    try {
      final achievements = await getUserAchievements(userId);
      final updatedAchievements = <Achievement>[];
      final newlyEarnedAchievements = <Achievement>[];

      for (final achievement in achievements) {
        if (_shouldUpdateAchievement(achievement, achievementType)) {
          final newValue = achievement.progress + increment;
          final isNewlyEarned =
              !achievement.isEarned && newValue >= achievement.targetValue;

          final updatedAchievement = achievement.copyWith(
            progress: newValue,
            isEarned: newValue >= achievement.targetValue,
            earnedAt: isNewlyEarned ? DateTime.now() : achievement.earnedAt,
          );

          // Update in Firestore
          await _firestore
              .collection('user_achievements')
              .doc(achievement.id)
              .update(updatedAchievement.toFirestore());

          updatedAchievements.add(updatedAchievement);

          if (isNewlyEarned) {
            newlyEarnedAchievements.add(updatedAchievement);
            await _awardXP(userId, achievement.xpReward);
            Logger.info(
                'Achievement earned: ${achievement.title} by user: $userId');
          }
        } else {
          updatedAchievements.add(achievement);
        }
      }

      return newlyEarnedAchievements;
    } catch (e) {
      Logger.error('Error updating achievement progress: $e');
      return [];
    }
  }

  // Check if achievement should be updated based on type
  bool _shouldUpdateAchievement(
      Achievement achievement, String achievementType) {
    switch (achievementType) {
      case 'study_streak':
        return achievement.id.contains('study_streak');
      case 'flashcard_created':
        return achievement.id.contains('flashcard_master');
      case 'battle_won':
        return achievement.id.contains('battle_champion');
      case 'exam_completed':
        return achievement.id.contains('exam_expert');
      case 'study_time':
        return achievement.id.contains('time_master');
      case 'subject_mastered':
        return achievement.id.contains('subject_expert');
      case 'group_joined':
        return achievement.id.contains('social_learner');
      case 'ai_conversation':
        return achievement.id.contains('ai_tutor_fan');
      case 'document_processed':
        return achievement.id.contains('document_processor');
      case 'level_up':
        return achievement.id.contains('milestone_level');
      case 'xp_earned':
        return achievement.id.contains('milestone_xp');
      default:
        return false;
    }
  }

  // Award XP to user
  Future<void> _awardXP(String userId, int xpAmount) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'totalXP': FieldValue.increment(xpAmount),
        'lastXPUpdate': FieldValue.serverTimestamp(),
      });

      Logger.info('Awarded $xpAmount XP to user: $userId');
    } catch (e) {
      Logger.error('Error awarding XP: $e');
    }
  }

  // Get achievement statistics
  Future<Map<String, dynamic>> getAchievementStats(String userId) async {
    try {
      final achievements = await getUserAchievements(userId);

      final totalAchievements = achievements.length;
      final earnedAchievements = achievements.where((a) => a.isEarned).length;
      final totalXP = achievements
          .where((a) => a.isEarned)
          .fold(0, (acc, a) => acc + a.xpReward);

      final categoryStats = <String, Map<String, int>>{};
      for (final achievement in achievements) {
        if (!categoryStats.containsKey(achievement.category)) {
          categoryStats[achievement.category] = {'total': 0, 'earned': 0};
        }
        categoryStats[achievement.category]!['total'] =
            categoryStats[achievement.category]!['total']! + 1;
        if (achievement.isEarned) {
          categoryStats[achievement.category]!['earned'] =
              categoryStats[achievement.category]!['earned']! + 1;
        }
      }

      return {
        'totalAchievements': totalAchievements,
        'earnedAchievements': earnedAchievements,
        'completionRate': totalAchievements > 0
            ? (earnedAchievements / totalAchievements * 100).round()
            : 0,
        'totalXP': totalXP,
        'categoryStats': categoryStats,
      };
    } catch (e) {
      Logger.error('Error getting achievement stats: $e');
      return {};
    }
  }

  // Get recent achievements
  Future<List<Achievement>> getRecentAchievements(String userId,
      {int limit = 5}) async {
    try {
      final snapshot = await _firestore
          .collection('user_achievements')
          .where('userId', isEqualTo: userId)
          .where('isEarned', isEqualTo: true)
          .orderBy('earnedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => Achievement.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting recent achievements: $e');
      return [];
    }
  }

  // Get achievements by category
  Future<List<Achievement>> getAchievementsByCategory(
      String userId, String category) async {
    try {
      final snapshot = await _firestore
          .collection('user_achievements')
          .where('userId', isEqualTo: userId)
          .where('category', isEqualTo: category)
          .get();

      return snapshot.docs
          .map((doc) => Achievement.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting achievements by category: $e');
      return [];
    }
  }

  // Get achievement progress for specific achievement
  Future<Achievement?> getAchievementProgress(
      String userId, String achievementId) async {
    try {
      final doc = await _firestore
          .collection('user_achievements')
          .doc('${achievementId}_$userId')
          .get();

      if (doc.exists) {
        return Achievement.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      Logger.error('Error getting achievement progress: $e');
      return null;
    }
  }

  // Reset achievement progress (for testing)
  Future<void> resetAchievementProgress(
      String userId, String achievementId) async {
    try {
      await _firestore
          .collection('user_achievements')
          .doc('${achievementId}_$userId')
          .update({
        'progress': 0,
        'isEarned': false,
        'earnedAt': null,
      });

      Logger.info(
          'Reset achievement progress: $achievementId for user: $userId');
    } catch (e) {
      Logger.error('Error resetting achievement progress: $e');
    }
  }

  // Get leaderboard for achievements
  Future<List<Map<String, dynamic>>> getAchievementLeaderboard(
      {int limit = 10}) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .orderBy('totalXP', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'userId': doc.id,
          'displayName': data['displayName'] ?? 'Anonymous',
          'totalXP': data['totalXP'] ?? 0,
          'profilePhotoUrl': data['profilePhotoUrl'],
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting achievement leaderboard: $e');
      return [];
    }
  }
}
