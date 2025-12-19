import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/enhanced_battle.dart';
import '../services/notifications/notification_service.dart';
import '../utils/logger.dart';

/// Spectator Notification Service
/// Handles notifications for spectator-related events
class SpectatorNotificationService {
  factory SpectatorNotificationService() => _instance;
  SpectatorNotificationService._internal();
  static final SpectatorNotificationService _instance =
      SpectatorNotificationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Notify user when a friend starts a battle
  Future<void> notifyFriendBattleStarted({
    required String battleId,
    required String friendId,
    required String friendName,
    required String subject,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Check if user follows friend
      final isFollowing = await _isFollowingUser(userId, friendId);
      if (!isFollowing) return;

      await NotificationService.sendNotification(
        userId: userId,
        title: '$friendName is battling!',
        body: 'Watch them compete in $subject',
        type: NotificationType.battleStarted,
        data: {
          'type': 'friend_battle_started',
          'battleId': battleId,
          'friendId': friendId,
          'friendName': friendName,
          'subject': subject,
        },
      );

      Logger.info('Notified $userId about friend battle $battleId');
    } catch (e) {
      Logger.error('Error notifying friend battle: $e');
    }
  }

  /// Notify all friends when user starts a battle
  Future<void> notifyFriendsOfBattle(String battleId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Get battle details
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return;

      final battle = EnhancedBattle.fromMap(battleDoc.data()!);

      // Get user's friends
      final friendsDoc =
          await _firestore.collection('friendships').doc(userId).get();
      final friendIds =
          List<String>.from(friendsDoc.data()?['friendIds'] ?? []);

      // Get user profile
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final username = userDoc.data()?['username'] ?? 'A friend';

      // Notify each friend
      for (final friendId in friendIds) {
        await notifyFriendBattleStarted(
          battleId: battleId,
          friendId: friendId,
          friendName: username,
          subject: battle.subject,
        );
      }
    } catch (e) {
      Logger.error('Error notifying friends: $e');
    }
  }

  /// Notify spectators of an epic moment (close score, perfect answer, etc.)
  Future<void> notifyEpicMoment({
    required String battleId,
    required String title,
    required String description,
    required String momentType,
  }) async {
    try {
      // Get all spectators
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return;

      final spectators = (battleDoc.data()?['spectators'] as List?)
              ?.map((s) => s['userId'] as String)
              .toList() ??
          [];

      // Notify each spectator
      for (final spectatorId in spectators) {
        await NotificationService.sendNotification(
          userId: spectatorId,
          title: title,
          body: description,
          type: NotificationType.tournamentUpdate,
          data: {
            'type': 'epic_moment',
            'battleId': battleId,
            'momentType': momentType,
          },
          priority: NotificationPriority.high,
        );
      }

      Logger.info('Notified ${spectators.length} spectators of epic moment');
    } catch (e) {
      Logger.error('Error notifying epic moment: $e');
    }
  }

  /// Notify spectators when battle ends
  Future<void> notifyBattleEnded({
    required String battleId,
    required String winnerId,
    required String winnerName,
  }) async {
    try {
      // Get all spectators
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return;

      final spectators = (battleDoc.data()?['spectators'] as List?)
              ?.map((s) => s['userId'] as String)
              .toList() ??
          [];

      // Notify each spectator
      for (final spectatorId in spectators) {
        await NotificationService.sendNotification(
          userId: spectatorId,
          title: 'Battle Ended!',
          body: '$winnerName won! Watch the replay now.',
          type: NotificationType.battleEnded,
          data: {
            'type': 'battle_ended',
            'battleId': battleId,
            'winnerId': winnerId,
            'winnerName': winnerName,
          },
        );
      }

      Logger.info('Notified ${spectators.length} spectators of battle end');
    } catch (e) {
      Logger.error('Error notifying battle end: $e');
    }
  }

  /// Notify user about featured battles
  Future<void> notifyFeaturedBattle({
    required String battleId,
    required String reason,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Check if user wants featured battle notifications
      final prefsDoc =
          await _firestore.collection('user_preferences').doc(userId).get();

      final notifyFeatured = prefsDoc.data()?['notifyFeaturedBattles'] ?? true;
      if (!notifyFeatured) return;

      await NotificationService.sendNotification(
        userId: userId,
        title: 'Featured Battle!',
        body: reason,
        type: NotificationType.tournamentUpdate,
        data: {
          'type': 'featured_battle',
          'battleId': battleId,
          'reason': reason,
        },
      );
    } catch (e) {
      Logger.error('Error notifying featured battle: $e');
    }
  }

  /// Notify spectators of a comeback (player closing score gap)
  Future<void> notifyComeback({
    required String battleId,
    required String playerId,
    required String playerName,
    required int scoreDifference,
  }) async {
    try {
      await notifyEpicMoment(
        battleId: battleId,
        title: 'Epic Comeback!',
        description:
            '$playerName is closing the gap! Only $scoreDifference points behind!',
        momentType: 'comeback',
      );
    } catch (e) {
      Logger.error('Error notifying comeback: $e');
    }
  }

  /// Notify spectators of a perfect answer streak
  Future<void> notifyPerfectStreak({
    required String battleId,
    required String playerId,
    required String playerName,
    required int streakCount,
  }) async {
    try {
      await notifyEpicMoment(
        battleId: battleId,
        title: 'Perfect Streak!',
        description:
            '$playerName has answered $streakCount in a row correctly!',
        momentType: 'perfect_streak',
      );
    } catch (e) {
      Logger.error('Error notifying perfect streak: $e');
    }
  }

  /// Notify spectators when battle gets close (score difference < 100)
  Future<void> notifyCloseBattle({
    required String battleId,
    required int scoreDifference,
  }) async {
    try {
      await notifyEpicMoment(
        battleId: battleId,
        title: 'Nail-Biter!',
        description:
            'The score is incredibly close! Only $scoreDifference points apart!',
        momentType: 'close_battle',
      );
    } catch (e) {
      Logger.error('Error notifying close battle: $e');
    }
  }

  /// Check if spectator limit reached
  Future<bool> canJoinAsSpectator(String battleId) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return false;

      final spectators =
          (battleDoc.data()?['spectators'] as List?)?.length ?? 0;
      const maxSpectators = 1000; // Adjust based on needs

      return spectators < maxSpectators;
    } catch (e) {
      Logger.error('Error checking spectator limit: $e');
      return false;
    }
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  Future<bool> _isFollowingUser(String userId, String targetUserId) async {
    try {
      final friendsDoc =
          await _firestore.collection('friendships').doc(userId).get();
      final friendIds =
          List<String>.from(friendsDoc.data()?['friendIds'] ?? []);
      return friendIds.contains(targetUserId);
    } catch (e) {
      return false;
    }
  }
}
