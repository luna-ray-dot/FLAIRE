import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/battle_statistics.dart';
import '../models/enhanced_battle.dart' as eb;

/// Service for fetching and calculating battle statistics
class BattleStatisticsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get comprehensive battle statistics for a user
  Future<BattleStatistics> getBattleStatistics(String userId) async {
    try {
      final battlesSnapshot = await _firestore
          .collection('battles')
          .where('participantIds', arrayContains: userId)
          .where('status', isEqualTo: 'completed')
          .get();

      if (battlesSnapshot.docs.isEmpty) {
        return _getEmptyStatistics();
      }

      final battles = battlesSnapshot.docs.map((doc) {
        final data = doc.data();
        return eb.EnhancedBattle.fromMap(data);
      }).toList();

      int wins = 0, losses = 0, draws = 0;
      double totalScore = 0, totalAccuracy = 0;
      double totalXP = 0;
      int perfectGames = 0, comebackWins = 0;
      Map<String, List<eb.EnhancedBattle>> subjectBattles = {};

      for (final battle in battles) {
        if (battle.results == null || battle.results!.participants.isEmpty) {
          continue;
        }

        final myResult = battle.results!.participants.firstWhere(
          (r) => r.userId == userId,
          orElse: () => battle.results!.participants.first,
        );

        final opponentResult = battle.results!.participants.firstWhere(
          (r) => r.userId != userId,
          orElse: () => battle.results!.participants.last,
        );

        if (myResult.score > opponentResult.score) {
          wins++;
          if (myResult.score > opponentResult.score) {
            comebackWins++;
          }
        } else if (myResult.score < opponentResult.score) {
          losses++;
        } else {
          draws++;
        }

        totalScore += myResult.score.toDouble();
        totalAccuracy += myResult.percentage;
        totalXP += myResult.xpEarned.toDouble();

        if (myResult.percentage >= 100.0) {
          perfectGames++;
        }

        subjectBattles.putIfAbsent(battle.subject, () => []).add(battle);
      }

      final totalBattles = battles.length;
      final winRate = totalBattles > 0 ? (wins / totalBattles * 100) : 0.0;
      final averageScore = totalBattles > 0 ? totalScore / totalBattles : 0.0;
      final averageAccuracy =
          totalBattles > 0 ? totalAccuracy / totalBattles : 0.0;
      final averageXP = totalBattles > 0 ? totalXP / totalBattles : 0.0;

      final streaks = _calculateStreaks(battles, userId);
      final subjectStats = _calculateSubjectStats(subjectBattles, userId);

      String? bestSubject;
      String? worstSubject;
      double bestWinRate = 0;
      double worstWinRate = 100;

      for (final stat in subjectStats) {
        if (stat.winRate > bestWinRate) {
          bestWinRate = stat.winRate;
          bestSubject = stat.subject;
        }
        if (stat.winRate < worstWinRate && stat.totalBattles >= 3) {
          worstWinRate = stat.winRate;
          worstSubject = stat.subject;
        }
      }

      return BattleStatistics(
        totalBattles: totalBattles,
        wins: wins,
        losses: losses,
        draws: draws,
        winRate: winRate,
        averageScore: averageScore,
        averageAccuracy: averageAccuracy,
        currentStreak: streaks['current'] ?? 0,
        longestStreak: streaks['longest'] ?? 0,
        perfectGames: perfectGames,
        comebackWins: comebackWins,
        bestSubject: bestSubject,
        worstSubject: worstSubject,
        subjectStats: subjectStats,
        averageResponseTime: 0.0,
        totalXPEarned: totalXP.toInt(),
        averageXPPerBattle: averageXP,
        lastBattleDate: battles.isNotEmpty
            ? battles
                .map((b) => b.completedAt)
                .whereType<DateTime>()
                .reduce((a, b) => a.isAfter(b) ? a : b)
            : null,
      );
    } catch (e) {
      debugPrint('Error getting battle statistics: $e');
      rethrow;
    }
  }

  /// Get battle history for a user
  Future<List<BattleHistoryItem>> getBattleHistory(
    String userId, {
    int limit = 20,
    String? subject,
    BattleResult? result,
  }) async {
    try {
      var query = _firestore
          .collection('battles')
          .where('participantIds', arrayContains: userId)
          .where('status', isEqualTo: 'completed')
          .orderBy('completedAt', descending: true)
          .limit(limit);

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();
      final history = <BattleHistoryItem>[];

      for (final doc in snapshot.docs) {
        final battle = eb.EnhancedBattle.fromMap(doc.data());

        if (battle.results == null || battle.results!.participants.isEmpty) {
          continue;
        }

        final myResult = battle.results!.participants.firstWhere(
          (r) => r.userId == userId,
          orElse: () => battle.results!.participants.first,
        );

        final opponentResult = battle.results!.participants.firstWhere(
          (r) => r.userId != userId,
          orElse: () => battle.results!.participants.last,
        );

        final battleResult = myResult.score > opponentResult.score
            ? BattleResult.win
            : myResult.score < opponentResult.score
                ? BattleResult.loss
                : BattleResult.draw;

        if (result != null && battleResult != result) {
          continue;
        }

        history.add(BattleHistoryItem(
          battleId: doc.id,
          opponentId: opponentResult.userId,
          opponentName: opponentResult.username,
          opponentPhotoURL: null,
          result: battleResult,
          myScore: myResult.score,
          opponentScore: opponentResult.score,
          subject: battle.subject,
          difficulty: battle.difficulty.toString().split('.').last,
          completedAt: battle.completedAt!,
          questionsCorrect: myResult.correctAnswers,
          totalQuestions: battle.questions.length,
          accuracy: myResult.percentage,
          xpEarned: myResult.xpEarned,
          averageResponseTime: 0.0,
          wasPerfectGame: myResult.percentage >= 100.0,
        ));
      }

      return history;
    } catch (e) {
      debugPrint('Error getting battle history: $e');
      rethrow;
    }
  }

  /// Get statistics by subject
  Future<List<SubjectStatistics>> getSubjectStatistics(String userId) async {
    try {
      final battlesSnapshot = await _firestore
          .collection('battles')
          .where('participantIds', arrayContains: userId)
          .where('status', isEqualTo: 'completed')
          .get();

      if (battlesSnapshot.docs.isEmpty) {
        return [];
      }

      final battles = battlesSnapshot.docs.map((doc) {
        final data = doc.data();
        return eb.EnhancedBattle.fromMap(data);
      }).toList();

      Map<String, List<eb.EnhancedBattle>> subjectBattles = {};
      for (final battle in battles) {
        subjectBattles.putIfAbsent(battle.subject, () => []).add(battle);
      }

      return _calculateSubjectStats(subjectBattles, userId);
    } catch (e) {
      debugPrint('Error getting subject statistics: $e');
      rethrow;
    }
  }

  /// Get performance trends over time
  Future<List<PerformanceTrend>> getPerformanceTrends(
    String userId, {
    int days = 30,
  }) async {
    try {
      final startDate = DateTime.now().subtract(Duration(days: days));

      final battlesSnapshot = await _firestore
          .collection('battles')
          .where('participantIds', arrayContains: userId)
          .where('status', isEqualTo: 'completed')
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .orderBy('completedAt')
          .get();

      if (battlesSnapshot.docs.isEmpty) {
        return [];
      }

      final battles = battlesSnapshot.docs.map((doc) {
        final data = doc.data();
        return eb.EnhancedBattle.fromMap(data);
      }).toList();

      Map<DateTime, List<eb.EnhancedBattle>> battlesByDate = {};
      for (final battle in battles) {
        final date = DateTime(
          battle.completedAt!.year,
          battle.completedAt!.month,
          battle.completedAt!.day,
        );
        battlesByDate.putIfAbsent(date, () => []).add(battle);
      }

      final trends = <PerformanceTrend>[];
      for (final entry in battlesByDate.entries) {
        final dayBattles = entry.value;
        int wins = 0;
        double totalAccuracy = 0;
        double totalScore = 0;

        for (final battle in dayBattles) {
          if (battle.results == null || battle.results!.participants.isEmpty) {
            continue;
          }

          final myResult = battle.results!.participants.firstWhere(
            (r) => r.userId == userId,
            orElse: () => battle.results!.participants.first,
          );

          final opponentResult = battle.results!.participants.firstWhere(
            (r) => r.userId != userId,
            orElse: () => battle.results!.participants.last,
          );

          if (myResult.score > opponentResult.score) {
            wins++;
          }

          totalAccuracy += myResult.percentage;
          totalScore += myResult.score.toDouble();
        }

        final battlesCount = dayBattles.length;
        trends.add(PerformanceTrend(
          date: entry.key,
          winRate: battlesCount > 0 ? (wins / battlesCount * 100) : 0.0,
          accuracy: battlesCount > 0 ? totalAccuracy / battlesCount : 0.0,
          averageScore: battlesCount > 0 ? totalScore / battlesCount : 0.0,
          battlesPlayed: battlesCount,
        ));
      }

      return trends;
    } catch (e) {
      debugPrint('Error getting performance trends: $e');
      rethrow;
    }
  }

  /// Get achievements for a user
  Future<List<BattleAchievement>> getAchievements(String userId) async {
    try {
      final stats = await getBattleStatistics(userId);

      return [
        BattleAchievement(
          id: 'first_victory',
          name: 'First Victory',
          description: 'Win your first battle',
          icon: '🥇',
          rarity: AchievementRarity.common,
          isUnlocked: stats.wins >= 1,
          progress: stats.wins,
          target: 1,
          unlockedAt: stats.wins >= 1 ? DateTime.now() : null,
        ),
        BattleAchievement(
          id: 'battle_veteran',
          name: 'Battle Veteran',
          description: 'Complete 50 battles',
          icon: '🎖️',
          rarity: AchievementRarity.uncommon,
          isUnlocked: stats.totalBattles >= 50,
          progress: stats.totalBattles,
          target: 50,
          unlockedAt: stats.totalBattles >= 50 ? DateTime.now() : null,
        ),
        BattleAchievement(
          id: 'battle_master',
          name: 'Battle Master',
          description: 'Complete 100 battles',
          icon: '👑',
          rarity: AchievementRarity.rare,
          isUnlocked: stats.totalBattles >= 100,
          progress: stats.totalBattles,
          target: 100,
          unlockedAt: stats.totalBattles >= 100 ? DateTime.now() : null,
        ),
        BattleAchievement(
          id: 'perfect_game',
          name: 'Perfect Game',
          description: 'Achieve 100% accuracy in a battle',
          icon: '💯',
          rarity: AchievementRarity.rare,
          isUnlocked: stats.perfectGames >= 1,
          progress: stats.perfectGames,
          target: 1,
          unlockedAt: stats.perfectGames >= 1 ? DateTime.now() : null,
        ),
        BattleAchievement(
          id: 'hot_streak',
          name: 'Hot Streak',
          description: 'Win 5 battles in a row',
          icon: '🔥',
          rarity: AchievementRarity.uncommon,
          isUnlocked: stats.longestStreak >= 5,
          progress: stats.longestStreak,
          target: 5,
          unlockedAt: stats.longestStreak >= 5 ? DateTime.now() : null,
        ),
        BattleAchievement(
          id: 'unstoppable',
          name: 'Unstoppable',
          description: 'Win 10 battles in a row',
          icon: '⚡',
          rarity: AchievementRarity.epic,
          isUnlocked: stats.longestStreak >= 10,
          progress: stats.longestStreak,
          target: 10,
          unlockedAt: stats.longestStreak >= 10 ? DateTime.now() : null,
        ),
        BattleAchievement(
          id: 'comeback_king',
          name: 'Comeback King',
          description: 'Win after being behind',
          icon: '💪',
          rarity: AchievementRarity.uncommon,
          isUnlocked: stats.comebackWins >= 1,
          progress: stats.comebackWins,
          target: 1,
          unlockedAt: stats.comebackWins >= 1 ? DateTime.now() : null,
        ),
        BattleAchievement(
          id: 'legend',
          name: 'Legend',
          description: 'Reach Legendary tier',
          icon: '🏆',
          rarity: AchievementRarity.legendary,
          isUnlocked: stats.performanceTier == 'Legendary',
          progress: stats.performanceRating.toInt(),
          target: 90,
          unlockedAt:
              stats.performanceTier == 'Legendary' ? DateTime.now() : null,
        ),
        BattleAchievement(
          id: 'xp_master',
          name: 'XP Master',
          description: 'Maintain 80%+ win rate over 20 battles',
          icon: '💎',
          rarity: AchievementRarity.epic,
          isUnlocked: stats.totalBattles >= 20 && stats.winRate >= 80,
          progress: stats.totalBattles >= 20 ? stats.winRate.toInt() : 0,
          target: 80,
          unlockedAt: stats.totalBattles >= 20 && stats.winRate >= 80
              ? DateTime.now()
              : null,
        ),
      ];
    } catch (e) {
      debugPrint('Error getting achievements: $e');
      rethrow;
    }
  }

  Map<String, int> _calculateStreaks(
    List<eb.EnhancedBattle> battles,
    String userId,
  ) {
    if (battles.isEmpty) return {'current': 0, 'longest': 0};

    battles.sort((a, b) => a.completedAt!.compareTo(b.completedAt!));

    int currentStreak = 0;
    int longestStreak = 0;
    bool lastWasWin = false;

    for (final battle in battles) {
      if (battle.results == null || battle.results!.participants.isEmpty) {
        continue;
      }

      final myResult = battle.results!.participants.firstWhere(
        (r) => r.userId == userId,
        orElse: () => battle.results!.participants.first,
      );

      final opponentResult = battle.results!.participants.firstWhere(
        (r) => r.userId != userId,
        orElse: () => battle.results!.participants.last,
      );

      final isWin = myResult.score > opponentResult.score;

      if (isWin) {
        currentStreak = lastWasWin ? currentStreak + 1 : 1;
        longestStreak =
            currentStreak > longestStreak ? currentStreak : longestStreak;
        lastWasWin = true;
      } else {
        currentStreak = 0;
        lastWasWin = false;
      }
    }

    return {'current': currentStreak, 'longest': longestStreak};
  }

  List<SubjectStatistics> _calculateSubjectStats(
    Map<String, List<eb.EnhancedBattle>> subjectBattles,
    String userId,
  ) {
    final stats = <SubjectStatistics>[];

    for (final entry in subjectBattles.entries) {
      final subject = entry.key;
      final battles = entry.value;

      int wins = 0, losses = 0, draws = 0;
      double totalScore = 0, totalAccuracy = 0;
      int bestScore = 0, worstScore = 9999;
      DateTime? lastPlayed;

      for (final battle in battles) {
        if (battle.results == null || battle.results!.participants.isEmpty) {
          continue;
        }

        final myResult = battle.results!.participants.firstWhere(
          (r) => r.userId == userId,
          orElse: () => battle.results!.participants.first,
        );

        final opponentResult = battle.results!.participants.firstWhere(
          (r) => r.userId != userId,
          orElse: () => battle.results!.participants.last,
        );

        if (myResult.score > opponentResult.score) {
          wins++;
        } else if (myResult.score < opponentResult.score) {
          losses++;
        } else {
          draws++;
        }

        totalScore += myResult.score.toDouble();
        totalAccuracy += myResult.percentage;
        bestScore = myResult.score > bestScore ? myResult.score : bestScore;
        worstScore = myResult.score < worstScore ? myResult.score : worstScore;

        if (lastPlayed == null || battle.completedAt!.isAfter(lastPlayed)) {
          lastPlayed = battle.completedAt;
        }
      }

      final totalBattles = battles.length;
      stats.add(SubjectStatistics(
        subject: subject,
        totalBattles: totalBattles,
        wins: wins,
        losses: losses,
        draws: draws,
        winRate: totalBattles > 0 ? (wins / totalBattles * 100) : 0.0,
        averageScore: totalBattles > 0 ? totalScore / totalBattles : 0.0,
        averageAccuracy: totalBattles > 0 ? totalAccuracy / totalBattles : 0.0,
        bestScore: bestScore,
        worstScore: worstScore,
        lastPlayedDate: lastPlayed,
      ));
    }

    return stats;
  }

  BattleStatistics _getEmptyStatistics() {
    return BattleStatistics(
      totalBattles: 0,
      wins: 0,
      losses: 0,
      draws: 0,
      winRate: 0,
      averageScore: 0,
      averageAccuracy: 0,
      currentStreak: 0,
      longestStreak: 0,
      perfectGames: 0,
      comebackWins: 0,
      bestSubject: null,
      worstSubject: null,
      subjectStats: [],
      averageResponseTime: 0,
      totalXPEarned: 0,
      averageXPPerBattle: 0,
      lastBattleDate: null,
    );
  }
}
