import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/gamification.dart';
import '../utils/notification_integration.dart';

/// Season Reward Service
///
/// Manages seasonal events and end-of-season rewards:
/// - Creates seasonal events (quarterly, monthly, etc.)
/// - Tracks participant progress throughout the season
/// - Awards rewards based on final rankings when season ends
/// - Sends notifications for season rewards
class SeasonRewardService {
  factory SeasonRewardService() => _instance;
  SeasonRewardService._internal();
  static final SeasonRewardService _instance = SeasonRewardService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get current active season
  Future<SeasonalEvent?> getCurrentSeason() async {
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('seasons')
          .where('startDate', isLessThanOrEqualTo: Timestamp.fromDate(now))
          .where('endDate', isGreaterThan: Timestamp.fromDate(now))
          .where('active', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return SeasonalEvent.fromFirestore(snapshot.docs.first);
    } catch (e) {
      return null;
    }
  }

  /// Get user's season progress
  Future<Map<String, dynamic>> getUserSeasonProgress(
    String userId,
    String seasonId,
  ) async {
    try {
      final doc = await _firestore
          .collection('seasons')
          .doc(seasonId)
          .collection('participants')
          .doc(userId)
          .get();

      if (!doc.exists) {
        return {
          'points': 0,
          'rank': 0,
          'tier': 'Unranked',
        };
      }

      return doc.data() ?? {};
    } catch (e) {
      return {'points': 0, 'rank': 0, 'tier': 'Unranked'};
    }
  }

  /// Update user's season points
  Future<void> updateSeasonPoints({
    required String userId,
    required String seasonId,
    required int pointsDelta,
  }) async {
    try {
      final participantRef = _firestore
          .collection('seasons')
          .doc(seasonId)
          .collection('participants')
          .doc(userId);

      await _firestore.runTransaction((transaction) async {
        final doc = await transaction.get(participantRef);

        if (doc.exists) {
          final currentPoints = doc.data()?['points'] as int? ?? 0;
          transaction.update(participantRef, {
            'points': currentPoints + pointsDelta,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        } else {
          // Get user display name for leaderboard
          final userDoc =
              await _firestore.collection('users').doc(userId).get();
          final displayName = userDoc.data()?['displayName'] ?? 'Player';

          transaction.set(participantRef, {
            'userId': userId,
            'displayName': displayName,
            'points': pointsDelta,
            'joinedAt': FieldValue.serverTimestamp(),
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        }
      });
    } catch (e) {
      // Silently fail
    }
  }

  /// End a season and distribute rewards
  /// Called by Cloud Function when season end date is reached
  static Future<void> endSeasonAndDistributeRewards(String seasonId) async {
    final firestore = FirebaseFirestore.instance;

    try {
      // Get season details
      final seasonDoc =
          await firestore.collection('seasons').doc(seasonId).get();
      if (!seasonDoc.exists) return;

      final seasonData = seasonDoc.data()!;
      final seasonName = seasonData['name'] as String;
      final rewards = seasonData['rewards'] as Map<String, dynamic>? ?? {};

      // Get all participants sorted by points
      final participantsSnapshot = await firestore
          .collection('seasons')
          .doc(seasonId)
          .collection('participants')
          .orderBy('points', descending: true)
          .get();

      // Calculate and distribute rewards
      for (var i = 0; i < participantsSnapshot.docs.length; i++) {
        final participantDoc = participantsSnapshot.docs[i];
        final userId = participantDoc.id;
        final points = participantDoc.data()['points'] as int? ?? 0;
        final rank = i + 1;

        // Determine reward tier based on rank
        final rewardTier =
            _getRewardTier(rank, participantsSnapshot.docs.length);
        final tierRewards = rewards[rewardTier] as Map<String, dynamic>? ?? {};

        final xpReward = tierRewards['xp'] as int? ?? _getDefaultXpReward(rank);
        final lpReward = tierRewards['lp'] as int? ?? _getDefaultLpReward(rank);
        final badgeReward = tierRewards['badge'] as String?;

        // Award rewards to user
        await firestore.collection('users').doc(userId).update({
          'totalXP': FieldValue.increment(xpReward),
          'learningPoints': FieldValue.increment(lpReward),
        });

        // Award badge if applicable
        if (badgeReward != null) {
          await firestore
              .collection('users')
              .doc(userId)
              .collection('badges')
              .doc(badgeReward)
              .set({
            'badgeId': badgeReward,
            'earnedAt': FieldValue.serverTimestamp(),
            'season': seasonId,
          });
        }

        // Send notification
        final rewardDescription =
            _formatRewardDescription(xpReward, lpReward, badgeReward);
        await NotificationIntegration.seasonReward(
          userId: userId,
          seasonName: seasonName,
          finalRank: rank,
          reward: rewardDescription,
          xpEarned: xpReward,
        );

        // Save final ranking
        await participantDoc.reference.update({
          'finalRank': rank,
          'rewardTier': rewardTier,
          'xpRewarded': xpReward,
          'lpRewarded': lpReward,
          'badgeRewarded': badgeReward,
        });
      }

      // Mark season as ended
      await firestore.collection('seasons').doc(seasonId).update({
        'active': false,
        'endedAt': FieldValue.serverTimestamp(),
        'participantCount': participantsSnapshot.docs.length,
      });
    } catch (e) {
      // Log error
    }
  }

  /// Get reward tier based on rank
  static String _getRewardTier(int rank, int totalParticipants) {
    final percentile = (rank / totalParticipants) * 100;

    if (rank == 1) return 'champion';
    if (rank <= 3) return 'top3';
    if (rank <= 10) return 'top10';
    if (percentile <= 10) return 'top10percent';
    if (percentile <= 25) return 'top25percent';
    if (percentile <= 50) return 'top50percent';
    return 'participant';
  }

  /// Get default XP reward based on rank
  static int _getDefaultXpReward(int rank) {
    if (rank == 1) return 5000;
    if (rank <= 3) return 3000;
    if (rank <= 10) return 1500;
    if (rank <= 50) return 500;
    if (rank <= 100) return 250;
    return 100;
  }

  /// Get default LP reward based on rank
  static int _getDefaultLpReward(int rank) {
    if (rank == 1) return 1000;
    if (rank <= 3) return 500;
    if (rank <= 10) return 250;
    if (rank <= 50) return 100;
    if (rank <= 100) return 50;
    return 25;
  }

  /// Format reward description for notification
  static String _formatRewardDescription(int xp, int lp, String? badge) {
    final parts = <String>[];
    if (xp > 0) parts.add('$xp XP');
    if (lp > 0) parts.add('$lp LP');
    if (badge != null) parts.add('$badge Badge');
    return parts.join(', ');
  }

  /// Create a new season (admin function)
  Future<String?> createSeason({
    required String name,
    required String description,
    required String type,
    required int target,
    required DateTime startDate,
    required DateTime endDate,
    required Map<String, dynamic> rewards,
  }) async {
    try {
      final docRef = await _firestore.collection('seasons').add({
        'name': name,
        'description': description,
        'type': type,
        'target': target,
        'startDate': Timestamp.fromDate(startDate),
        'endDate': Timestamp.fromDate(endDate),
        'rewards': rewards,
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return docRef.id;
    } catch (e) {
      return null;
    }
  }

  /// Check for ended seasons and distribute rewards (called by background task)
  static Future<void> checkAndEndExpiredSeasons() async {
    final firestore = FirebaseFirestore.instance;
    final now = DateTime.now();

    try {
      // Find seasons that have ended but not yet processed
      final expiredSnapshot = await firestore
          .collection('seasons')
          .where('endDate', isLessThan: Timestamp.fromDate(now))
          .where('active', isEqualTo: true)
          .get();

      for (final seasonDoc in expiredSnapshot.docs) {
        await endSeasonAndDistributeRewards(seasonDoc.id);
      }
    } catch (e) {
      // Log error
    }
  }
}
