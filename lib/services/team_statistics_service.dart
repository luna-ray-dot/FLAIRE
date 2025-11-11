import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Enterprise-grade Team Statistics Service
///
/// Features:
/// - Comprehensive win/loss tracking
/// - Individual member contributions
/// - MVP counts and statistics
/// - Performance metrics and analytics
/// - Match history with detailed records
/// - Rating progression over time
/// - Team vs individual performance
/// - Streaks and milestones
/// - Comparative analytics
/// - Export functionality
class TeamStatisticsService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  static final CollectionReference _statsRef =
      _firestore.collection('teamStatistics');
  static final CollectionReference _memberStatsRef =
      _firestore.collection('teamMemberStatistics');
  static final CollectionReference _matchHistoryRef =
      _firestore.collection('teamMatchHistory');
  static final CollectionReference _milestonesRef =
      _firestore.collection('teamMilestones');

  // ============================================================================
  // TEAM STATISTICS MANAGEMENT
  // ============================================================================

  /// Initialize team statistics
  Future<void> initializeTeamStats({
    required String teamId,
    required String teamName,
  }) async {
    try {
      final statsData = {
        'teamId': teamId,
        'teamName': teamName,
        'totalBattles': 0,
        'wins': 0,
        'losses': 0,
        'draws': 0,
        'winRate': 0.0,
        'currentStreak': 0,
        'longestWinStreak': 0,
        'longestLossStreak': 0,
        'totalPoints': 0,
        'averagePoints': 0.0,
        'totalQuestionsAnswered': 0,
        'totalCorrectAnswers': 0,
        'accuracy': 0.0,
        'averageMatchDuration': 0.0,
        'totalPlayTime': 0, // seconds
        'mvpCount': {}, // userId -> count
        'mostPlayedSubjects': {}, // subject -> count
        'performanceBySubject': {}, // subject -> winRate
        'performanceByDifficulty': {}, // difficulty -> winRate
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _statsRef.doc(teamId).set(statsData);

      Logger.info('Initialized statistics for team $teamId');
    } catch (e) {
      Logger.error('Failed to initialize team stats: $e');
      rethrow;
    }
  }

  /// Record match result and update statistics
  Future<void> recordMatchResult({
    required String teamId,
    required String battleId,
    required String opponentTeamId,
    required String result, // 'win', 'loss', 'draw'
    required int teamScore,
    required int opponentScore,
    required String subject,
    required String difficulty,
    required int durationSeconds,
    required Map<String, MemberContribution> contributions,
    required String? mvpUserId,
  }) async {
    try {
      final statsDoc = await _statsRef.doc(teamId).get();

      if (!statsDoc.exists) {
        throw Exception('Team statistics not found');
      }

      final currentStats = statsDoc.data() as Map<String, dynamic>;

      // Calculate new statistics
      final totalBattles = (currentStats['totalBattles'] ?? 0) + 1;
      final wins = (currentStats['wins'] ?? 0) + (result == 'win' ? 1 : 0);
      final losses = (currentStats['losses'] ?? 0) + (result == 'loss' ? 1 : 0);
      final draws = (currentStats['draws'] ?? 0) + (result == 'draw' ? 1 : 0);
      final winRate = totalBattles > 0 ? wins / totalBattles : 0.0;

      // Update streak
      int currentStreak = currentStats['currentStreak'] ?? 0;
      if (result == 'win') {
        currentStreak = currentStreak >= 0 ? currentStreak + 1 : 1;
      } else if (result == 'loss') {
        currentStreak = currentStreak <= 0 ? currentStreak - 1 : -1;
      } else {
        currentStreak = 0;
      }

      final longestWinStreak =
          currentStreak > (currentStats['longestWinStreak'] ?? 0)
              ? currentStreak
              : currentStats['longestWinStreak'] ?? 0;
      final longestLossStreak =
          currentStreak < (currentStats['longestLossStreak'] ?? 0)
              ? currentStreak
              : currentStats['longestLossStreak'] ?? 0;

      // Calculate points and accuracy
      final totalPoints = (currentStats['totalPoints'] ?? 0) + teamScore;
      final averagePoints = totalPoints / totalBattles;

      int totalQuestionsAnswered = currentStats['totalQuestionsAnswered'] ?? 0;
      int totalCorrectAnswers = currentStats['totalCorrectAnswers'] ?? 0;

      for (final contribution in contributions.values) {
        totalQuestionsAnswered += contribution.questionsAnswered;
        totalCorrectAnswers += contribution.correctAnswers;
      }

      final accuracy = totalQuestionsAnswered > 0
          ? totalCorrectAnswers / totalQuestionsAnswered
          : 0.0;

      // Update play time
      final totalPlayTime =
          (currentStats['totalPlayTime'] ?? 0) + durationSeconds;
      final averageMatchDuration = totalPlayTime / totalBattles;

      // Update MVP count
      final mvpCount =
          Map<String, dynamic>.from(currentStats['mvpCount'] ?? {});
      if (mvpUserId != null) {
        mvpCount[mvpUserId] = (mvpCount[mvpUserId] ?? 0) + 1;
      }

      // Update subject statistics
      final mostPlayedSubjects =
          Map<String, dynamic>.from(currentStats['mostPlayedSubjects'] ?? {});
      mostPlayedSubjects[subject] = (mostPlayedSubjects[subject] ?? 0) + 1;

      // Update performance by subject
      final performanceBySubject =
          Map<String, dynamic>.from(currentStats['performanceBySubject'] ?? {});
      final subjectData =
          performanceBySubject[subject] ?? {'wins': 0, 'total': 0};
      subjectData['wins'] =
          (subjectData['wins'] ?? 0) + (result == 'win' ? 1 : 0);
      subjectData['total'] = (subjectData['total'] ?? 0) + 1;
      subjectData['winRate'] = subjectData['total'] > 0
          ? subjectData['wins'] / subjectData['total']
          : 0.0;
      performanceBySubject[subject] = subjectData;

      // Update performance by difficulty
      final performanceByDifficulty = Map<String, dynamic>.from(
          currentStats['performanceByDifficulty'] ?? {});
      final difficultyData =
          performanceByDifficulty[difficulty] ?? {'wins': 0, 'total': 0};
      difficultyData['wins'] =
          (difficultyData['wins'] ?? 0) + (result == 'win' ? 1 : 0);
      difficultyData['total'] = (difficultyData['total'] ?? 0) + 1;
      difficultyData['winRate'] = difficultyData['total'] > 0
          ? difficultyData['wins'] / difficultyData['total']
          : 0.0;
      performanceByDifficulty[difficulty] = difficultyData;

      // Update team statistics
      await _statsRef.doc(teamId).update({
        'totalBattles': totalBattles,
        'wins': wins,
        'losses': losses,
        'draws': draws,
        'winRate': winRate,
        'currentStreak': currentStreak,
        'longestWinStreak': longestWinStreak,
        'longestLossStreak': longestLossStreak,
        'totalPoints': totalPoints,
        'averagePoints': averagePoints,
        'totalQuestionsAnswered': totalQuestionsAnswered,
        'totalCorrectAnswers': totalCorrectAnswers,
        'accuracy': accuracy,
        'totalPlayTime': totalPlayTime,
        'averageMatchDuration': averageMatchDuration,
        'mvpCount': mvpCount,
        'mostPlayedSubjects': mostPlayedSubjects,
        'performanceBySubject': performanceBySubject,
        'performanceByDifficulty': performanceByDifficulty,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Record match history
      await _recordMatchHistory(
        teamId: teamId,
        battleId: battleId,
        opponentTeamId: opponentTeamId,
        result: result,
        teamScore: teamScore,
        opponentScore: opponentScore,
        subject: subject,
        difficulty: difficulty,
        durationSeconds: durationSeconds,
        contributions: contributions,
        mvpUserId: mvpUserId,
      );

      // Update individual member statistics
      for (final entry in contributions.entries) {
        await _updateMemberStats(
          teamId: teamId,
          userId: entry.key,
          contribution: entry.value,
          result: result,
          isMVP: entry.key == mvpUserId,
        );
      }

      // Check for milestones
      await _checkMilestones(
        teamId: teamId,
        wins: wins,
        totalBattles: totalBattles,
        currentStreak: currentStreak,
      );

      Logger.info('Recorded match result for team $teamId: $result');
    } catch (e) {
      Logger.error('Failed to record match result: $e');
      rethrow;
    }
  }

  /// Record match in history
  Future<void> _recordMatchHistory({
    required String teamId,
    required String battleId,
    required String opponentTeamId,
    required String result,
    required int teamScore,
    required int opponentScore,
    required String subject,
    required String difficulty,
    required int durationSeconds,
    required Map<String, MemberContribution> contributions,
    required String? mvpUserId,
  }) async {
    final historyData = {
      'teamId': teamId,
      'battleId': battleId,
      'opponentTeamId': opponentTeamId,
      'result': result,
      'teamScore': teamScore,
      'opponentScore': opponentScore,
      'subject': subject,
      'difficulty': difficulty,
      'durationSeconds': durationSeconds,
      'contributions': contributions.map((k, v) => MapEntry(k, v.toMap())),
      'mvpUserId': mvpUserId,
      'timestamp': FieldValue.serverTimestamp(),
    };

    await _matchHistoryRef.add(historyData);
  }

  /// Update individual member statistics
  Future<void> _updateMemberStats({
    required String teamId,
    required String userId,
    required MemberContribution contribution,
    required String result,
    required bool isMVP,
  }) async {
    final docId = '${teamId}_$userId';
    final doc = await _memberStatsRef.doc(docId).get();

    if (!doc.exists) {
      // Initialize member stats
      await _memberStatsRef.doc(docId).set({
        'teamId': teamId,
        'userId': userId,
        'username': contribution.username,
        'battlesPlayed': 0,
        'wins': 0,
        'losses': 0,
        'mvpCount': 0,
        'totalPoints': 0,
        'averagePoints': 0.0,
        'questionsAnswered': 0,
        'correctAnswers': 0,
        'accuracy': 0.0,
        'fastestAnswerTime': null,
        'averageAnswerTime': 0.0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    final currentStats =
        (await _memberStatsRef.doc(docId).get()).data() as Map<String, dynamic>;

    final battlesPlayed = (currentStats['battlesPlayed'] ?? 0) + 1;
    final wins = (currentStats['wins'] ?? 0) + (result == 'win' ? 1 : 0);
    final losses = (currentStats['losses'] ?? 0) + (result == 'loss' ? 1 : 0);
    final mvpCount = (currentStats['mvpCount'] ?? 0) + (isMVP ? 1 : 0);
    final totalPoints =
        (currentStats['totalPoints'] ?? 0) + contribution.pointsEarned;
    final averagePoints = totalPoints / battlesPlayed;
    final questionsAnswered = (currentStats['questionsAnswered'] ?? 0) +
        contribution.questionsAnswered;
    final correctAnswers =
        (currentStats['correctAnswers'] ?? 0) + contribution.correctAnswers;
    final accuracy =
        questionsAnswered > 0 ? correctAnswers / questionsAnswered : 0.0;

    // Update fastest answer time
    double? fastestAnswerTime = currentStats['fastestAnswerTime'];
    if (contribution.fastestAnswerTimeMs != null) {
      if (fastestAnswerTime == null ||
          contribution.fastestAnswerTimeMs! < fastestAnswerTime) {
        fastestAnswerTime = contribution.fastestAnswerTimeMs!.toDouble();
      }
    }

    // Update average answer time
    final totalAnswerTime =
        (currentStats['averageAnswerTime'] ?? 0.0) * (battlesPlayed - 1);
    final newAverageTime = contribution.averageAnswerTimeMs != null
        ? (totalAnswerTime + contribution.averageAnswerTimeMs!) / battlesPlayed
        : totalAnswerTime / battlesPlayed;

    await _memberStatsRef.doc(docId).update({
      'username': contribution.username,
      'battlesPlayed': battlesPlayed,
      'wins': wins,
      'losses': losses,
      'mvpCount': mvpCount,
      'totalPoints': totalPoints,
      'averagePoints': averagePoints,
      'questionsAnswered': questionsAnswered,
      'correctAnswers': correctAnswers,
      'accuracy': accuracy,
      'fastestAnswerTime': fastestAnswerTime,
      'averageAnswerTime': newAverageTime,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Check and record milestones
  Future<void> _checkMilestones({
    required String teamId,
    required int wins,
    required int totalBattles,
    required int currentStreak,
  }) async {
    final milestones = <String>[];

    // Win milestones
    if (wins == 1) milestones.add('First Victory! 🎉');
    if (wins == 10) milestones.add('10 Wins! 🏆');
    if (wins == 50) milestones.add('50 Wins! 🌟');
    if (wins == 100) milestones.add('Centurion! 💯');
    if (wins == 500) milestones.add('Legendary! 👑');

    // Battle milestones
    if (totalBattles == 1) milestones.add('First Battle! ⚔️');
    if (totalBattles == 100) milestones.add('Veteran! 🎖️');
    if (totalBattles == 500) milestones.add('Warrior! 🗡️');

    // Streak milestones
    if (currentStreak == 5) milestones.add('5 Win Streak! 🔥');
    if (currentStreak == 10) milestones.add('Unstoppable! 💪');
    if (currentStreak == 20) milestones.add('Dominating! ⚡');

    // Record milestones
    for (final milestone in milestones) {
      await _milestonesRef.add({
        'teamId': teamId,
        'milestone': milestone,
        'wins': wins,
        'totalBattles': totalBattles,
        'currentStreak': currentStreak,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Logger.info('Milestone achieved for team $teamId: $milestone');
    }
  }

  // ============================================================================
  // QUERY METHODS
  // ============================================================================

  /// Get team statistics
  Future<TeamStatistics?> getTeamStats(String teamId) async {
    try {
      final doc = await _statsRef.doc(teamId).get();

      if (!doc.exists) {
        return null;
      }

      return TeamStatistics.fromFirestore(doc.data() as Map<String, dynamic>);
    } catch (e) {
      Logger.error('Failed to get team stats: $e');
      return null;
    }
  }

  /// Watch team statistics in real-time
  Stream<TeamStatistics?> watchTeamStats(String teamId) {
    return _statsRef.doc(teamId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return TeamStatistics.fromFirestore(
          snapshot.data() as Map<String, dynamic>);
    });
  }

  /// Get member statistics for team
  Future<List<MemberStatistics>> getMemberStats(String teamId) async {
    try {
      final snapshot =
          await _memberStatsRef.where('teamId', isEqualTo: teamId).get();

      return snapshot.docs
          .map((doc) => MemberStatistics.fromFirestore(
              doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Failed to get member stats: $e');
      return [];
    }
  }

  /// Get match history
  Future<List<MatchHistory>> getMatchHistory({
    required String teamId,
    int limit = 50,
  }) async {
    try {
      final snapshot = await _matchHistoryRef
          .where('teamId', isEqualTo: teamId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) =>
              MatchHistory.fromFirestore(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Failed to get match history: $e');
      return [];
    }
  }

  /// Get recent milestones
  Future<List<Milestone>> getRecentMilestones({
    required String teamId,
    int limit = 10,
  }) async {
    try {
      final snapshot = await _milestonesRef
          .where('teamId', isEqualTo: teamId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) =>
              Milestone.fromFirestore(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Failed to get milestones: $e');
      return [];
    }
  }

  /// Get MVP leaderboard for team
  Future<List<MVPEntry>> getMVPLeaderboard(String teamId) async {
    try {
      final statsDoc = await _statsRef.doc(teamId).get();

      if (!statsDoc.exists) {
        return [];
      }

      final data = statsDoc.data() as Map<String, dynamic>;
      final mvpCount = Map<String, int>.from(data['mvpCount'] ?? {});

      // Convert to list and sort
      final entries = mvpCount.entries
          .map((e) => MVPEntry(userId: e.key, mvpCount: e.value))
          .toList()
        ..sort((a, b) => b.mvpCount.compareTo(a.mvpCount));

      return entries;
    } catch (e) {
      Logger.error('Failed to get MVP leaderboard: $e');
      return [];
    }
  }

  /// Get performance summary
  Future<PerformanceSummary?> getPerformanceSummary(String teamId) async {
    try {
      final stats = await getTeamStats(teamId);
      if (stats == null) return null;

      final memberStats = await getMemberStats(teamId);
      final recentMatches = await getMatchHistory(teamId: teamId, limit: 10);

      return PerformanceSummary(
        teamStats: stats,
        memberStats: memberStats,
        recentMatches: recentMatches,
      );
    } catch (e) {
      Logger.error('Failed to get performance summary: $e');
      return null;
    }
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

/// Team statistics model
class TeamStatistics {
  final String teamId;
  final String teamName;
  final int totalBattles;
  final int wins;
  final int losses;
  final int draws;
  final double winRate;
  final int currentStreak;
  final int longestWinStreak;
  final int longestLossStreak;
  final int totalPoints;
  final double averagePoints;
  final int totalQuestionsAnswered;
  final int totalCorrectAnswers;
  final double accuracy;
  final double averageMatchDuration;
  final int totalPlayTime;
  final Map<String, int> mvpCount;
  final Map<String, int> mostPlayedSubjects;
  final Map<String, Map<String, dynamic>> performanceBySubject;
  final Map<String, Map<String, dynamic>> performanceByDifficulty;

  TeamStatistics({
    required this.teamId,
    required this.teamName,
    required this.totalBattles,
    required this.wins,
    required this.losses,
    required this.draws,
    required this.winRate,
    required this.currentStreak,
    required this.longestWinStreak,
    required this.longestLossStreak,
    required this.totalPoints,
    required this.averagePoints,
    required this.totalQuestionsAnswered,
    required this.totalCorrectAnswers,
    required this.accuracy,
    required this.averageMatchDuration,
    required this.totalPlayTime,
    required this.mvpCount,
    required this.mostPlayedSubjects,
    required this.performanceBySubject,
    required this.performanceByDifficulty,
  });

  factory TeamStatistics.fromFirestore(Map<String, dynamic> data) {
    return TeamStatistics(
      teamId: data['teamId'] ?? '',
      teamName: data['teamName'] ?? '',
      totalBattles: data['totalBattles'] ?? 0,
      wins: data['wins'] ?? 0,
      losses: data['losses'] ?? 0,
      draws: data['draws'] ?? 0,
      winRate: (data['winRate'] ?? 0.0).toDouble(),
      currentStreak: data['currentStreak'] ?? 0,
      longestWinStreak: data['longestWinStreak'] ?? 0,
      longestLossStreak: data['longestLossStreak'] ?? 0,
      totalPoints: data['totalPoints'] ?? 0,
      averagePoints: (data['averagePoints'] ?? 0.0).toDouble(),
      totalQuestionsAnswered: data['totalQuestionsAnswered'] ?? 0,
      totalCorrectAnswers: data['totalCorrectAnswers'] ?? 0,
      accuracy: (data['accuracy'] ?? 0.0).toDouble(),
      averageMatchDuration: (data['averageMatchDuration'] ?? 0.0).toDouble(),
      totalPlayTime: data['totalPlayTime'] ?? 0,
      mvpCount: Map<String, int>.from(data['mvpCount'] ?? {}),
      mostPlayedSubjects:
          Map<String, int>.from(data['mostPlayedSubjects'] ?? {}),
      performanceBySubject:
          (data['performanceBySubject'] as Map<String, dynamic>? ?? {})
              .map((k, v) => MapEntry(k, Map<String, dynamic>.from(v))),
      performanceByDifficulty:
          (data['performanceByDifficulty'] as Map<String, dynamic>? ?? {})
              .map((k, v) => MapEntry(k, Map<String, dynamic>.from(v))),
    );
  }
}

/// Member contribution model
class MemberContribution {
  final String username;
  final int questionsAnswered;
  final int correctAnswers;
  final int pointsEarned;
  final double? fastestAnswerTimeMs;
  final double? averageAnswerTimeMs;

  MemberContribution({
    required this.username,
    required this.questionsAnswered,
    required this.correctAnswers,
    required this.pointsEarned,
    this.fastestAnswerTimeMs,
    this.averageAnswerTimeMs,
  });

  Map<String, dynamic> toMap() {
    return {
      'username': username,
      'questionsAnswered': questionsAnswered,
      'correctAnswers': correctAnswers,
      'pointsEarned': pointsEarned,
      'fastestAnswerTimeMs': fastestAnswerTimeMs,
      'averageAnswerTimeMs': averageAnswerTimeMs,
    };
  }

  factory MemberContribution.fromMap(Map<String, dynamic> data) {
    return MemberContribution(
      username: data['username'] ?? '',
      questionsAnswered: data['questionsAnswered'] ?? 0,
      correctAnswers: data['correctAnswers'] ?? 0,
      pointsEarned: data['pointsEarned'] ?? 0,
      fastestAnswerTimeMs: data['fastestAnswerTimeMs']?.toDouble(),
      averageAnswerTimeMs: data['averageAnswerTimeMs']?.toDouble(),
    );
  }
}

/// Member statistics model
class MemberStatistics {
  final String teamId;
  final String userId;
  final String username;
  final int battlesPlayed;
  final int wins;
  final int losses;
  final int mvpCount;
  final int totalPoints;
  final double averagePoints;
  final int questionsAnswered;
  final int correctAnswers;
  final double accuracy;
  final double? fastestAnswerTime;
  final double averageAnswerTime;

  MemberStatistics({
    required this.teamId,
    required this.userId,
    required this.username,
    required this.battlesPlayed,
    required this.wins,
    required this.losses,
    required this.mvpCount,
    required this.totalPoints,
    required this.averagePoints,
    required this.questionsAnswered,
    required this.correctAnswers,
    required this.accuracy,
    this.fastestAnswerTime,
    required this.averageAnswerTime,
  });

  factory MemberStatistics.fromFirestore(Map<String, dynamic> data) {
    return MemberStatistics(
      teamId: data['teamId'] ?? '',
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      battlesPlayed: data['battlesPlayed'] ?? 0,
      wins: data['wins'] ?? 0,
      losses: data['losses'] ?? 0,
      mvpCount: data['mvpCount'] ?? 0,
      totalPoints: data['totalPoints'] ?? 0,
      averagePoints: (data['averagePoints'] ?? 0.0).toDouble(),
      questionsAnswered: data['questionsAnswered'] ?? 0,
      correctAnswers: data['correctAnswers'] ?? 0,
      accuracy: (data['accuracy'] ?? 0.0).toDouble(),
      fastestAnswerTime: data['fastestAnswerTime']?.toDouble(),
      averageAnswerTime: (data['averageAnswerTime'] ?? 0.0).toDouble(),
    );
  }
}

/// Match history model
class MatchHistory {
  final String teamId;
  final String battleId;
  final String opponentTeamId;
  final String result;
  final int teamScore;
  final int opponentScore;
  final String subject;
  final String difficulty;
  final int durationSeconds;
  final Map<String, MemberContribution> contributions;
  final String? mvpUserId;
  final DateTime? timestamp;

  MatchHistory({
    required this.teamId,
    required this.battleId,
    required this.opponentTeamId,
    required this.result,
    required this.teamScore,
    required this.opponentScore,
    required this.subject,
    required this.difficulty,
    required this.durationSeconds,
    required this.contributions,
    this.mvpUserId,
    this.timestamp,
  });

  factory MatchHistory.fromFirestore(Map<String, dynamic> data) {
    return MatchHistory(
      teamId: data['teamId'] ?? '',
      battleId: data['battleId'] ?? '',
      opponentTeamId: data['opponentTeamId'] ?? '',
      result: data['result'] ?? '',
      teamScore: data['teamScore'] ?? 0,
      opponentScore: data['opponentScore'] ?? 0,
      subject: data['subject'] ?? '',
      difficulty: data['difficulty'] ?? '',
      durationSeconds: data['durationSeconds'] ?? 0,
      contributions: (data['contributions'] as Map<String, dynamic>? ?? {})
          .map((k, v) => MapEntry(k, MemberContribution.fromMap(v))),
      mvpUserId: data['mvpUserId'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
    );
  }
}

/// Milestone model
class Milestone {
  final String teamId;
  final String milestone;
  final int wins;
  final int totalBattles;
  final int currentStreak;
  final DateTime? timestamp;

  Milestone({
    required this.teamId,
    required this.milestone,
    required this.wins,
    required this.totalBattles,
    required this.currentStreak,
    this.timestamp,
  });

  factory Milestone.fromFirestore(Map<String, dynamic> data) {
    return Milestone(
      teamId: data['teamId'] ?? '',
      milestone: data['milestone'] ?? '',
      wins: data['wins'] ?? 0,
      totalBattles: data['totalBattles'] ?? 0,
      currentStreak: data['currentStreak'] ?? 0,
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
    );
  }
}

/// MVP Entry model
class MVPEntry {
  final String userId;
  final int mvpCount;

  MVPEntry({
    required this.userId,
    required this.mvpCount,
  });
}

/// Performance summary model
class PerformanceSummary {
  final TeamStatistics teamStats;
  final List<MemberStatistics> memberStats;
  final List<MatchHistory> recentMatches;

  PerformanceSummary({
    required this.teamStats,
    required this.memberStats,
    required this.recentMatches,
  });
}
