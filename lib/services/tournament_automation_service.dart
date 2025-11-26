import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';

/// Tournament automation service
/// Handles automatic bracket generation, match scheduling, and tournament progression
class TournamentAutomationService {
  factory TournamentAutomationService() => _instance;
  TournamentAutomationService._internal();
  static final TournamentAutomationService _instance =
      TournamentAutomationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Auto-generate tournament bracket
  Future<Map<String, dynamic>> generateBracket({
    required String tournamentId,
    required TournamentType type,
    required List<String> participantIds,
  }) async {
    try {
      Logger.info('Generating bracket for tournament: $tournamentId');

      switch (type) {
        case TournamentType.singleElimination:
          return await _generateSingleEliminationBracket(
              tournamentId, participantIds);
        case TournamentType.doubleElimination:
          return await _generateDoubleEliminationBracket(
              tournamentId, participantIds);
        case TournamentType.roundRobin:
          return await _generateRoundRobinBracket(tournamentId, participantIds);
        case TournamentType.swiss:
          return await _generateSwissBracket(tournamentId, participantIds);
      }
    } catch (e) {
      Logger.error('Error generating bracket: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Generate single elimination bracket
  Future<Map<String, dynamic>> _generateSingleEliminationBracket(
    String tournamentId,
    List<String> participantIds,
  ) async {
    try {
      // Calculate number of rounds
      final numParticipants = participantIds.length;
      final numRounds = (numParticipants.bitLength - 1);

      // Seed participants
      final seededParticipants =
          await _seedParticipants(tournamentId, participantIds);

      // Create matches for first round
      final matches = <Map<String, dynamic>>[];
      for (int i = 0; i < seededParticipants.length; i += 2) {
        if (i + 1 < seededParticipants.length) {
          final match = await _createMatch(
            tournamentId: tournamentId,
            round: 1,
            matchNumber: (i ~/ 2) + 1,
            participant1: seededParticipants[i],
            participant2: seededParticipants[i + 1],
          );
          matches.add(match);
        } else {
          // Bye - participant advances automatically
          final match = await _createMatch(
            tournamentId: tournamentId,
            round: 1,
            matchNumber: (i ~/ 2) + 1,
            participant1: seededParticipants[i],
            participant2: null,
            isBye: true,
          );
          matches.add(match);
        }
      }

      // Create placeholder matches for later rounds
      for (int round = 2; round <= numRounds; round++) {
        final numMatches = 1 << (numRounds - round); // 2^(rounds - current)
        for (int i = 0; i < numMatches; i++) {
          final match = await _createMatch(
            tournamentId: tournamentId,
            round: round,
            matchNumber: i + 1,
            participant1: null,
            participant2: null,
          );
          matches.add(match);
        }
      }

      return {
        'success': true,
        'type': 'single_elimination',
        'rounds': numRounds,
        'matches': matches,
      };
    } catch (e) {
      Logger.error('Error generating single elimination bracket: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Generate double elimination bracket
  Future<Map<String, dynamic>> _generateDoubleEliminationBracket(
    String tournamentId,
    List<String> participantIds,
  ) async {
    try {
      // Winners bracket
      final winnersMatches = <Map<String, dynamic>>[];

      // Losers bracket
      final losersMatches = <Map<String, dynamic>>[];

      // Seed participants
      final seededParticipants =
          await _seedParticipants(tournamentId, participantIds);

      // Create first round of winners bracket
      for (int i = 0; i < seededParticipants.length; i += 2) {
        if (i + 1 < seededParticipants.length) {
          final match = await _createMatch(
            tournamentId: tournamentId,
            round: 1,
            matchNumber: (i ~/ 2) + 1,
            participant1: seededParticipants[i],
            participant2: seededParticipants[i + 1],
            bracket: 'winners',
          );
          winnersMatches.add(match);
        }
      }

      return {
        'success': true,
        'type': 'double_elimination',
        'winnersMatches': winnersMatches,
        'losersMatches': losersMatches,
      };
    } catch (e) {
      Logger.error('Error generating double elimination bracket: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Generate round robin bracket
  Future<Map<String, dynamic>> _generateRoundRobinBracket(
    String tournamentId,
    List<String> participantIds,
  ) async {
    try {
      final matches = <Map<String, dynamic>>[];
      int matchNumber = 1;

      // Every participant plays every other participant
      for (int i = 0; i < participantIds.length; i++) {
        for (int j = i + 1; j < participantIds.length; j++) {
          final match = await _createMatch(
            tournamentId: tournamentId,
            round: 1,
            matchNumber: matchNumber++,
            participant1: participantIds[i],
            participant2: participantIds[j],
          );
          matches.add(match);
        }
      }

      return {
        'success': true,
        'type': 'round_robin',
        'matches': matches,
        'totalMatches': matches.length,
      };
    } catch (e) {
      Logger.error('Error generating round robin bracket: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Generate Swiss system bracket
  Future<Map<String, dynamic>> _generateSwissBracket(
    String tournamentId,
    List<String> participantIds,
  ) async {
    try {
      // Calculate number of rounds (log2 of participants, rounded up)
      final numRounds = (participantIds.length.bitLength);

      // First round: random pairing
      final matches = <Map<String, dynamic>>[];
      final shuffled = List<String>.from(participantIds)..shuffle();

      for (int i = 0; i < shuffled.length; i += 2) {
        if (i + 1 < shuffled.length) {
          final match = await _createMatch(
            tournamentId: tournamentId,
            round: 1,
            matchNumber: (i ~/ 2) + 1,
            participant1: shuffled[i],
            participant2: shuffled[i + 1],
          );
          matches.add(match);
        }
      }

      return {
        'success': true,
        'type': 'swiss',
        'rounds': numRounds,
        'matches': matches,
      };
    } catch (e) {
      Logger.error('Error generating Swiss bracket: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Seed participants based on skill level
  Future<List<String>> _seedParticipants(
    String tournamentId,
    List<String> participantIds,
  ) async {
    try {
      // Get participant stats
      final participantStats = <Map<String, dynamic>>[];

      for (final participantId in participantIds) {
        final stats = await _getParticipantStats(participantId);
        participantStats.add({
          'participantId': participantId,
          'skillLevel': stats['skillLevel'] ?? 50.0,
          'winRate': stats['winRate'] ?? 0.5,
        });
      }

      // Sort by skill level (highest first)
      participantStats.sort((a, b) =>
          (b['skillLevel'] as double).compareTo(a['skillLevel'] as double));

      // Return seeded list
      return participantStats.map((p) => p['participantId'] as String).toList();
    } catch (e) {
      Logger.error('Error seeding participants: $e');
      return participantIds; // Return unseeded if error
    }
  }

  /// Get participant stats
  Future<Map<String, dynamic>> _getParticipantStats(
      String participantId) async {
    try {
      // Get battle history
      final battles = await _firestore
          .collection('battles')
          .where('participants', arrayContains: participantId)
          .where('status', isEqualTo: 'completed')
          .limit(20)
          .get();

      int wins = 0;
      double totalAccuracy = 0.0;

      for (final doc in battles.docs) {
        final data = doc.data();
        final results = data['results'] as Map<String, dynamic>?;
        if (results != null && results[participantId] != null) {
          final userResult = results[participantId] as Map<String, dynamic>;
          if (userResult['rank'] == 1) wins++;
          totalAccuracy += (userResult['accuracy'] ?? 0.0) as double;
        }
      }

      final winRate =
          battles.docs.isNotEmpty ? wins / battles.docs.length : 0.5;
      final avgAccuracy =
          battles.docs.isNotEmpty ? totalAccuracy / battles.docs.length : 0.7;

      return {
        'skillLevel': (winRate * 50) + (avgAccuracy * 50),
        'winRate': winRate,
        'accuracy': avgAccuracy,
      };
    } catch (e) {
      Logger.error('Error getting participant stats: $e');
      return {'skillLevel': 50.0, 'winRate': 0.5, 'accuracy': 0.7};
    }
  }

  /// Create match
  Future<Map<String, dynamic>> _createMatch({
    required String tournamentId,
    required int round,
    required int matchNumber,
    String? participant1,
    String? participant2,
    bool isBye = false,
    String bracket = 'main',
  }) async {
    try {
      final matchData = {
        'tournamentId': tournamentId,
        'round': round,
        'matchNumber': matchNumber,
        'participant1': participant1,
        'participant2': participant2,
        'bracket': bracket,
        'status': isBye ? 'completed' : 'pending',
        'isBye': isBye,
        'winner': isBye ? participant1 : null,
        'createdAt': FieldValue.serverTimestamp(),
      };

      final matchDoc =
          await _firestore.collection('tournament_matches').add(matchData);

      matchData['matchId'] = matchDoc.id;
      return matchData;
    } catch (e) {
      Logger.error('Error creating match: $e');
      return {};
    }
  }

  /// Auto-schedule tournament matches
  Future<Map<String, dynamic>> scheduleMatches({
    required String tournamentId,
    DateTime? startTime,
    int matchDurationMinutes = 30,
    int breakBetweenMatches = 5,
  }) async {
    try {
      final matches = await _firestore
          .collection('tournament_matches')
          .where('tournamentId', isEqualTo: tournamentId)
          .orderBy('round')
          .orderBy('matchNumber')
          .get();

      final schedule = <String, DateTime>{};
      DateTime currentTime = startTime ?? DateTime.now();

      // Group matches by round
      final matchesByRound = <int, List<DocumentSnapshot>>{};
      for (final match in matches.docs) {
        final round = match.data()['round'] as int;
        matchesByRound.putIfAbsent(round, () => []).add(match);
      }

      // Schedule each round
      for (final round in matchesByRound.keys.toList()..sort()) {
        final roundMatches = matchesByRound[round]!;

        for (final match in roundMatches) {
          // Schedule match
          await match.reference.update({
            'scheduledTime': Timestamp.fromDate(currentTime),
          });

          schedule[match.id] = currentTime;

          // Send notifications to participants
          final matchData = match.data() as Map<String, dynamic>;
          final participant1 = matchData['participant1'];
          final participant2 = matchData['participant2'];

          if (participant1 != null) {
            await _sendMatchNotification(participant1, match.id, currentTime);
          }
          if (participant2 != null) {
            await _sendMatchNotification(participant2, match.id, currentTime);
          }

          // Move to next time slot
          currentTime = currentTime.add(
            Duration(minutes: matchDurationMinutes + breakBetweenMatches),
          );
        }

        // Extra break between rounds
        currentTime = currentTime.add(const Duration(minutes: 15));
      }

      return {
        'success': true,
        'schedule': schedule,
        'totalMatches': matches.docs.length,
      };
    } catch (e) {
      Logger.error('Error scheduling matches: $e');
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Send match notification
  Future<void> _sendMatchNotification(
    String userId,
    String matchId,
    DateTime scheduledTime,
  ) async {
    try {
      // Store in Firestore for persistence
      await _firestore.collection('notifications').add({
        'userId': userId,
        'type': 'match_scheduled',
        'message': 'Your tournament match is scheduled',
        'data': {
          'matchId': matchId,
          'scheduledTime': Timestamp.fromDate(scheduledTime),
        },
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Send push notification via NotificationIntegration
      await NotificationIntegration.tournamentRoundStarted(
        userId: userId,
        tournamentName: 'Tournament Match',
        tournamentId: matchId.split('_').first,
        roundNumber: 1,
        opponentName: 'Your Opponent',
      );
    } catch (e) {
      Logger.error('Error sending match notification: $e');
    }
  }

  /// Progress tournament to next round
  Future<bool> progressToNextRound({
    required String tournamentId,
    required int currentRound,
  }) async {
    try {
      // Get all matches from current round
      final currentRoundMatches = await _firestore
          .collection('tournament_matches')
          .where('tournamentId', isEqualTo: tournamentId)
          .where('round', isEqualTo: currentRound)
          .get();

      // Check if all matches are completed
      for (final match in currentRoundMatches.docs) {
        final status = match.data()['status'];
        if (status != 'completed') {
          Logger.warning(
              'Not all matches in round $currentRound are completed');
          return false;
        }
      }

      // Get tournament type
      final tournamentDoc =
          await _firestore.collection('tournaments').doc(tournamentId).get();
      final tournamentData = tournamentDoc.data() as Map<String, dynamic>;
      final typeStr = tournamentData['type'] as String;

      // Create next round matches based on winners
      if (typeStr == 'single_elimination') {
        await _createNextRoundSingleElimination(
            tournamentId, currentRound, currentRoundMatches.docs);
      } else if (typeStr == 'swiss') {
        await _createNextRoundSwiss(
            tournamentId, currentRound, currentRoundMatches.docs);
      }

      Logger.info(
          'Tournament $tournamentId progressed to round ${currentRound + 1}');
      return true;
    } catch (e) {
      Logger.error('Error progressing to next round: $e');
      return false;
    }
  }

  /// Create next round for single elimination
  Future<void> _createNextRoundSingleElimination(
    String tournamentId,
    int currentRound,
    List<DocumentSnapshot> matches,
  ) async {
    try {
      final winners = <String>[];

      for (final match in matches) {
        final matchData = match.data() as Map<String, dynamic>?;
        final winner = matchData?['winner'] as String?;
        if (winner != null) {
          winners.add(winner);
        }
      }

      // Create matches for next round
      for (int i = 0; i < winners.length; i += 2) {
        if (i + 1 < winners.length) {
          await _createMatch(
            tournamentId: tournamentId,
            round: currentRound + 1,
            matchNumber: (i ~/ 2) + 1,
            participant1: winners[i],
            participant2: winners[i + 1],
          );
        }
      }
    } catch (e) {
      Logger.error('Error creating next round single elimination: $e');
    }
  }

  /// Create next round for Swiss system
  Future<void> _createNextRoundSwiss(
    String tournamentId,
    int currentRound,
    List<DocumentSnapshot> matches,
  ) async {
    try {
      // Get current standings
      final standings = await _calculateSwissStandings(tournamentId);

      // Pair players with similar scores
      final paired = <String>{};
      int matchNumber = 1;

      for (int i = 0; i < standings.length; i++) {
        if (paired.contains(standings[i]['participantId'])) continue;

        // Find best opponent
        for (int j = i + 1; j < standings.length; j++) {
          if (paired.contains(standings[j]['participantId'])) continue;

          await _createMatch(
            tournamentId: tournamentId,
            round: currentRound + 1,
            matchNumber: matchNumber++,
            participant1: standings[i]['participantId'],
            participant2: standings[j]['participantId'],
          );

          paired.add(standings[i]['participantId']);
          paired.add(standings[j]['participantId']);
          break;
        }
      }
    } catch (e) {
      Logger.error('Error creating next round Swiss: $e');
    }
  }

  /// Calculate Swiss standings
  Future<List<Map<String, dynamic>>> _calculateSwissStandings(
      String tournamentId) async {
    try {
      final matches = await _firestore
          .collection('tournament_matches')
          .where('tournamentId', isEqualTo: tournamentId)
          .where('status', isEqualTo: 'completed')
          .get();

      final standings = <String, Map<String, dynamic>>{};

      for (final match in matches.docs) {
        final data = match.data();
        final participant1 = data['participant1'];
        final participant2 = data['participant2'];
        final winner = data['winner'];

        if (participant1 != null) {
          standings.putIfAbsent(
              participant1,
              () => {
                    'participantId': participant1,
                    'wins': 0,
                    'losses': 0,
                  });
          if (winner == participant1) {
            standings[participant1]!['wins'] =
                (standings[participant1]!['wins'] as int) + 1;
          } else {
            standings[participant1]!['losses'] =
                (standings[participant1]!['losses'] as int) + 1;
          }
        }

        if (participant2 != null) {
          standings.putIfAbsent(
              participant2,
              () => {
                    'participantId': participant2,
                    'wins': 0,
                    'losses': 0,
                  });
          if (winner == participant2) {
            standings[participant2]!['wins'] =
                (standings[participant2]!['wins'] as int) + 1;
          } else {
            standings[participant2]!['losses'] =
                (standings[participant2]!['losses'] as int) + 1;
          }
        }
      }

      final standingsList = standings.values.toList();
      standingsList
          .sort((a, b) => (b['wins'] as int).compareTo(a['wins'] as int));

      return standingsList;
    } catch (e) {
      Logger.error('Error calculating Swiss standings: $e');
      return [];
    }
  }

  /// Auto-complete tournament
  Future<bool> completeTournament(String tournamentId) async {
    try {
      final tournamentDoc =
          await _firestore.collection('tournaments').doc(tournamentId).get();

      if (!tournamentDoc.exists) return false;

      // Determine winner
      final winner = await _determineTournamentWinner(tournamentId);

      // Update tournament
      await tournamentDoc.reference.update({
        'status': 'completed',
        'winnerId': winner,
        'completedAt': FieldValue.serverTimestamp(),
      });

      // Distribute prizes
      await _distributePrizes(tournamentId, winner);

      Logger.info('Tournament $tournamentId completed. Winner: $winner');
      return true;
    } catch (e) {
      Logger.error('Error completing tournament: $e');
      return false;
    }
  }

  /// Determine tournament winner
  Future<String?> _determineTournamentWinner(String tournamentId) async {
    try {
      final matches = await _firestore
          .collection('tournament_matches')
          .where('tournamentId', isEqualTo: tournamentId)
          .where('status', isEqualTo: 'completed')
          .orderBy('round', descending: true)
          .limit(1)
          .get();

      if (matches.docs.isEmpty) return null;

      return matches.docs.first.data()['winner'];
    } catch (e) {
      Logger.error('Error determining winner: $e');
      return null;
    }
  }

  /// Distribute prizes
  Future<void> _distributePrizes(String tournamentId, String? winnerId) async {
    try {
      if (winnerId == null) return;

      final tournamentDoc =
          await _firestore.collection('tournaments').doc(tournamentId).get();
      final prizeXP = tournamentDoc.data()?['prizeXP'] ?? 0;

      if (prizeXP > 0) {
        // Award XP to winner
        await _firestore.collection('xp_transactions').add({
          'userId': winnerId,
          'amount': prizeXP,
          'source': 'tournament_win',
          'tournamentId': tournamentId,
          'timestamp': FieldValue.serverTimestamp(),
        });

        Logger.info('Awarded $prizeXP XP to tournament winner: $winnerId');
      }
    } catch (e) {
      Logger.error('Error distributing prizes: $e');
    }
  }
}

/// Tournament type enum
enum TournamentType {
  singleElimination,
  doubleElimination,
  roundRobin,
  swiss,
}
