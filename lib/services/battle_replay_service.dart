import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../utils/logger.dart';
import '../models/battle_replay.dart';
import '../models/battle_statistics.dart';
import '../models/enhanced_battle.dart' as eb;

/// Battle Replay Service
///
/// Records and plays back battle sessions
/// Stores complete battle state for analysis and learning
class BattleReplayService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Record battle state at each turn
  Future<void> recordBattleState({
    required String battleId,
    required int turn,
    required Map<String, dynamic> gameState,
  }) async {
    try {
      await _firestore
          .collection('battle_replays')
          .doc(battleId)
          .collection('states')
          .doc('turn_$turn')
          .set({
        'turn': turn,
        'timestamp': FieldValue.serverTimestamp(),
        'gameState': gameState,
      });
    } catch (e) {
      Logger.error('Error recording battle state: $e');
    }
  }

  /// Save complete battle replay
  Future<void> saveBattleReplay({
    required String battleId,
    required String player1Id,
    required String player2Id,
    required String winnerId,
    required int totalTurns,
    required Duration duration,
    required List<Map<String, dynamic>> questions,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      await _firestore.collection('battle_replays').doc(battleId).set({
        'battleId': battleId,
        'player1Id': player1Id,
        'player2Id': player2Id,
        'winnerId': winnerId,
        'totalTurns': totalTurns,
        'duration': duration.inSeconds,
        'questions': questions,
        'createdAt': FieldValue.serverTimestamp(),
        'viewCount': 0,
        'isPublic': false,
      });

      Logger.info('Battle replay saved: $battleId');
    } catch (e) {
      Logger.error('Error saving battle replay: $e');
      rethrow;
    }
  }

  /// Get battle replay data
  Future<Map<String, dynamic>?> getBattleReplay(String battleId) async {
    try {
      final doc =
          await _firestore.collection('battle_replays').doc(battleId).get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      data['id'] = doc.id;

      // Increment view count
      await doc.reference.update({'viewCount': FieldValue.increment(1)});

      return data;
    } catch (e) {
      Logger.error('Error getting battle replay: $e');
      return null;
    }
  }

  /// Get all states for a battle replay
  Future<List<Map<String, dynamic>>> getBattleStates(String battleId) async {
    try {
      final snapshot = await _firestore
          .collection('battle_replays')
          .doc(battleId)
          .collection('states')
          .orderBy('turn')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      Logger.error('Error getting battle states: $e');
      return [];
    }
  }

  /// Get user's battle replays
  Stream<List<Map<String, dynamic>>> watchUserReplays() {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      return _firestore
          .collection('battle_replays')
          .where('player1Id', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .snapshots()
          .asyncMap((snapshot) async {
        final replays = <Map<String, dynamic>>[];

        for (final doc in snapshot.docs) {
          final data = doc.data();
          data['id'] = doc.id;

          // Get player names
          final player1Doc =
              await _firestore.collection('users').doc(data['player1Id']).get();
          final player2Doc =
              await _firestore.collection('users').doc(data['player2Id']).get();

          data['player1Name'] = player1Doc.data()?['displayName'] ?? 'Player 1';
          data['player2Name'] = player2Doc.data()?['displayName'] ?? 'Player 2';

          replays.add(data);
        }

        return replays;
      });
    } catch (e) {
      Logger.error('Error watching user replays: $e');
      return Stream.value([]);
    }
  }

  /// Make replay public/private
  Future<void> setReplayVisibility({
    required String battleId,
    required bool isPublic,
  }) async {
    try {
      await _firestore
          .collection('battle_replays')
          .doc(battleId)
          .update({'isPublic': isPublic});

      Logger.info('Replay visibility updated: $battleId -> $isPublic');
    } catch (e) {
      Logger.error('Error setting replay visibility: $e');
    }
  }

  /// Get public replays (for learning/watching others)
  Future<List<Map<String, dynamic>>> getPublicReplays({int limit = 20}) async {
    try {
      final snapshot = await _firestore
          .collection('battle_replays')
          .where('isPublic', isEqualTo: true)
          .orderBy('viewCount', descending: true)
          .limit(limit)
          .get();

      final replays = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;

        // Get player names
        final player1Doc =
            await _firestore.collection('users').doc(data['player1Id']).get();
        final player2Doc =
            await _firestore.collection('users').doc(data['player2Id']).get();

        data['player1Name'] = player1Doc.data()?['displayName'] ?? 'Player 1';
        data['player2Name'] = player2Doc.data()?['displayName'] ?? 'Player 2';

        replays.add(data);
      }

      return replays;
    } catch (e) {
      Logger.error('Error getting public replays: $e');
      return [];
    }
  }

  /// Delete battle replay
  Future<void> deleteBattleReplay(String battleId) async {
    try {
      // Delete all states
      final statesSnapshot = await _firestore
          .collection('battle_replays')
          .doc(battleId)
          .collection('states')
          .get();

      for (final doc in statesSnapshot.docs) {
        await doc.reference.delete();
      }

      // Delete main replay document
      await _firestore.collection('battle_replays').doc(battleId).delete();

      Logger.info('Battle replay deleted: $battleId');
    } catch (e) {
      Logger.error('Error deleting battle replay: $e');
    }
  }

  /// Get a complete formatted battle replay for viewing
  Future<BattleReplay> getFormattedBattleReplay(
    String battleId,
    String userId,
  ) async {
    try {
      // Fetch battle document from main battles collection
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();

      if (!battleDoc.exists) {
        throw Exception('Battle not found');
      }

      final battle = eb.EnhancedBattle.fromMap(battleDoc.data()!);

      // Verify user was a participant
      final isParticipant = battle.participants.any((p) => p.userId == userId);
      if (!isParticipant) {
        throw Exception(
            'Unauthorized: You were not a participant in this battle');
      }

      // Get participant data
      final myParticipant = battle.participants.firstWhere(
        (p) => p.userId == userId,
        orElse: () => throw Exception('User participant data not found'),
      );

      final opponentParticipant = battle.participants.firstWhere(
        (p) => p.userId != userId,
        orElse: () => throw Exception('Opponent participant data not found'),
      );

      // Get result data
      if (battle.results == null || battle.results!.participants.isEmpty) {
        throw Exception('Battle results not available');
      }

      final myResult = battle.results!.participants.firstWhere(
        (r) => r.userId == userId,
        orElse: () => throw Exception('User result data not found'),
      );

      final opponentResult = battle.results!.participants.firstWhere(
        (r) => r.userId != userId,
        orElse: () => throw Exception('Opponent result data not found'),
      );

      // Determine battle result
      final battleResult = myResult.score > opponentResult.score
          ? BattleResult.win
          : myResult.score < opponentResult.score
              ? BattleResult.loss
              : BattleResult.draw;

      // Build replay questions
      final replayQuestions = _buildReplayQuestions(
        battle.questions,
        myParticipant.answers,
        opponentParticipant.answers,
        myResult.performance,
        opponentResult.performance,
      );

      // Calculate statistics
      final statistics = _calculateStatistics(
        replayQuestions,
        myResult.score,
        opponentResult.score,
      );

      return BattleReplay(
        battleId: battleId,
        userId: userId,
        opponentId: opponentParticipant.userId,
        opponentName: opponentParticipant.username,
        opponentPhotoURL: opponentParticipant.avatarUrl,
        completedAt: battle.completedAt ?? DateTime.now(),
        subject: battle.subject,
        difficulty: battle.difficulty.toString().split('.').last,
        myFinalScore: myResult.score,
        opponentFinalScore: opponentResult.score,
        result: battleResult,
        questions: replayQuestions,
        statistics: statistics,
      );
    } catch (e) {
      debugPrint('Error fetching formatted battle replay: $e');
      Logger.error('Error fetching formatted battle replay: $e');
      rethrow;
    }
  }

  /// Build replay questions from battle data
  List<ReplayQuestion> _buildReplayQuestions(
    List<eb.BattleQuestion> questions,
    List<String> myAnswers,
    List<String> opponentAnswers,
    Map<String, dynamic>? myPerformance,
    Map<String, dynamic>? opponentPerformance,
  ) {
    final replayQuestions = <ReplayQuestion>[];

    // Get response times if available
    final myResponseTimes = myPerformance?['responseTimes'] as List<dynamic>?;
    final opponentResponseTimes =
        opponentPerformance?['responseTimes'] as List<dynamic>?;

    // Track cumulative scores
    int myScore = 0;
    int opponentScore = 0;

    for (int i = 0; i < questions.length; i++) {
      final question = questions[i];
      final myAnswer = i < myAnswers.length ? myAnswers[i] : null;
      final opponentAnswer =
          i < opponentAnswers.length ? opponentAnswers[i] : null;

      // Get response times
      final myTime = myResponseTimes != null && i < myResponseTimes.length
          ? (myResponseTimes[i] as num?)?.toInt()
          : null;
      final opponentTime =
          opponentResponseTimes != null && i < opponentResponseTimes.length
              ? (opponentResponseTimes[i] as num?)?.toInt()
              : null;

      // Update scores
      if (myAnswer == question.correctAnswer) {
        myScore += question.points;
      }
      if (opponentAnswer == question.correctAnswer) {
        opponentScore += question.points;
      }

      replayQuestions.add(ReplayQuestion(
        questionNumber: i + 1,
        questionId: question.id,
        questionText: question.question,
        options: question.options,
        correctAnswer: question.correctAnswer,
        myAnswer: myAnswer,
        opponentAnswer: opponentAnswer,
        explanation: question.explanation,
        hint: question.hint,
        myResponseTime: myTime,
        opponentResponseTime: opponentTime,
        points: question.points,
        myScoreAfter: myScore,
        opponentScoreAfter: opponentScore,
      ));
    }

    return replayQuestions;
  }

  /// Calculate replay statistics
  ReplayStatistics _calculateStatistics(
    List<ReplayQuestion> questions,
    int finalMyScore,
    int finalOpponentScore,
  ) {
    int myCorrect = 0;
    int opponentCorrect = 0;
    int totalMyTime = 0;
    int totalOpponentTime = 0;
    int myTimeCount = 0;
    int opponentTimeCount = 0;
    int questionsWhereIWasFaster = 0;
    int questionsWhereOpponentWasFaster = 0;
    int myTimedOut = 0;
    int opponentTimedOut = 0;

    final myScoreProgression = <int>[];
    final opponentScoreProgression = <int>[];

    for (final question in questions) {
      // Count correct answers
      if (question.myCorrect) myCorrect++;
      if (question.opponentCorrect) opponentCorrect++;

      // Track timeouts
      if (!question.iAnswered) myTimedOut++;
      if (!question.opponentAnswered) opponentTimedOut++;

      // Accumulate response times
      if (question.myResponseTime != null) {
        totalMyTime += question.myResponseTime!;
        myTimeCount++;
      }
      if (question.opponentResponseTime != null) {
        totalOpponentTime += question.opponentResponseTime!;
        opponentTimeCount++;
      }

      // Compare speeds
      if (question.fastestPlayer == FastestPlayer.me) {
        questionsWhereIWasFaster++;
      } else if (question.fastestPlayer == FastestPlayer.opponent) {
        questionsWhereOpponentWasFaster++;
      }

      // Track score progression
      myScoreProgression.add(question.myScoreAfter ?? 0);
      opponentScoreProgression.add(question.opponentScoreAfter ?? 0);
    }

    final totalQuestions = questions.length;
    final myAccuracy =
        totalQuestions > 0 ? (myCorrect / totalQuestions * 100) : 0.0;
    final opponentAccuracy =
        totalQuestions > 0 ? (opponentCorrect / totalQuestions * 100) : 0.0;
    final myAverageTime =
        myTimeCount > 0 ? (totalMyTime / myTimeCount).round() : 0;
    final opponentAverageTime = opponentTimeCount > 0
        ? (totalOpponentTime / opponentTimeCount).round()
        : 0;

    return ReplayStatistics(
      totalQuestions: totalQuestions,
      myCorrect: myCorrect,
      opponentCorrect: opponentCorrect,
      myAccuracy: myAccuracy,
      opponentAccuracy: opponentAccuracy,
      myAverageTime: myAverageTime,
      opponentAverageTime: opponentAverageTime,
      questionsWhereIWasFaster: questionsWhereIWasFaster,
      questionsWhereOpponentWasFaster: questionsWhereOpponentWasFaster,
      myScoreProgression: myScoreProgression,
      opponentScoreProgression: opponentScoreProgression,
      totalTimeSpent: totalMyTime + totalOpponentTime,
      myTimedOut: myTimedOut,
      opponentTimedOut: opponentTimedOut,
    );
  }

  /// Get recent replay previews for a user
  Future<List<BattleReplayPreview>> getRecentReplayPreviews(
    String userId, {
    int limit = 10,
  }) async {
    try {
      final battlesSnapshot = await _firestore
          .collection('battles')
          .where('status', isEqualTo: 'completed')
          .orderBy('completedAt', descending: true)
          .limit(limit * 2) // Get more to filter client-side
          .get();

      final previews = <BattleReplayPreview>[];

      for (final doc in battlesSnapshot.docs) {
        final battle = eb.EnhancedBattle.fromMap(doc.data());

        // Check if user was a participant
        final isParticipant =
            battle.participants.any((p) => p.userId == userId);
        if (!isParticipant) continue;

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

        previews.add(BattleReplayPreview(
          battleId: doc.id,
          opponentName: opponentResult.username,
          result: battleResult,
          myScore: myResult.score,
          opponentScore: opponentResult.score,
          completedAt: battle.completedAt ?? DateTime.now(),
          subject: battle.subject,
          questionCount: battle.questions.length,
        ));

        // Stop if we have enough previews
        if (previews.length >= limit) break;
      }

      return previews;
    } catch (e) {
      debugPrint('Error fetching recent replay previews: $e');
      Logger.error('Error fetching recent replay previews: $e');
      return [];
    }
  }
}

/// Preview of a battle replay (for lists)
class BattleReplayPreview {
  const BattleReplayPreview({
    required this.battleId,
    required this.opponentName,
    required this.result,
    required this.myScore,
    required this.opponentScore,
    required this.completedAt,
    required this.subject,
    required this.questionCount,
  });

  final String battleId;
  final String opponentName;
  final BattleResult result;
  final int myScore;
  final int opponentScore;
  final DateTime completedAt;
  final String subject;
  final int questionCount;

  String get resultText {
    switch (result) {
      case BattleResult.win:
        return 'Won';
      case BattleResult.loss:
        return 'Lost';
      case BattleResult.draw:
        return 'Draw';
    }
  }

  String get scoreText => '$myScore - $opponentScore';
}
