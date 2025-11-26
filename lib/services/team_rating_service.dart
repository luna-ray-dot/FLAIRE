import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';

/// Enterprise-grade Team Rating Service
///
/// Implements ELO/MMR rating system for skill-based matchmaking.
/// Features:
/// - ELO rating calculation (K-factor: 32)
/// - Skill brackets (Bronze, Silver, Gold, Platinum, Diamond, Master, Grandmaster)
/// - Rating history tracking
/// - Individual member ratings
/// - Team average rating calculation
/// - Rating decay prevention
/// - Provisional rating system (first 10 games)
/// - Rating floor (minimum 100)
/// - Rating volatility tracking
class TeamRatingService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  static final CollectionReference _ratingsRef =
      _firestore.collection('teamRatings');
  static final CollectionReference _ratingHistoryRef =
      _firestore.collection('teamRatingHistory');
  static final CollectionReference _userRatingsRef =
      _firestore.collection('userTeamRatings');

  // ELO Configuration
  static const int _kFactor = 32; // Standard K-factor (higher = more volatile)
  static const int _kFactorProvisional = 48; // Higher K for first 10 games
  static const int _defaultRating = 1200; // Starting rating
  static const int _ratingFloor = 100; // Minimum rating
  static const int _provisionalGamesCount = 10;

  // Skill Brackets (MMR ranges)
  static const Map<String, Map<String, dynamic>> skillBrackets = {
    'bronze': {'min': 0, 'max': 999, 'color': 0xFFCD7F32, 'icon': '🥉'},
    'silver': {'min': 1000, 'max': 1299, 'color': 0xFFC0C0C0, 'icon': '🥈'},
    'gold': {'min': 1300, 'max': 1599, 'color': 0xFFFFD700, 'icon': '🥇'},
    'platinum': {'min': 1600, 'max': 1899, 'color': 0xFFE5E4E2, 'icon': '💎'},
    'diamond': {'min': 1900, 'max': 2199, 'color': 0xFFB9F2FF, 'icon': '💠'},
    'master': {'min': 2200, 'max': 2499, 'color': 0xFF9370DB, 'icon': '👑'},
    'grandmaster': {
      'min': 2500,
      'max': 9999,
      'color': 0xFFFF6347,
      'icon': '🔥'
    },
  };

  /// Initialize team rating
  /// Creates initial rating record for new teams
  Future<void> initializeTeamRating({
    required String teamId,
    required String teamName,
    required int teamSize,
  }) async {
    try {
      final ratingData = {
        'teamId': teamId,
        'teamName': teamName,
        'teamSize': teamSize,
        'rating': _defaultRating,
        'gamesPlayed': 0,
        'wins': 0,
        'losses': 0,
        'winStreak': 0,
        'bestWinStreak': 0,
        'skillBracket': _getSkillBracket(_defaultRating),
        'isProvisional': true,
        'volatility': 0.0,
        'peakRating': _defaultRating,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _ratingsRef.doc(teamId).set(ratingData);

      Logger.info('Initialized rating for team $teamId at $_defaultRating');
    } catch (e) {
      Logger.error('Failed to initialize team rating: $e');
      rethrow;
    }
  }

  /// Get team's current rating
  Future<TeamRating?> getTeamRating(String teamId) async {
    try {
      final doc = await _ratingsRef.doc(teamId).get();

      if (!doc.exists) {
        Logger.info('No rating found for team $teamId');
        return null;
      }

      return TeamRating.fromFirestore(doc.data() as Map<String, dynamic>);
    } catch (e) {
      Logger.error('Failed to get team rating: $e');
      return null;
    }
  }

  /// Watch team rating in real-time
  Stream<TeamRating?> watchTeamRating(String teamId) {
    return _ratingsRef.doc(teamId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return TeamRating.fromFirestore(snapshot.data() as Map<String, dynamic>);
    });
  }

  /// Update ratings after battle completion
  /// Uses ELO formula: New Rating = Old Rating + K * (Actual - Expected)
  Future<void> updateRatingsAfterBattle({
    required String winningTeamId,
    required String losingTeamId,
    required int winningTeamScore,
    required int losingTeamScore,
    required String battleId,
  }) async {
    try {
      // Get both teams' current ratings
      final winningRating = await getTeamRating(winningTeamId);
      final losingRating = await getTeamRating(losingTeamId);

      if (winningRating == null || losingRating == null) {
        Logger.error('Cannot update ratings: Missing rating data');
        return;
      }

      // Calculate expected scores
      final winnerExpected = _calculateExpectedScore(
        winningRating.rating,
        losingRating.rating,
      );
      final loserExpected = 1.0 - winnerExpected;

      // Determine K-factor based on provisional status
      final winnerK =
          winningRating.isProvisional ? _kFactorProvisional : _kFactor;
      final loserK =
          losingRating.isProvisional ? _kFactorProvisional : _kFactor;

      // Calculate score multiplier (dominating wins get bonus)
      final scoreRatio = winningTeamScore / (losingTeamScore + 1);
      final scoreMultiplier =
          (scoreRatio > 2.0) ? 1.15 : 1.0; // 15% bonus for dominating

      // Calculate rating changes
      final winnerChange =
          (winnerK * (1.0 - winnerExpected) * scoreMultiplier).round();
      final loserChange = (loserK * (0.0 - loserExpected)).round();

      // Calculate new ratings (with floor)
      final newWinnerRating =
          (winningRating.rating + winnerChange).clamp(_ratingFloor, 9999);
      final newLoserRating =
          (losingRating.rating + loserChange).clamp(_ratingFloor, 9999);

      // Update winning team
      await _updateTeamRatingAfterWin(
        teamId: winningTeamId,
        oldRating: winningRating.rating,
        newRating: newWinnerRating,
        ratingChange: winnerChange,
        currentStats: winningRating,
        battleId: battleId,
      );

      // Update losing team
      await _updateTeamRatingAfterLoss(
        teamId: losingTeamId,
        oldRating: losingRating.rating,
        newRating: newLoserRating,
        ratingChange: loserChange,
        currentStats: losingRating,
        battleId: battleId,
      );

      Logger.info(
          'Ratings updated: $winningTeamId (+$winnerChange → $newWinnerRating), '
          '$losingTeamId ($loserChange → $newLoserRating)');
    } catch (e) {
      Logger.error('Failed to update ratings after battle: $e');
      rethrow;
    }
  }

  /// Update winning team's rating
  Future<void> _updateTeamRatingAfterWin({
    required String teamId,
    required int oldRating,
    required int newRating,
    required int ratingChange,
    required TeamRating currentStats,
    required String battleId,
  }) async {
    final newWinStreak = currentStats.winStreak + 1;
    final newGamesPlayed = currentStats.gamesPlayed + 1;
    final oldBracket = currentStats.skillBracket;
    final newBracket = _getSkillBracket(newRating);

    final updateData = {
      'rating': newRating,
      'gamesPlayed': newGamesPlayed,
      'wins': currentStats.wins + 1,
      'winStreak': newWinStreak,
      'bestWinStreak': newWinStreak > currentStats.bestWinStreak
          ? newWinStreak
          : currentStats.bestWinStreak,
      'skillBracket': newBracket,
      'isProvisional': newGamesPlayed < _provisionalGamesCount,
      'volatility': _calculateVolatility(ratingChange),
      'peakRating': newRating > currentStats.peakRating
          ? newRating
          : currentStats.peakRating,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _ratingsRef.doc(teamId).update(updateData);

    // Record in history
    await _recordRatingChange(
      teamId: teamId,
      oldRating: oldRating,
      newRating: newRating,
      ratingChange: ratingChange,
      battleId: battleId,
      result: 'win',
    );

    // 🎉 Check for rank up and send notification
    if (oldBracket != newBracket &&
        _isBracketPromotion(oldBracket, newBracket)) {
      await _sendRankUpNotification(
        teamId: teamId,
        oldBracket: oldBracket,
        newBracket: newBracket,
        newRating: newRating,
      );
    }
  }

  /// Check if bracket change is a promotion (not demotion)
  bool _isBracketPromotion(String oldBracket, String newBracket) {
    const bracketOrder = [
      'bronze',
      'silver',
      'gold',
      'platinum',
      'diamond',
      'master',
      'grandmaster'
    ];
    final oldIndex = bracketOrder.indexOf(oldBracket);
    final newIndex = bracketOrder.indexOf(newBracket);
    return newIndex > oldIndex;
  }

  /// Send rank up notification to all team members
  Future<void> _sendRankUpNotification({
    required String teamId,
    required String oldBracket,
    required String newBracket,
    required int newRating,
  }) async {
    try {
      // Get team document to find members
      final teamDoc = await _firestore.collection('teams').doc(teamId).get();
      if (!teamDoc.exists) {
        Logger.warning('Team $teamId not found for rank up notification');
        return;
      }

      final teamData = teamDoc.data()!;
      final List<String> memberIds =
          List<String>.from(teamData['memberIds'] ?? []);

      // Get bracket tier number (1-7)
      const bracketTiers = {
        'bronze': 1,
        'silver': 2,
        'gold': 3,
        'platinum': 4,
        'diamond': 5,
        'master': 6,
        'grandmaster': 7,
      };
      final tierNumber = bracketTiers[newBracket] ?? 1;

      // Format rank names with proper capitalization
      final oldRankName =
          '${oldBracket[0].toUpperCase()}${oldBracket.substring(1)}';
      final newRankName =
          '${newBracket[0].toUpperCase()}${newBracket.substring(1)}';

      // Get perks for new rank
      final perks = _getRankPerks(newBracket);

      // Send notification to each team member
      for (final memberId in memberIds) {
        await NotificationIntegration.rankUp(
          userId: memberId,
          previousRank: oldRankName,
          newRank: '$newRankName ($newRating MMR)',
          newRankTier: tierNumber,
          perks: perks,
        );
      }

      Logger.info(
          'Sent rank up notifications to ${memberIds.length} members for team $teamId → $newRankName');
    } catch (e) {
      Logger.error('Failed to send rank up notification: $e');
    }
  }

  /// Get perks description for a rank
  String? _getRankPerks(String bracket) {
    switch (bracket) {
      case 'silver':
        return 'Profile badge, 10% XP boost';
      case 'gold':
        return 'Gold badge, 15% XP boost, Custom emotes';
      case 'platinum':
        return 'Platinum badge, 20% XP boost, Priority matchmaking';
      case 'diamond':
        return 'Diamond badge, 25% XP boost, Exclusive challenges';
      case 'master':
        return 'Master badge, 30% XP boost, All emotes, Featured profile';
      case 'grandmaster':
        return 'Grandmaster badge, 35% XP boost, All perks, Leaderboard crown';
      default:
        return null;
    }
  }

  /// Update losing team's rating
  Future<void> _updateTeamRatingAfterLoss({
    required String teamId,
    required int oldRating,
    required int newRating,
    required int ratingChange,
    required TeamRating currentStats,
    required String battleId,
  }) async {
    final newGamesPlayed = currentStats.gamesPlayed + 1;

    final updateData = {
      'rating': newRating,
      'gamesPlayed': newGamesPlayed,
      'losses': currentStats.losses + 1,
      'winStreak': 0, // Reset win streak
      'skillBracket': _getSkillBracket(newRating),
      'isProvisional': newGamesPlayed < _provisionalGamesCount,
      'volatility': _calculateVolatility(ratingChange),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _ratingsRef.doc(teamId).update(updateData);

    // Record in history
    await _recordRatingChange(
      teamId: teamId,
      oldRating: oldRating,
      newRating: newRating,
      ratingChange: ratingChange,
      battleId: battleId,
      result: 'loss',
    );
  }

  /// Record rating change in history
  Future<void> _recordRatingChange({
    required String teamId,
    required int oldRating,
    required int newRating,
    required int ratingChange,
    required String battleId,
    required String result,
  }) async {
    final historyEntry = {
      'teamId': teamId,
      'oldRating': oldRating,
      'newRating': newRating,
      'ratingChange': ratingChange,
      'battleId': battleId,
      'result': result,
      'skillBracket': _getSkillBracket(newRating),
      'timestamp': FieldValue.serverTimestamp(),
    };

    await _ratingHistoryRef.add(historyEntry);
  }

  /// Calculate expected score using ELO formula
  /// E(A) = 1 / (1 + 10^((R(B) - R(A)) / 400))
  double _calculateExpectedScore(int ratingA, int ratingB) {
    return 1.0 / (1.0 + pow(10, (ratingB - ratingA) / 400.0));
  }

  /// Calculate rating volatility (how much rating changes)
  double _calculateVolatility(int ratingChange) {
    return ratingChange.abs() / _kFactor.toDouble();
  }

  /// Get skill bracket name from rating
  static String _getSkillBracket(int rating) {
    for (final entry in skillBrackets.entries) {
      final bracket = entry.value;
      if (rating >= bracket['min'] && rating <= bracket['max']) {
        return entry.key;
      }
    }
    return 'bronze'; // Default fallback
  }

  /// Get skill bracket info
  static Map<String, dynamic> getSkillBracketInfo(int rating) {
    final bracketName = _getSkillBracket(rating);
    return {
      'name': bracketName,
      ...skillBrackets[bracketName]!,
    };
  }

  /// Get rating history for team
  Future<List<RatingHistoryEntry>> getRatingHistory({
    required String teamId,
    int limit = 50,
  }) async {
    try {
      final snapshot = await _ratingHistoryRef
          .where('teamId', isEqualTo: teamId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => RatingHistoryEntry.fromFirestore(
              doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Failed to get rating history: $e');
      return [];
    }
  }

  /// Get teams in same skill bracket
  Future<List<String>> getTeamsInBracket({
    required String skillBracket,
    required int teamSize,
    int limit = 50,
  }) async {
    try {
      final snapshot = await _ratingsRef
          .where('skillBracket', isEqualTo: skillBracket)
          .where('teamSize', isEqualTo: teamSize)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      Logger.error('Failed to get teams in bracket: $e');
      return [];
    }
  }

  /// Calculate team's average member rating
  Future<int> calculateTeamAverageRating(List<String> memberIds) async {
    try {
      int totalRating = 0;
      int validMembers = 0;

      for (final memberId in memberIds) {
        final doc = await _userRatingsRef.doc(memberId).get();
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          totalRating += (data['rating'] as int?) ?? _defaultRating;
          validMembers++;
        } else {
          totalRating += _defaultRating; // Use default for new users
          validMembers++;
        }
      }

      return validMembers > 0
          ? (totalRating / validMembers).round()
          : _defaultRating;
    } catch (e) {
      Logger.error('Failed to calculate team average rating: $e');
      return _defaultRating;
    }
  }

  /// Get leaderboard (top teams)
  Future<List<TeamRating>> getLeaderboard({
    int limit = 100,
    int? teamSize,
  }) async {
    try {
      Query query = _ratingsRef.orderBy('rating', descending: true);

      if (teamSize != null) {
        query = query.where('teamSize', isEqualTo: teamSize);
      }

      final snapshot = await query.limit(limit).get();

      return snapshot.docs
          .map((doc) =>
              TeamRating.fromFirestore(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      Logger.error('Failed to get leaderboard: $e');
      return [];
    }
  }

  /// Get team's rank
  Future<int> getTeamRank({
    required String teamId,
    required int rating,
    int? teamSize,
  }) async {
    try {
      Query query = _ratingsRef.where('rating', isGreaterThan: rating);

      if (teamSize != null) {
        query = query.where('teamSize', isEqualTo: teamSize);
      }

      final snapshot = await query.get();

      return snapshot.docs.length + 1; // +1 because rank is 1-indexed
    } catch (e) {
      Logger.error('Failed to get team rank: $e');
      return -1;
    }
  }
}

/// Team Rating Model
class TeamRating {
  final String teamId;
  final String teamName;
  final int teamSize;
  final int rating;
  final int gamesPlayed;
  final int wins;
  final int losses;
  final int winStreak;
  final int bestWinStreak;
  final String skillBracket;
  final bool isProvisional;
  final double volatility;
  final int peakRating;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  TeamRating({
    required this.teamId,
    required this.teamName,
    required this.teamSize,
    required this.rating,
    required this.gamesPlayed,
    required this.wins,
    required this.losses,
    required this.winStreak,
    required this.bestWinStreak,
    required this.skillBracket,
    required this.isProvisional,
    required this.volatility,
    required this.peakRating,
    this.createdAt,
    this.updatedAt,
  });

  // Helper getters
  double get winRate => gamesPlayed > 0 ? wins / gamesPlayed : 0.0;
  int get netWins => wins - losses;

  factory TeamRating.fromFirestore(Map<String, dynamic> data) {
    return TeamRating(
      teamId: data['teamId'] ?? '',
      teamName: data['teamName'] ?? '',
      teamSize: data['teamSize'] ?? 2,
      rating: data['rating'] ?? 1200,
      gamesPlayed: data['gamesPlayed'] ?? 0,
      wins: data['wins'] ?? 0,
      losses: data['losses'] ?? 0,
      winStreak: data['winStreak'] ?? 0,
      bestWinStreak: data['bestWinStreak'] ?? 0,
      skillBracket: data['skillBracket'] ?? 'bronze',
      isProvisional: data['isProvisional'] ?? true,
      volatility: (data['volatility'] ?? 0.0).toDouble(),
      peakRating: data['peakRating'] ?? 1200,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Rating History Entry Model
class RatingHistoryEntry {
  final String teamId;
  final int oldRating;
  final int newRating;
  final int ratingChange;
  final String battleId;
  final String result;
  final String skillBracket;
  final DateTime? timestamp;

  RatingHistoryEntry({
    required this.teamId,
    required this.oldRating,
    required this.newRating,
    required this.ratingChange,
    required this.battleId,
    required this.result,
    required this.skillBracket,
    this.timestamp,
  });

  factory RatingHistoryEntry.fromFirestore(Map<String, dynamic> data) {
    return RatingHistoryEntry(
      teamId: data['teamId'] ?? '',
      oldRating: data['oldRating'] ?? 0,
      newRating: data['newRating'] ?? 0,
      ratingChange: data['ratingChange'] ?? 0,
      battleId: data['battleId'] ?? '',
      result: data['result'] ?? '',
      skillBracket: data['skillBracket'] ?? 'bronze',
      timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
    );
  }
}
