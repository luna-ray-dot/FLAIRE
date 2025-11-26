import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/enhanced_battle.dart';
import '../utils/notification_integration.dart';

class TournamentService {
  factory TournamentService() => _instance;
  TournamentService._internal();
  static final TournamentService _instance = TournamentService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String?> createTournament({
    required String name,
    required String description,
    required TournamentType type,
    required int maxParticipants,
    required List<String> materialIds,
    required int questionsPerMatch,
    required BattleDifficulty difficulty,
    required DateTime startDate,
    required DateTime endDate,
    required Map<String, dynamic> prizes,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final tournament = Tournament(
        id: '',
        name: name,
        description: description,
        type: type,
        creatorId: user.uid,
        maxParticipants: maxParticipants,
        materialIds: materialIds,
        questionsPerMatch: questionsPerMatch,
        difficulty: difficulty,
        startDate: startDate,
        endDate: endDate,
        prizes: prizes,
        status: TournamentStatus.registration,
        participants: [],
        matches: [],
        currentRound: 0,
        totalRounds: _calculateTotalRounds(maxParticipants, type),
        createdAt: DateTime.now(),
      );

      final docRef =
          await _firestore.collection('tournaments').add(tournament.toMap());
      await docRef.update({'id': docRef.id});

      // Notify about tournament creation (would typically notify subscribed users)
      // This is a fire-and-forget notification
      _notifyTournamentCreated(
        tournamentId: docRef.id,
        tournamentName: name,
        startDate: startDate,
      );

      return null; // Success
    } catch (e) {
      return 'Failed to create tournament: $e';
    }
  }

  Future<String?> joinTournament(String tournamentId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final tournamentRef =
          _firestore.collection('tournaments').doc(tournamentId);
      final tournamentDoc = await tournamentRef.get();

      if (!tournamentDoc.exists) return 'Tournament not found';

      final tournament = Tournament.fromMap(tournamentDoc.data()!);

      if (tournament.status != TournamentStatus.registration) {
        return 'Tournament registration is closed';
      }

      if (tournament.participants.length >= tournament.maxParticipants) {
        return 'Tournament is full';
      }

      if (tournament.participants.any((p) => p.userId == user.uid)) {
        return 'You are already registered';
      }

      final participant = TournamentParticipant(
        userId: user.uid,
        username: user.displayName ?? 'Anonymous',
        avatarUrl: user.photoURL,
        level: await _getUserLevel(user.uid),
        joinedAt: DateTime.now(),
        wins: 0,
        losses: 0,
        totalScore: 0,
        currentRound: 0,
      );

      await tournamentRef.update({
        'participants': FieldValue.arrayUnion([participant.toMap()])
      });

      return null; // Success
    } catch (e) {
      return 'Failed to join tournament: $e';
    }
  }

  Future<String?> startTournament(String tournamentId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return 'User not authenticated';

      final tournamentRef =
          _firestore.collection('tournaments').doc(tournamentId);
      final tournamentDoc = await tournamentRef.get();

      if (!tournamentDoc.exists) return 'Tournament not found';

      final tournament = Tournament.fromMap(tournamentDoc.data()!);

      if (tournament.creatorId != user.uid) {
        return 'Only the tournament creator can start the tournament';
      }

      if (tournament.status != TournamentStatus.registration) {
        return 'Tournament has already started';
      }

      if (tournament.participants.length < 2) {
        return 'Need at least 2 participants to start';
      }

      // Generate matches for first round
      final matches = _generateMatches(tournament.participants, 1);

      await tournamentRef.update({
        'status': TournamentStatus.active.name,
        'currentRound': 1,
        'matches': matches.map((m) => m.toMap()).toList(),
        'startedAt': DateTime.now(),
      });

      // Notify all participants that tournament has started
      for (final participant in tournament.participants) {
        await NotificationIntegration.tournamentStarting(
          userId: participant.userId,
          tournamentName: tournament.name,
          tournamentId: tournamentId,
          minutesUntilStart: 0, // Starting now
        );
      }

      return null; // Success
    } catch (e) {
      return 'Failed to start tournament: $e';
    }
  }

  Future<String?> completeMatch({
    required String tournamentId,
    required String matchId,
    required Map<String, int> scores,
  }) async {
    try {
      final tournamentRef =
          _firestore.collection('tournaments').doc(tournamentId);
      final tournamentDoc = await tournamentRef.get();

      if (!tournamentDoc.exists) return 'Tournament not found';

      final tournament = Tournament.fromMap(tournamentDoc.data()!);

      if (tournament.status != TournamentStatus.active) {
        return 'Tournament is not active';
      }

      // Find and update match
      final matchIndex = tournament.matches.indexWhere((m) => m.id == matchId);
      if (matchIndex == -1) return 'Match not found';

      final match = tournament.matches[matchIndex];
      if (match.status != MatchStatus.active) return 'Match is not active';

      // Determine winner
      final player1Score = scores[match.player1.userId] ?? 0;
      final String? player2Id = match.player2?.userId;
      final player2Score = player2Id != null ? (scores[player2Id] ?? 0) : 0;

      final bool hasOpponent = match.player2 != null;
      final TournamentParticipant winner =
          !hasOpponent || player1Score >= player2Score
              ? match.player1
              : match.player2!;
      final TournamentParticipant? maybeLoser = !hasOpponent
          ? null
          : (winner.userId == match.player1.userId
              ? match.player2
              : match.player1);

      // Update match
      final updatedMatch = match.copyWith(
        status: MatchStatus.completed,
        winner: winner,
        player1Score: player1Score,
        player2Score: player2Score,
        completedAt: DateTime.now(),
      );

      final updatedMatches = List<TournamentMatch>.from(tournament.matches);
      updatedMatches[matchIndex] = updatedMatch;

      // Update participant stats
      final updatedParticipants =
          List<TournamentParticipant>.from(tournament.participants);

      final winnerIndex =
          updatedParticipants.indexWhere((p) => p.userId == winner.userId);
      if (winnerIndex != -1) {
        updatedParticipants[winnerIndex] =
            updatedParticipants[winnerIndex].copyWith(
          wins: updatedParticipants[winnerIndex].wins + 1,
          totalScore: updatedParticipants[winnerIndex].totalScore +
              (winner.userId == match.player1.userId
                  ? player1Score
                  : player2Score),
        );
      }

      if (maybeLoser != null) {
        final loserIndex = updatedParticipants
            .indexWhere((p) => p.userId == maybeLoser.userId);
        if (loserIndex != -1) {
          updatedParticipants[loserIndex] =
              updatedParticipants[loserIndex].copyWith(
            losses: updatedParticipants[loserIndex].losses + 1,
            totalScore: updatedParticipants[loserIndex].totalScore +
                (maybeLoser.userId == match.player1.userId
                    ? player1Score
                    : player2Score),
          );
        }
      }

      // Check if round is complete
      final roundMatches = updatedMatches
          .where((m) => m.round == tournament.currentRound)
          .toList();
      final completedRoundMatches =
          roundMatches.where((m) => m.status == MatchStatus.completed).toList();

      final bool roundComplete =
          completedRoundMatches.length == roundMatches.length;

      if (roundComplete) {
        // Check if tournament is complete
        if (tournament.currentRound >= tournament.totalRounds) {
          // Tournament complete
          final champion = _determineChampion(updatedParticipants);

          await tournamentRef.update({
            'status': TournamentStatus.completed.name,
            'matches': updatedMatches.map((m) => m.toMap()).toList(),
            'participants': updatedParticipants.map((p) => p.toMap()).toList(),
            'champion': champion.toMap(),
            'completedAt': DateTime.now(),
          });

          // Calculate rewards from prizes map
          final xpReward = (tournament.prizes['xp'] as int?) ?? 500;
          final lpReward = (tournament.prizes['lp'] as int?) ?? 100;

          // Notify the champion
          await NotificationIntegration.tournamentWon(
            userId: champion.userId,
            tournamentName: tournament.name,
            tournamentId: tournamentId,
            xpEarned: xpReward,
            lpEarned: lpReward,
            trophyName: '${tournament.name} Champion',
          );

          // Notify eliminated participants
          for (int i = 0; i < updatedParticipants.length; i++) {
            final participant = updatedParticipants[i];
            if (participant.userId != champion.userId) {
              // Calculate placement based on wins/losses
              final placement = i + 2; // Champion is 1, others are 2+
              final participationXp =
                  50 + (participant.wins * 25); // Base + win bonus
              await NotificationIntegration.tournamentEliminated(
                userId: participant.userId,
                tournamentName: tournament.name,
                tournamentId: tournamentId,
                placement: placement,
                xpEarned: participationXp,
              );
            }
          }
        } else {
          // Generate next round matches
          final nextRound = tournament.currentRound + 1;
          final nextRoundMatches =
              _generateNextRoundMatches(updatedParticipants, nextRound);

          await tournamentRef.update({
            'currentRound': nextRound,
            'matches': [...updatedMatches, ...nextRoundMatches]
                .map((m) => m.toMap())
                .toList(),
            'participants': updatedParticipants.map((p) => p.toMap()).toList(),
          });
        }
      } else {
        // Just update the match
        await tournamentRef.update({
          'matches': updatedMatches.map((m) => m.toMap()).toList(),
          'participants': updatedParticipants.map((p) => p.toMap()).toList(),
        });
      }

      return null; // Success
    } catch (e) {
      return 'Failed to complete match: $e';
    }
  }

  List<TournamentMatch> _generateMatches(
      List<TournamentParticipant> participants, int round) {
    final matches = <TournamentMatch>[];
    final shuffledParticipants = List<TournamentParticipant>.from(participants)
      ..shuffle();

    for (int i = 0; i < shuffledParticipants.length; i += 2) {
      if (i + 1 < shuffledParticipants.length) {
        matches.add(TournamentMatch(
          id: 'match_${DateTime.now().millisecondsSinceEpoch}_$i',
          round: round,
          player1: shuffledParticipants[i],
          player2: shuffledParticipants[i + 1],
          status: MatchStatus.pending,
          battleId: null,
        ));
      } else {
        // Odd number of participants - bye for last player
        matches.add(TournamentMatch(
          id: 'bye_${DateTime.now().millisecondsSinceEpoch}_$i',
          round: round,
          player1: shuffledParticipants[i],
          player2: null, // Bye
          status: MatchStatus.completed,
          battleId: null,
          winner: shuffledParticipants[i],
          player1Score: 100,
          player2Score: 0,
          completedAt: DateTime.now(),
        ));
      }
    }

    return matches;
  }

  List<TournamentMatch> _generateNextRoundMatches(
      List<TournamentParticipant> participants, int round) {
    // For elimination tournaments, winners advance
    final winners = participants.where((p) => p.wins > 0).toList();
    return _generateMatches(winners, round);
  }

  TournamentParticipant _determineChampion(
      List<TournamentParticipant> participants) {
    // Sort by wins, then by total score
    participants.sort((a, b) {
      if (a.wins != b.wins) return b.wins.compareTo(a.wins);
      return b.totalScore.compareTo(a.totalScore);
    });

    return participants.first;
  }

  int _calculateTotalRounds(int participants, TournamentType type) {
    switch (type) {
      case TournamentType.singleElimination:
        return (log(participants) / log(2)).ceil();
      case TournamentType.doubleElimination:
        return ((log(participants) / log(2)).ceil() * 2) - 1;
      case TournamentType.roundRobin:
        return participants - 1;
      case TournamentType.swiss:
        return (log(participants) / log(2)).ceil();
    }
  }

  Future<int> _getUserLevel(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        return userDoc.data()?['level'] ?? 1;
      }
      return 1;
    } catch (e) {
      return 1;
    }
  }

  Future<List<Tournament>> getActiveTournaments({int limit = 20}) async {
    try {
      final snapshot = await _firestore
          .collection('tournaments')
          .where('status', whereIn: [
            TournamentStatus.registration.name,
            TournamentStatus.active.name
          ])
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => Tournament.fromMap(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Tournament>> getUserTournaments(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('tournaments')
          .where('participants', arrayContains: {'userId': userId})
          .orderBy('createdAt', descending: true)
          .limit(20)
          .get();

      return snapshot.docs
          .map((doc) => Tournament.fromMap(doc.data()))
          .toList();
    } catch (e) {
      return [];
    }
  }

  Stream<Tournament> watchTournament(String tournamentId) {
    return _firestore
        .collection('tournaments')
        .doc(tournamentId)
        .snapshots()
        .map((doc) => Tournament.fromMap(doc.data()!));
  }

  /// Notify about tournament creation (fire and forget)
  void _notifyTournamentCreated({
    required String tournamentId,
    required String tournamentName,
    required DateTime startDate,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;

      // Get creator's followers/friends to notify them
      final friendsSnapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('friends')
          .get();

      for (final friendDoc in friendsSnapshot.docs) {
        NotificationIntegration.tournamentCreated(
          userId: friendDoc.id,
          tournamentId: tournamentId,
          tournamentName: tournamentName,
          startTime: startDate,
          participantCount: 0, // Just created, no participants yet
        );
      }
    } catch (e) {
      // Don't rethrow - notifications are non-critical
    }
  }
}

enum TournamentType { singleElimination, doubleElimination, roundRobin, swiss }

enum TournamentStatus { registration, active, completed, cancelled }

enum MatchStatus { pending, active, completed }

class Tournament {
  const Tournament({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.creatorId,
    required this.maxParticipants,
    required this.materialIds,
    required this.questionsPerMatch,
    required this.difficulty,
    required this.startDate,
    required this.endDate,
    required this.prizes,
    required this.status,
    required this.participants,
    required this.matches,
    required this.currentRound,
    required this.totalRounds,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
    this.champion,
  });

  factory Tournament.fromMap(Map<String, dynamic> map) {
    return Tournament(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      type: TournamentType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => TournamentType.singleElimination,
      ),
      creatorId: map['creatorId'] ?? '',
      maxParticipants: map['maxParticipants'] ?? 0,
      materialIds: List<String>.from(map['materialIds'] ?? []),
      questionsPerMatch: map['questionsPerMatch'] ?? 0,
      difficulty: BattleDifficulty.values.firstWhere(
        (e) => e.name == map['difficulty'],
        orElse: () => BattleDifficulty.medium,
      ),
      startDate: (map['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (map['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      prizes: Map<String, dynamic>.from(map['prizes'] ?? {}),
      status: TournamentStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TournamentStatus.registration,
      ),
      participants: (map['participants'] as List<dynamic>?)
              ?.map((p) => TournamentParticipant.fromMap(p))
              .toList() ??
          [],
      matches: (map['matches'] as List<dynamic>?)
              ?.map((m) => TournamentMatch.fromMap(m))
              .toList() ??
          [],
      currentRound: map['currentRound'] ?? 0,
      totalRounds: map['totalRounds'] ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      startedAt: (map['startedAt'] as Timestamp?)?.toDate(),
      completedAt: (map['completedAt'] as Timestamp?)?.toDate(),
      champion: map['champion'] != null
          ? TournamentParticipant.fromMap(map['champion'])
          : null,
    );
  }
  final String id;
  final String name;
  final String description;
  final TournamentType type;
  final String creatorId;
  final int maxParticipants;
  final List<String> materialIds;
  final int questionsPerMatch;
  final BattleDifficulty difficulty;
  final DateTime startDate;
  final DateTime endDate;
  final Map<String, dynamic> prizes;
  final TournamentStatus status;
  final List<TournamentParticipant> participants;
  final List<TournamentMatch> matches;
  final int currentRound;
  final int totalRounds;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final TournamentParticipant? champion;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type.name,
      'creatorId': creatorId,
      'maxParticipants': maxParticipants,
      'materialIds': materialIds,
      'questionsPerMatch': questionsPerMatch,
      'difficulty': difficulty.name,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'prizes': prizes,
      'status': status.name,
      'participants': participants.map((p) => p.toMap()).toList(),
      'matches': matches.map((m) => m.toMap()).toList(),
      'currentRound': currentRound,
      'totalRounds': totalRounds,
      'createdAt': Timestamp.fromDate(createdAt),
      'startedAt': startedAt != null ? Timestamp.fromDate(startedAt!) : null,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'champion': champion?.toMap(),
    };
  }
}

class TournamentParticipant {
  const TournamentParticipant({
    required this.userId,
    required this.username,
    this.avatarUrl,
    required this.level,
    required this.joinedAt,
    required this.wins,
    required this.losses,
    required this.totalScore,
    required this.currentRound,
  });

  factory TournamentParticipant.fromMap(Map<String, dynamic> map) {
    return TournamentParticipant(
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      avatarUrl: map['avatarUrl'],
      level: map['level'] ?? 1,
      joinedAt: (map['joinedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      wins: map['wins'] ?? 0,
      losses: map['losses'] ?? 0,
      totalScore: map['totalScore'] ?? 0,
      currentRound: map['currentRound'] ?? 0,
    );
  }
  final String userId;
  final String username;
  final String? avatarUrl;
  final int level;
  final DateTime joinedAt;
  final int wins;
  final int losses;
  final int totalScore;
  final int currentRound;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'avatarUrl': avatarUrl,
      'level': level,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'wins': wins,
      'losses': losses,
      'totalScore': totalScore,
      'currentRound': currentRound,
    };
  }

  TournamentParticipant copyWith({
    String? userId,
    String? username,
    String? avatarUrl,
    int? level,
    DateTime? joinedAt,
    int? wins,
    int? losses,
    int? totalScore,
    int? currentRound,
  }) {
    return TournamentParticipant(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      level: level ?? this.level,
      joinedAt: joinedAt ?? this.joinedAt,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      totalScore: totalScore ?? this.totalScore,
      currentRound: currentRound ?? this.currentRound,
    );
  }
}

class TournamentMatch {
  const TournamentMatch({
    required this.id,
    required this.round,
    required this.player1,
    this.player2,
    required this.status,
    this.battleId,
    this.winner,
    this.player1Score,
    this.player2Score,
    this.completedAt,
  });

  factory TournamentMatch.fromMap(Map<String, dynamic> map) {
    return TournamentMatch(
      id: map['id'] ?? '',
      round: map['round'] ?? 0,
      player1: TournamentParticipant.fromMap(map['player1']),
      player2: map['player2'] != null
          ? TournamentParticipant.fromMap(map['player2'])
          : null,
      status: MatchStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => MatchStatus.pending,
      ),
      battleId: map['battleId'],
      winner: map['winner'] != null
          ? TournamentParticipant.fromMap(map['winner'])
          : null,
      player1Score: map['player1Score'],
      player2Score: map['player2Score'],
      completedAt: (map['completedAt'] as Timestamp?)?.toDate(),
    );
  }
  final String id;
  final int round;
  final TournamentParticipant player1;
  final TournamentParticipant? player2;
  final MatchStatus status;
  final String? battleId;
  final TournamentParticipant? winner;
  final int? player1Score;
  final int? player2Score;
  final DateTime? completedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'round': round,
      'player1': player1.toMap(),
      'player2': player2?.toMap(),
      'status': status.name,
      'battleId': battleId,
      'winner': winner?.toMap(),
      'player1Score': player1Score,
      'player2Score': player2Score,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    };
  }

  TournamentMatch copyWith({
    String? id,
    int? round,
    TournamentParticipant? player1,
    TournamentParticipant? player2,
    MatchStatus? status,
    String? battleId,
    TournamentParticipant? winner,
    int? player1Score,
    int? player2Score,
    DateTime? completedAt,
  }) {
    return TournamentMatch(
      id: id ?? this.id,
      round: round ?? this.round,
      player1: player1 ?? this.player1,
      player2: player2 ?? this.player2,
      status: status ?? this.status,
      battleId: battleId ?? this.battleId,
      winner: winner ?? this.winner,
      player1Score: player1Score ?? this.player1Score,
      player2Score: player2Score ?? this.player2Score,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}
