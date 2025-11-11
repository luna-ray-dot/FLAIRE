import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/battle_team.dart';
import '../utils/logger.dart';
import 'team_rating_service.dart';

/// Service for managing team matchmaking queue and finding matches
/// Enhanced with skill-based matchmaking
class TeamMatchmakingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TeamRatingService _ratingService = TeamRatingService();

  // Collection references
  CollectionReference get _teamsCollection => _firestore.collection('teams');
  CollectionReference get _queuesCollection =>
      _firestore.collection('teamQueues');
  CollectionReference get _battlesCollection =>
      _firestore.collection('teamBattles');

  // Matchmaking configuration
  static const int _maxRatingDifference = 200; // Max rating diff for matches
  static const int _ratingToleranceIncrement =
      50; // Increase tolerance over time
  static const Duration _toleranceIncreaseDuration = Duration(seconds: 30);

  // ============================================================================
  // QUEUE MANAGEMENT
  // ============================================================================

  /// Add team to matchmaking queue
  Future<TeamQueue> joinQueue({
    required String teamId,
    required String subject,
    required String difficulty,
    required int teamSize,
  }) async {
    try {
      // Validate team exists and is ready
      final teamDoc = await _teamsCollection.doc(teamId).get();
      if (!teamDoc.exists) {
        throw Exception('Team not found');
      }

      final team = BattleTeam.fromFirestore(teamDoc);

      // Validate team is ready
      if (team.status != TeamStatus.ready) {
        throw Exception('Team must be ready to join queue');
      }

      if (!team.allReady) {
        throw Exception('All team members must be ready');
      }

      // Check if team is already in queue
      final existingQueue = await _queuesCollection
          .where('teamId', isEqualTo: teamId)
          .limit(1)
          .get();

      if (existingQueue.docs.isNotEmpty) {
        throw Exception('Team is already in queue');
      }

      // Create queue entry
      final queueRef = _queuesCollection.doc();
      final queue = TeamQueue(
        queueId: queueRef.id,
        teamId: teamId,
        subject: subject,
        difficulty: difficulty,
        teamSize: teamSize,
        queuedAt: DateTime.now(),
        estimatedWaitTime: null, // Will be calculated
      );

      // Save to Firestore
      await queueRef.set(queue.toFirestore());

      // Update team status to inQueue
      await _teamsCollection.doc(teamId).update({
        'status': TeamStatus.inQueue.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team $teamId joined queue ${queueRef.id}');

      // Calculate estimated wait time
      final waitTime = await _calculateWaitTime(subject, difficulty, teamSize);
      if (waitTime != null) {
        await queueRef.update({'estimatedWaitTime': waitTime});
      }

      return queue.copyWith(estimatedWaitTime: waitTime);
    } catch (e) {
      Logger.error('Error joining queue: $e');
      rethrow;
    }
  }

  /// Remove team from matchmaking queue
  Future<void> leaveQueue({
    required String teamId,
  }) async {
    try {
      // Find queue entry
      final querySnapshot = await _queuesCollection
          .where('teamId', isEqualTo: teamId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw Exception('Team not in queue');
      }

      // Delete queue entry
      await querySnapshot.docs.first.reference.delete();

      // Update team status back to ready
      await _teamsCollection.doc(teamId).update({
        'status': TeamStatus.ready.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Team $teamId left queue');
    } catch (e) {
      Logger.error('Error leaving queue: $e');
      rethrow;
    }
  }

  /// Watch queue updates for a specific team
  Stream<TeamQueue?> watchQueue(String teamId) {
    return _queuesCollection
        .where('teamId', isEqualTo: teamId)
        .limit(1)
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isEmpty) return null;
      return TeamQueue.fromFirestore(snapshot.docs.first);
    });
  }

  /// Get current queue position for a team
  Future<int> getQueuePosition({
    required String teamId,
    required String subject,
    required String difficulty,
    required int teamSize,
  }) async {
    try {
      final teamQueueDoc = await _queuesCollection
          .where('teamId', isEqualTo: teamId)
          .limit(1)
          .get();

      if (teamQueueDoc.docs.isEmpty) {
        return -1; // Not in queue
      }

      final teamQueue = TeamQueue.fromFirestore(teamQueueDoc.docs.first);

      // Count teams queued before this team
      final earlierQueues = await _queuesCollection
          .where('subject', isEqualTo: subject)
          .where('difficulty', isEqualTo: difficulty)
          .where('teamSize', isEqualTo: teamSize)
          .where('queuedAt', isLessThan: teamQueue.queuedAt)
          .get();

      return earlierQueues.docs.length + 1;
    } catch (e) {
      Logger.error('Error getting queue position: $e');
      return -1;
    }
  }

  /// Get total number of teams in queue for specific criteria
  Future<int> getQueueLength({
    required String subject,
    required String difficulty,
    required int teamSize,
  }) async {
    try {
      final querySnapshot = await _queuesCollection
          .where('subject', isEqualTo: subject)
          .where('difficulty', isEqualTo: difficulty)
          .where('teamSize', isEqualTo: teamSize)
          .get();

      return querySnapshot.docs.length;
    } catch (e) {
      Logger.error('Error getting queue length: $e');
      return 0;
    }
  }

  // ============================================================================
  // MATCHMAKING ALGORITHM
  // ============================================================================

  /// Find a match for teams in the queue
  /// Enhanced with skill-based matching
  Future<String?> findMatch({
    required String teamId,
  }) async {
    try {
      // Get team's queue entry
      final teamQueueQuery = await _queuesCollection
          .where('teamId', isEqualTo: teamId)
          .limit(1)
          .get();

      if (teamQueueQuery.docs.isEmpty) {
        Logger.info('Team $teamId not in queue');
        return null;
      }

      final teamQueue = TeamQueue.fromFirestore(teamQueueQuery.docs.first);
      final team1 = await _teamsCollection.doc(teamId).get();
      if (!team1.exists) return null;

      final team1Data = BattleTeam.fromFirestore(team1);

      // Get team1's rating
      final team1Rating = await _ratingService.getTeamRating(teamId);
      final team1RatingValue = team1Rating?.rating ?? 1200;

      // Calculate rating tolerance based on wait time
      final waitTimeSeconds = teamQueue.timeInQueue;
      final toleranceMultiplier =
          (waitTimeSeconds / _toleranceIncreaseDuration.inSeconds).floor();
      final ratingTolerance = _maxRatingDifference +
          (_ratingToleranceIncrement * toleranceMultiplier);

      Logger.info(
          'Finding match for team $teamId (rating: $team1RatingValue, tolerance: ±$ratingTolerance)');

      // Find matching opponent with skill-based filtering
      final potentialOpponents = await _queuesCollection
          .where('subject', isEqualTo: teamQueue.subject)
          .where('difficulty', isEqualTo: teamQueue.difficulty)
          .where('teamSize', isEqualTo: teamQueue.teamSize)
          .orderBy('queuedAt')
          .get();

      // Find best match (exclude self, prefer similar skill level)
      TeamQueue? bestMatch;
      double bestMatchScore = double.infinity;
      int? bestMatchRating;

      for (var doc in potentialOpponents.docs) {
        final opponent = TeamQueue.fromFirestore(doc);

        // Skip self
        if (opponent.teamId == teamId) continue;

        // Get opponent team data for skill comparison
        final team2Doc = await _teamsCollection.doc(opponent.teamId).get();
        if (!team2Doc.exists) continue;

        final team2Data = BattleTeam.fromFirestore(team2Doc);

        // Get opponent rating
        final team2Rating = await _ratingService.getTeamRating(opponent.teamId);
        final team2RatingValue = team2Rating?.rating ?? 1200;

        // Verify opponent is still ready
        if (team2Data.status != TeamStatus.inQueue) {
          // Clean up stale queue entry
          await doc.reference.delete();
          continue;
        }

        // Check if rating difference is acceptable
        final ratingDifference = (team1RatingValue - team2RatingValue).abs();
        if (ratingDifference > ratingTolerance) {
          Logger.info(
              'Skipping team ${opponent.teamId}: rating difference $ratingDifference > $ratingTolerance');
          continue; // Skip if outside tolerance range
        }

        // Calculate match quality score (lower is better)
        final matchScore = _calculateMatchScore(
          team1Data,
          team2Data,
          teamQueue,
          opponent,
          team1RatingValue,
          team2RatingValue,
        );

        if (matchScore < bestMatchScore) {
          bestMatchScore = matchScore;
          bestMatch = opponent;
          bestMatchRating = team2RatingValue;
        }
      }

      // If found a match, create battle
      if (bestMatch != null) {
        Logger.info(
            'Match found: Team $teamId ($team1RatingValue) vs Team ${bestMatch.teamId} ($bestMatchRating) - Quality: ${bestMatchScore.toStringAsFixed(2)}');

        final battleId = await _createTeamBattle(
          team1Id: teamId,
          team2Id: bestMatch.teamId,
          subject: teamQueue.subject,
          difficulty: teamQueue.difficulty,
          teamSize: teamQueue.teamSize,
        );

        return battleId;
      }

      Logger.info(
          'No suitable match found for team $teamId (tried ${potentialOpponents.docs.length} opponents)');
      return null;
    } catch (e) {
      Logger.error('Error finding match: $e');
      return null;
    }
  }

  /// Calculate match quality score between two teams
  /// Enhanced with skill-based scoring
  double _calculateMatchScore(
    BattleTeam team1,
    BattleTeam team2,
    TeamQueue queue1,
    TeamQueue queue2,
    int rating1,
    int rating2,
  ) {
    double score = 0.0;

    // 1. Rating difference (heavily weighted - most important factor)
    final ratingDiff = (rating1 - rating2).abs();
    score += ratingDiff * 2.0; // Weight: 2.0 (most important)

    // 2. Wait time difference (prefer teams waiting similar time)
    final waitTimeDiff = (queue1.timeInQueue - queue2.timeInQueue).abs();
    score += waitTimeDiff / 60.0; // Normalize to minutes

    // 2. Team type preference (ranked vs casual)
    if (team1.type != team2.type) {
      score += 100.0; // Heavy penalty for mismatched types
    }

    // Note: Primary skill-based matching is handled by rating difference above
    // Additional statistics-based matching can be added here in the future

    return score;
  }

  /// Create a team battle from matched teams
  Future<String> _createTeamBattle({
    required String team1Id,
    required String team2Id,
    required String subject,
    required String difficulty,
    required int teamSize,
  }) async {
    try {
      // Create battle document
      final battleRef = _battlesCollection.doc();
      await battleRef.set({
        'battleId': battleRef.id,
        'team1Id': team1Id,
        'team2Id': team2Id,
        'subject': subject,
        'difficulty': difficulty,
        'teamSize': teamSize,
        'status': 'starting',
        'createdAt': FieldValue.serverTimestamp(),
        'startedAt': null,
        'endedAt': null,
        'team1Score': 0,
        'team2Score': 0,
        'currentQuestionIndex': 0,
        'questions': [], // Will be populated by battle service
      });

      // Remove both teams from queue
      final team1Queue = await _queuesCollection
          .where('teamId', isEqualTo: team1Id)
          .limit(1)
          .get();

      final team2Queue = await _queuesCollection
          .where('teamId', isEqualTo: team2Id)
          .limit(1)
          .get();

      if (team1Queue.docs.isNotEmpty) {
        await team1Queue.docs.first.reference.delete();
      }

      if (team2Queue.docs.isNotEmpty) {
        await team2Queue.docs.first.reference.delete();
      }

      // Update both teams to inBattle status
      await _teamsCollection.doc(team1Id).update({
        'status': TeamStatus.inBattle.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _teamsCollection.doc(team2Id).update({
        'status': TeamStatus.inBattle.name,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Created team battle ${battleRef.id}');
      return battleRef.id;
    } catch (e) {
      Logger.error('Error creating team battle: $e');
      rethrow;
    }
  }

  // ============================================================================
  // QUEUE ANALYTICS
  // ============================================================================

  /// Calculate estimated wait time based on current queue state
  Future<int?> _calculateWaitTime(
    String subject,
    String difficulty,
    int teamSize,
  ) async {
    try {
      // Get current queue length
      final queueLength = await getQueueLength(
        subject: subject,
        difficulty: difficulty,
        teamSize: teamSize,
      );

      if (queueLength == 0) {
        return 30; // Base wait time: 30 seconds
      }

      // Estimate based on queue length
      // Assume ~60 seconds per team ahead in queue
      final estimatedSeconds = 30 + (queueLength * 60);

      // Cap at 10 minutes
      return estimatedSeconds > 600 ? 600 : estimatedSeconds;
    } catch (e) {
      Logger.error('Error calculating wait time: $e');
      return null;
    }
  }

  /// Get queue statistics
  Future<Map<String, dynamic>> getQueueStatistics({
    required String subject,
    required String difficulty,
    required int teamSize,
  }) async {
    try {
      final queues = await _queuesCollection
          .where('subject', isEqualTo: subject)
          .where('difficulty', isEqualTo: difficulty)
          .where('teamSize', isEqualTo: teamSize)
          .get();

      if (queues.docs.isEmpty) {
        return {
          'queueLength': 0,
          'averageWaitTime': 30,
          'oldestQueueTime': 0,
        };
      }

      final now = DateTime.now();
      int totalWaitTime = 0;
      int oldestWaitTime = 0;

      for (var doc in queues.docs) {
        final queue = TeamQueue.fromFirestore(doc);
        final waitTime = now.difference(queue.queuedAt).inSeconds;
        totalWaitTime += waitTime;

        if (waitTime > oldestWaitTime) {
          oldestWaitTime = waitTime;
        }
      }

      final averageWaitTime = totalWaitTime ~/ queues.docs.length;

      return {
        'queueLength': queues.docs.length,
        'averageWaitTime': averageWaitTime,
        'oldestQueueTime': oldestWaitTime,
      };
    } catch (e) {
      Logger.error('Error getting queue statistics: $e');
      return {
        'queueLength': 0,
        'averageWaitTime': 30,
        'oldestQueueTime': 0,
      };
    }
  }

  /// Estimate wait time for a team about to join queue
  Future<int> estimateWaitTime({
    required String subject,
    required String difficulty,
    required int teamSize,
  }) async {
    try {
      final stats = await getQueueStatistics(
        subject: subject,
        difficulty: difficulty,
        teamSize: teamSize,
      );

      final queueLength = stats['queueLength'] as int;
      final averageWaitTime = stats['averageWaitTime'] as int;

      // Base estimate on current queue and historical average
      if (queueLength == 0) {
        return 30; // No queue, expect quick match
      }

      // Use average + buffer for each team ahead
      final estimate = averageWaitTime + (queueLength * 45);

      // Cap at 10 minutes
      return estimate > 600 ? 600 : estimate;
    } catch (e) {
      Logger.error('Error estimating wait time: $e');
      return 60; // Default to 1 minute
    }
  }

  // ============================================================================
  // CLEANUP & MAINTENANCE
  // ============================================================================

  /// Clean up stale queue entries (teams that left/disbanded)
  Future<void> cleanupStaleQueues() async {
    try {
      final queues = await _queuesCollection.get();
      int cleanedUp = 0;

      for (var doc in queues.docs) {
        final queue = TeamQueue.fromFirestore(doc);

        // Check if team still exists and is in correct status
        final teamDoc = await _teamsCollection.doc(queue.teamId).get();

        if (!teamDoc.exists) {
          // Team deleted, remove from queue
          await doc.reference.delete();
          cleanedUp++;
          continue;
        }

        final team = BattleTeam.fromFirestore(teamDoc);

        if (team.status != TeamStatus.inQueue) {
          // Team status changed, remove from queue
          await doc.reference.delete();
          cleanedUp++;
          continue;
        }

        // Check for very old queues (>30 minutes = likely stale)
        if (queue.timeInQueue > 1800) {
          await doc.reference.delete();
          await _teamsCollection.doc(queue.teamId).update({
            'status': TeamStatus.ready.name,
            'updatedAt': FieldValue.serverTimestamp(),
          });
          cleanedUp++;
        }
      }

      if (cleanedUp > 0) {
        Logger.info('Cleaned up $cleanedUp stale queue entries');
      }
    } catch (e) {
      Logger.error('Error cleaning up stale queues: $e');
    }
  }

  // ============================================================================
  // BATTLE RETRIEVAL
  // ============================================================================

  /// Get battle ID for a team that is currently in battle
  /// Returns the battle ID if found, null otherwise
  Future<String?> getBattleForTeam({
    required String teamId,
  }) async {
    try {
      // Query for battles where this team is team1
      final team1Battles = await _battlesCollection
          .where('team1Id', isEqualTo: teamId)
          .where('status', whereIn: ['starting', 'active', 'in_progress'])
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (team1Battles.docs.isNotEmpty) {
        final battleData =
            team1Battles.docs.first.data() as Map<String, dynamic>;
        return battleData['battleId'] as String?;
      }

      // Query for battles where this team is team2
      final team2Battles = await _battlesCollection
          .where('team2Id', isEqualTo: teamId)
          .where('status', whereIn: ['starting', 'active', 'in_progress'])
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (team2Battles.docs.isNotEmpty) {
        final battleData =
            team2Battles.docs.first.data() as Map<String, dynamic>;
        return battleData['battleId'] as String?;
      }

      Logger.info('No active battle found for team $teamId');
      return null;
    } catch (e) {
      Logger.error('Error getting battle for team: $e');
      return null;
    }
  }
}
