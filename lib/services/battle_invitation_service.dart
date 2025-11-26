import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';
import '../models/battle_invitation.dart';

/// Battle invitation service
/// Handles friend invitations, notifications, and deep links
class BattleInvitationService {
  factory BattleInvitationService() => _instance;
  BattleInvitationService._internal();
  static final BattleInvitationService _instance =
      BattleInvitationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Send battle invitation to friends
  Future<String?> sendInvitation({
    required String battleId,
    required List<String> recipientIds,
    String? message,
  }) async {
    try {
      final senderId = _auth.currentUser?.uid;
      if (senderId == null) {
        Logger.error('Cannot send invitation: User not authenticated');
        return null;
      }

      // Get sender info
      final senderDoc =
          await _firestore.collection('users').doc(senderId).get();
      final senderName = senderDoc.data()?['displayName'] ?? 'A friend';

      // Get battle info
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) {
        Logger.error('Battle not found: $battleId');
        return null;
      }

      final battleData = battleDoc.data()!;
      final invitationId = _firestore.collection('battle_invitations').doc().id;

      // Create invitation document
      for (final recipientId in recipientIds) {
        final invitation = BattleInvitation(
          id: invitationId,
          battleId: battleId,
          senderId: senderId,
          senderName: senderName,
          recipientId: recipientId,
          battleSubject: battleData['subject'] ?? 'Battle',
          battleDifficulty: battleData['difficulty'] ?? 'medium',
          message: message,
          status: InvitationStatus.pending,
          sentAt: DateTime.now(),
        );

        await _firestore
            .collection('battle_invitations')
            .doc(invitationId)
            .set(invitation.toMap());

        // Send notification using NotificationIntegration
        await NotificationIntegration.battleInvite(
          recipientId: recipientId,
          challengerName: senderName,
          battleId: battleId,
          battleMode: battleData['mode'] ?? 'classic',
          subject: battleData['subject'],
        );

        Logger.info('Invitation sent to $recipientId for battle $battleId');
      }

      return invitationId;
    } catch (e) {
      Logger.error('Error sending invitation: $e');
      return null;
    }
  }

  /// Send rematch invitation - uses battleRematchRequested notification
  Future<String?> sendRematchInvitation({
    required String battleId,
    required List<String> recipientIds,
    String? message,
  }) async {
    try {
      final senderId = _auth.currentUser?.uid;
      if (senderId == null) {
        Logger.error('Cannot send rematch: User not authenticated');
        return null;
      }

      // Get sender info
      final senderDoc =
          await _firestore.collection('users').doc(senderId).get();
      final senderName = senderDoc.data()?['displayName'] ?? 'A friend';

      // Get battle info
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) {
        Logger.error('Battle not found: $battleId');
        return null;
      }

      final battleData = battleDoc.data()!;
      final invitationId = _firestore.collection('battle_invitations').doc().id;

      // Create invitation document and send rematch notifications
      for (final recipientId in recipientIds) {
        final invitation = BattleInvitation(
          id: invitationId,
          battleId: battleId,
          senderId: senderId,
          senderName: senderName,
          recipientId: recipientId,
          battleSubject: battleData['subject'] ?? 'Battle',
          battleDifficulty: battleData['difficulty'] ?? 'medium',
          message: message ?? 'Rematch challenge! 🎮',
          status: InvitationStatus.pending,
          sentAt: DateTime.now(),
        );

        await _firestore
            .collection('battle_invitations')
            .doc(invitationId)
            .set(invitation.toMap());

        // Send REMATCH notification (different from regular invite)
        await NotificationIntegration.battleRematchRequested(
          recipientId: recipientId,
          challengerName: senderName,
          battleId: battleId,
        );

        Logger.info('Rematch sent to $recipientId for battle $battleId');
      }

      return invitationId;
    } catch (e) {
      Logger.error('Error sending rematch: $e');
      return null;
    }
  }

  /// Accept battle invitation
  Future<bool> acceptInvitation(String invitationId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final invitationDoc = await _firestore
          .collection('battle_invitations')
          .doc(invitationId)
          .get();

      if (!invitationDoc.exists) {
        Logger.error('Invitation not found: $invitationId');
        return false;
      }

      final invitation = BattleInvitation.fromMap(invitationDoc.data()!);

      // Update invitation status
      await _firestore
          .collection('battle_invitations')
          .doc(invitationId)
          .update({
        'status': InvitationStatus.accepted.toString(),
        'respondedAt': FieldValue.serverTimestamp(),
      });

      // Add user to battle
      await _firestore.collection('battles').doc(invitation.battleId).update({
        'participants': FieldValue.arrayUnion([userId]),
      });

      // Get current user's name
      final currentUserDoc =
          await _firestore.collection('users').doc(userId).get();
      final currentUserName =
          currentUserDoc.data()?['displayName'] ?? 'A friend';

      // Notify sender that invitation was accepted
      await NotificationIntegration.battleInviteAccepted(
        challengerId: invitation.senderId,
        opponentName: currentUserName,
        battleId: invitation.battleId,
      );

      Logger.info('Invitation accepted: $invitationId');
      return true;
    } catch (e) {
      Logger.error('Error accepting invitation: $e');
      return false;
    }
  }

  /// Decline battle invitation
  Future<bool> declineInvitation(String invitationId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      // Get invitation details first
      final invitationDoc = await _firestore
          .collection('battle_invitations')
          .doc(invitationId)
          .get();

      if (!invitationDoc.exists) return false;

      final invitation = BattleInvitation.fromMap(invitationDoc.data()!);

      await _firestore
          .collection('battle_invitations')
          .doc(invitationId)
          .update({
        'status': InvitationStatus.declined.toString(),
        'respondedAt': FieldValue.serverTimestamp(),
      });

      // Get current user's name
      final currentUserDoc =
          await _firestore.collection('users').doc(userId).get();
      final currentUserName =
          currentUserDoc.data()?['displayName'] ?? 'A friend';

      // Notify sender that invitation was declined
      await NotificationIntegration.battleInviteDeclined(
        challengerId: invitation.senderId,
        opponentName: currentUserName,
        battleId: invitation.battleId,
      );

      Logger.info('Invitation declined: $invitationId');
      return true;
    } catch (e) {
      Logger.error('Error declining invitation: $e');
      return false;
    }
  }

  /// Get pending invitations for user
  Future<List<BattleInvitation>> getPendingInvitations(String userId) async {
    try {
      final invitations = await _firestore
          .collection('battle_invitations')
          .where('recipientId', isEqualTo: userId)
          .where('status', isEqualTo: InvitationStatus.pending.toString())
          .orderBy('sentAt', descending: true)
          .limit(20)
          .get();

      return invitations.docs
          .map((doc) => BattleInvitation.fromMap(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting pending invitations: $e');
      return [];
    }
  }

  /// Get sent invitations by user
  Future<List<BattleInvitation>> getSentInvitations(String userId) async {
    try {
      final invitations = await _firestore
          .collection('battle_invitations')
          .where('senderId', isEqualTo: userId)
          .orderBy('sentAt', descending: true)
          .limit(20)
          .get();

      return invitations.docs
          .map((doc) => BattleInvitation.fromMap(doc.data()))
          .toList();
    } catch (e) {
      Logger.error('Error getting sent invitations: $e');
      return [];
    }
  }

  /// Stream of pending invitations (real-time updates)
  Stream<List<BattleInvitation>> watchPendingInvitations(String userId) {
    return _firestore
        .collection('battle_invitations')
        .where('recipientId', isEqualTo: userId)
        .where('status', isEqualTo: InvitationStatus.pending.toString())
        .orderBy('sentAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => BattleInvitation.fromMap(doc.data()))
            .toList());
  }

  /// Cancel sent invitation
  Future<bool> cancelInvitation(String invitationId) async {
    try {
      await _firestore
          .collection('battle_invitations')
          .doc(invitationId)
          .update({
        'status': InvitationStatus.cancelled.toString(),
        'respondedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Invitation cancelled: $invitationId');
      return true;
    } catch (e) {
      Logger.error('Error cancelling invitation: $e');
      return false;
    }
  }

  /// Get user's friends list
  Future<List<Map<String, dynamic>>> getFriends(String userId) async {
    try {
      // Get friends from user_relationships
      final relationshipsDoc =
          await _firestore.collection('user_relationships').doc(userId).get();

      if (!relationshipsDoc.exists) return [];

      final friendIds =
          (relationshipsDoc.data()?['friends'] as List?)?.cast<String>() ?? [];

      if (friendIds.isEmpty) return [];

      // Get friend details
      final friends = <Map<String, dynamic>>[];
      for (final friendId in friendIds) {
        final friendDoc =
            await _firestore.collection('users').doc(friendId).get();

        if (friendDoc.exists) {
          final data = friendDoc.data()!;
          friends.add({
            'id': friendId,
            'displayName': data['displayName'] ?? 'Unknown',
            'photoURL': data['photoURL'],
            'status': data['status'] ?? 'offline',
            'lastActive': data['lastActive'],
          });
        }
      }

      return friends;
    } catch (e) {
      Logger.error('Error getting friends: $e');
      return [];
    }
  }

  /// Generate deep link for battle invitation
  String generateInvitationDeepLink({
    required String battleId,
    required String invitationId,
  }) {
    // Format: flaire://battle/invite?battleId=xxx&invitationId=yyy
    return 'flaire://battle/invite?battleId=$battleId&invitationId=$invitationId';
  }

  /// Handle deep link (parse and navigate)
  Future<Map<String, String>?> handleDeepLink(String deepLink) async {
    try {
      final uri = Uri.parse(deepLink);

      if (uri.scheme != 'flaire') return null;
      if (uri.host != 'battle') return null;
      if (uri.path != '/invite') return null;

      final battleId = uri.queryParameters['battleId'];
      final invitationId = uri.queryParameters['invitationId'];

      if (battleId == null || invitationId == null) return null;

      return {
        'battleId': battleId,
        'invitationId': invitationId,
      };
    } catch (e) {
      Logger.error('Error handling deep link: $e');
      return null;
    }
  }

  /// Get invitation statistics
  Future<Map<String, int>> getInvitationStats(String userId) async {
    try {
      // Sent invitations
      final sentSnapshot = await _firestore
          .collection('battle_invitations')
          .where('senderId', isEqualTo: userId)
          .get();

      // Received invitations
      final receivedSnapshot = await _firestore
          .collection('battle_invitations')
          .where('recipientId', isEqualTo: userId)
          .get();

      int sent = sentSnapshot.docs.length;
      int received = receivedSnapshot.docs.length;
      int accepted = 0;
      int declined = 0;
      int pending = 0;

      for (final doc in sentSnapshot.docs) {
        final status = doc.data()['status'] as String?;
        if (status == InvitationStatus.accepted.toString()) accepted++;
        if (status == InvitationStatus.declined.toString()) declined++;
        if (status == InvitationStatus.pending.toString()) pending++;
      }

      return {
        'sent': sent,
        'received': received,
        'accepted': accepted,
        'declined': declined,
        'pending': pending,
      };
    } catch (e) {
      Logger.error('Error getting invitation stats: $e');
      return {};
    }
  }
}
