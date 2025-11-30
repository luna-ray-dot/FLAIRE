import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/enhanced_battle.dart';
import 'app_sound_notification_service.dart';

class XPService {
  factory XPService() => _instance;
  XPService._internal();

  static final XPService _instance = XPService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // XP Constants
  static const int participationXp = 20;
  static const int correctAnswerXp = 5;
  static const int completionBonusXp = 30;

  // Rank Bonuses
  static const int firstPlaceXp = 100;
  static const int secondPlaceXp = 75;
  static const int thirdPlaceXp = 50;
  static const int otherPlaceXp = 25;

  // Performance Bonuses
  static const int perfectScoreXp = 50;
  static const int highScoreXp = 30;
  static const int goodScoreXp = 15;

  // Speed Bonuses
  static const int quickAnswerXp = 2;
  static const int firstToAnswerXp = 5;
  static const int consistentSpeedXp = 10;

  // Streak Bonuses
  static const int threeStreakXp = 10;
  static const int fiveStreakXp = 25;
  static const int tenStreakXp = 50;
  static const int perfectStreakXp = 100;

  Future<XPResult> calculateXP({
    required BattleParticipant participant,
    required EnhancedBattle battle,
    required int rank,
    required List<BattleParticipant> allParticipants,
  }) async {
    final xpBreakdown = <String, int>{};
    int totalXP = 0;

    // Base XP
    xpBreakdown['participation'] = participationXp;
    totalXP += participationXp;

    // Correct answers XP
    final correctAnswers =
        participant.answers.where((answer) => answer.isNotEmpty).length;
    final correctXP = correctAnswers * correctAnswerXp;
    xpBreakdown['correctAnswers'] = correctXP;
    totalXP += correctXP;

    // Completion bonus
    xpBreakdown['completion'] = completionBonusXp;
    totalXP += completionBonusXp;

    // Rank bonus
    final rankXP = _calculateRankXP(rank);
    xpBreakdown['rank'] = rankXP;
    totalXP += rankXP;

    // Performance bonus
    final percentage = (participant.score / (battle.questionCount * 10)) * 100;
    final performanceXP = _calculatePerformanceXP(percentage);
    if (performanceXP > 0) {
      xpBreakdown['performance'] = performanceXP;
      totalXP += performanceXP;
    }

    // Speed bonuses
    final speedXP = _calculateSpeedXP(participant, battle);
    if (speedXP > 0) {
      xpBreakdown['speed'] = speedXP;
      totalXP += speedXP;
    }

    // Streak bonuses
    final streakXP = _calculateStreakXP(participant, battle);
    if (streakXP > 0) {
      xpBreakdown['streak'] = streakXP;
      totalXP += streakXP;
    }

    // Improvement bonus
    final improvementXP =
        await _calculateImprovementXP(participant.userId, rank);
    if (improvementXP > 0) {
      xpBreakdown['improvement'] = improvementXP;
      totalXP += improvementXP;
    }

    return XPResult(
      totalXP: totalXP,
      breakdown: xpBreakdown,
      levelUp: await _checkLevelUp(participant.userId, totalXP),
    );
  }

  int _calculateRankXP(int rank) {
    switch (rank) {
      case 1:
        return firstPlaceXp;
      case 2:
        return secondPlaceXp;
      case 3:
        return thirdPlaceXp;
      default:
        return otherPlaceXp;
    }
  }

  int _calculatePerformanceXP(double percentage) {
    if (percentage == 100) return perfectScoreXp;
    if (percentage >= 90) return highScoreXp;
    if (percentage >= 80) return goodScoreXp;
    return 0;
  }

  int _calculateSpeedXP(BattleParticipant participant, EnhancedBattle battle) {
    int speedXP = 0;

    // Quick answers (under 10 seconds)
    final quickAnswers =
        participant.answerTimes.where((time) => time < 10).length;
    speedXP += quickAnswers * quickAnswerXp;

    // First to answer bonus (would need to track this in battle data)
    // For now, we'll estimate based on quick answers
    final firstAnswers = (quickAnswers * 0.3).round();
    speedXP += firstAnswers * firstToAnswerXp;

    // Consistent speed bonus
    if (participant.answerTimes.isNotEmpty) {
      final avgTime = participant.answerTimes.reduce((a, b) => a + b) /
          participant.answerTimes.length;
      final variance = participant.answerTimes
              .map((time) => pow(time - avgTime, 2))
              .reduce((a, b) => a + b) /
          participant.answerTimes.length;
      if (variance < 25) {
        // Low variance = consistent speed
        speedXP += consistentSpeedXp;
      }
    }

    return speedXP;
  }

  int _calculateStreakXP(BattleParticipant participant, EnhancedBattle battle) {
    int streakXP = 0;
    int currentStreak = 0;
    int maxStreak = 0;

    // Calculate longest streak of correct answers
    for (int i = 0; i < participant.answers.length; i++) {
      if (i < battle.questions.length) {
        final isCorrect =
            participant.answers[i] == battle.questions[i].correctAnswer;
        if (isCorrect) {
          currentStreak++;
          maxStreak = max(maxStreak, currentStreak);
        } else {
          currentStreak = 0;
        }
      }
    }

    // Award streak bonuses
    if (maxStreak >= 10) {
      streakXP += tenStreakXp;
    } else if (maxStreak >= 5) {
      streakXP += fiveStreakXp;
    } else if (maxStreak >= 3) {
      streakXP += threeStreakXp;
    }

    // Perfect streak bonus
    if (maxStreak == battle.questionCount && battle.questionCount > 0) {
      streakXP += perfectStreakXp;
    }

    return streakXP;
  }

  Future<int> _calculateImprovementXP(String userId, int currentRank) async {
    try {
      // Get user's last battle rank
      final lastBattle = await _firestore
          .collection('users')
          .doc(userId)
          .collection('battle_history')
          .orderBy('completedAt', descending: true)
          .limit(1)
          .get();

      if (lastBattle.docs.isEmpty) return 0;

      final lastRank = lastBattle.docs.first.data()['rank'] as int?;
      if (lastRank == null) return 0;

      final improvement = lastRank - currentRank; // Positive = improved
      if (improvement > 0) {
        return improvement * 10; // 10 XP per rank improved
      }

      return 0;
    } catch (e) {
      return 0;
    }
  }

  Future<bool> _checkLevelUp(String userId, int xpEarned) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return false;

      final currentXP = userDoc.data()?['totalXP'] ?? 0;
      final newTotalXP = currentXP + xpEarned;

      final currentLevel = _calculateLevel(currentXP);
      final newLevel = _calculateLevel(newTotalXP);

      return newLevel > currentLevel;
    } catch (e) {
      return false;
    }
  }

  int _calculateLevel(int totalXP) {
    // Level formula: level = sqrt(totalXP / 50) + 1
    return (sqrt(totalXP / 50) + 1).floor();
  }

  int _getXPForLevel(int level) {
    // Reverse calculation: totalXP = (level - 1)^2 * 50
    return pow(level - 1, 2).toInt() * 50;
  }

  Future<void> awardXP(String userId, XPResult xpResult) async {
    try {
      final userRef = _firestore.collection('users').doc(userId);

      await _firestore.runTransaction((transaction) async {
        final userDoc = await transaction.get(userRef);
        if (!userDoc.exists) return;

        final currentXP = userDoc.data()?['totalXP'] ?? 0;
        final newTotalXP = currentXP + xpResult.totalXP;
        final newLevel = _calculateLevel(newTotalXP);
        final currentLevel = _calculateLevel(currentXP);

        transaction.update(userRef, {
          'totalXP': newTotalXP,
          'level': newLevel,
          'lastXPUpdate': DateTime.now(),
        });

        // Record XP history
        final xpHistoryRef = _firestore
            .collection('users')
            .doc(userId)
            .collection('xp_history')
            .doc();

        transaction.set(xpHistoryRef, {
          'xpEarned': xpResult.totalXP,
          'breakdown': xpResult.breakdown,
          'levelUp': xpResult.levelUp,
          'oldLevel': currentLevel,
          'newLevel': newLevel,
          'earnedAt': DateTime.now(),
        });

        // Record level up if applicable
        if (xpResult.levelUp) {
          final levelUpRef = _firestore
              .collection('users')
              .doc(userId)
              .collection('level_ups')
              .doc();

          transaction.set(levelUpRef, {
            'level': newLevel,
            'totalXP': newTotalXP,
            'achievedAt': DateTime.now(),
          });
        }
      });
    } catch (e) {
      // Handle error
    }
  }

  Future<Map<String, dynamic>> getUserXPInfo(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) return {};

      final totalXP = userDoc.data()?['totalXP'] ?? 0;
      final level = _calculateLevel(totalXP);
      final nextLevelXP = _getXPForLevel(level + 1);
      final currentLevelXP = _getXPForLevel(level);
      final progressXP = totalXP - currentLevelXP;
      final requiredXP = nextLevelXP - currentLevelXP;
      final progressPercentage =
          requiredXP > 0 ? (progressXP / requiredXP) * 100 : 100.0;

      return {
        'totalXP': totalXP,
        'level': level,
        'nextLevelXP': nextLevelXP,
        'currentLevelXP': currentLevelXP,
        'progressXP': progressXP,
        'requiredXP': requiredXP,
        'progressPercentage': progressPercentage,
      };
    } catch (e) {
      return {};
    }
  }

  Future<List<Map<String, dynamic>>> getXPHistory(String userId,
      {int limit = 20}) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('xp_history')
          .orderBy('earnedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getLevelUps(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('level_ups')
          .orderBy('achievedAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      return [];
    }
  }

  // Achievement system
  Future<List<Achievement>> checkAchievements(
      String userId, XPResult xpResult) async {
    final achievements = <Achievement>[];

    // Check for various achievements
    if (xpResult.breakdown['performance'] == perfectScoreXp) {
      achievements.add(const Achievement(
        id: 'perfect_score',
        name: 'Perfect Score',
        description: 'Achieve 100% accuracy in a battle',
        xpReward: 25,
        icon: '🎯',
      ));
    }

    if (xpResult.breakdown['streak'] != null &&
        xpResult.breakdown['streak']! >= tenStreakXp) {
      achievements.add(const Achievement(
        id: 'streak_master',
        name: 'Streak Master',
        description: 'Answer 10 questions correctly in a row',
        xpReward: 20,
        icon: '🔥',
      ));
    }

    if (xpResult.breakdown['rank'] == firstPlaceXp) {
      achievements.add(const Achievement(
        id: 'first_place',
        name: 'Champion',
        description: 'Win a battle',
        xpReward: 15,
        icon: '🏆',
      ));
    }

    return achievements;
  }

  Future<void> awardAchievement(String userId, Achievement achievement) async {
    try {
      final achievementRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('achievements')
          .doc(achievement.id);

      await achievementRef.set({
        'id': achievement.id,
        'name': achievement.name,
        'description': achievement.description,
        'xpReward': achievement.xpReward,
        'icon': achievement.icon,
        'earnedAt': DateTime.now(),
      });

      // 🔊 Play achievement sound
      await AppSoundNotificationService.instance.onAchievementUnlocked(
        userId: userId,
        achievementName: achievement.name,
      );

      // Award bonus XP for achievement
      await awardXP(
          userId,
          XPResult(
            totalXP: achievement.xpReward,
            breakdown: {'achievement': achievement.xpReward},
            levelUp: false,
          ));
    } catch (e) {
      // Handle error
    }
  }
}

class XPResult {
  const XPResult({
    required this.totalXP,
    required this.breakdown,
    required this.levelUp,
  });
  final int totalXP;
  final Map<String, int> breakdown;
  final bool levelUp;
}

class Achievement {
  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.xpReward,
    required this.icon,
  });
  final String id;
  final String name;
  final String description;
  final int xpReward;
  final String icon;
}
