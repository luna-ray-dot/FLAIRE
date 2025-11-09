import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/mention.dart';
import '../utils/logger.dart';

/// Service for managing mentions in group messages
///
/// Provides functionality for:
/// - Creating mention notifications
/// - Marking mentions as read
/// - Streaming mention notifications
/// - Parsing mentions from text
class MentionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Parse mentions from text
  ///
  /// Returns list of Mention objects found in the text
  /// Format: @username or @(display name)
  List<Mention> parseMentions(String text, Map<String, String> userIdToName) {
    final mentions = <Mention>[];
    final pattern = RegExp(r'@(\w+)');
    final matches = pattern.allMatches(text);

    for (final match in matches) {
      final mentionText = match.group(1);
      if (mentionText == null) continue;

      // Find user by name (case-insensitive)
      final userId = userIdToName.entries
          .firstWhere(
            (entry) => entry.value.toLowerCase() == mentionText.toLowerCase(),
            orElse: () => const MapEntry('', ''),
          )
          .key;

      if (userId.isNotEmpty) {
        mentions.add(
          Mention(
            userId: userId,
            userName: userIdToName[userId]!,
            startIndex: match.start,
            length: match.end - match.start,
          ),
        );
      }
    }

    return mentions;
  }

  /// Create mention notifications for mentioned users
  Future<bool> createMentionNotifications({
    required String groupId,
    required String groupName,
    required String messageId,
    required String messageContent,
    required String senderId,
    required String senderName,
    required List<String> mentionedUserIds,
    String messageType = 'message',
    String? threadId,
    String? parentMessageId,
  }) async {
    try {
      final batch = _firestore.batch();

      for (final userId in mentionedUserIds) {
        // Don't notify the sender
        if (userId == senderId) continue;

        final notificationRef = _firestore
            .collection('users')
            .doc(userId)
            .collection('mention_notifications')
            .doc();

        final notification = MentionNotification(
          id: notificationRef.id,
          groupId: groupId,
          groupName: groupName,
          messageId: messageId,
          messageContent: messageContent,
          senderId: senderId,
          senderName: senderName,
          mentionedUserId: userId,
          timestamp: DateTime.now(),
          isRead: false,
          messageType: messageType,
          threadId: threadId,
          parentMessageId: parentMessageId,
        );

        batch.set(notificationRef, notification.toFirestore());
      }

      await batch.commit();
      Logger.info('Created ${mentionedUserIds.length} mention notifications');
      return true;
    } catch (e) {
      Logger.error('Error creating mention notifications: $e');
      return false;
    }
  }

  /// Mark a mention notification as read
  Future<bool> markAsRead({
    required String userId,
    required String notificationId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('mention_notifications')
          .doc(notificationId)
          .update({'isRead': true});

      Logger.info('Mention notification marked as read: $notificationId');
      return true;
    } catch (e) {
      Logger.error('Error marking mention as read: $e');
      return false;
    }
  }

  /// Mark all mention notifications as read for a user
  Future<bool> markAllAsRead({required String userId}) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('mention_notifications')
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();

      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
      Logger.info('Marked all mentions as read for user: $userId');
      return true;
    } catch (e) {
      Logger.error('Error marking all mentions as read: $e');
      return false;
    }
  }

  /// Stream mention notifications for a user
  Stream<List<MentionNotification>> streamMentionNotifications({
    required String userId,
    bool unreadOnly = false,
  }) {
    var query = _firestore
        .collection('users')
        .doc(userId)
        .collection('mention_notifications')
        .orderBy('timestamp', descending: true);

    if (unreadOnly) {
      query = query.where('isRead', isEqualTo: false);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => MentionNotification.fromFirestore(doc))
          .toList();
    });
  }

  /// Get unread mention count for a user
  Future<int> getUnreadMentionCount({required String userId}) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('mention_notifications')
          .where('isRead', isEqualTo: false)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      Logger.error('Error getting unread mention count: $e');
      return 0;
    }
  }

  /// Delete a mention notification
  Future<bool> deleteMentionNotification({
    required String userId,
    required String notificationId,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('mention_notifications')
          .doc(notificationId)
          .delete();

      Logger.info('Mention notification deleted: $notificationId');
      return true;
    } catch (e) {
      Logger.error('Error deleting mention notification: $e');
      return false;
    }
  }

  /// Delete all mention notifications for a user in a group
  Future<bool> deleteMentionNotificationsForGroup({
    required String userId,
    required String groupId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('mention_notifications')
          .where('groupId', isEqualTo: groupId)
          .get();

      final batch = _firestore.batch();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      Logger.info('Deleted all mention notifications for group: $groupId');
      return true;
    } catch (e) {
      Logger.error('Error deleting mention notifications for group: $e');
      return false;
    }
  }

  /// Get group members for mention suggestions
  Future<Map<String, String>> getGroupMembersForMentions({
    required String groupId,
  }) async {
    try {
      // Get group document
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();

      if (!groupDoc.exists) {
        return {};
      }

      final groupData = groupDoc.data()!;
      final memberIds =
          List<String>.from(groupData['memberIds'] as List? ?? []);

      // Fetch member names
      final userIdToName = <String, String>{};

      for (final memberId in memberIds) {
        final userDoc =
            await _firestore.collection('users').doc(memberId).get();

        if (userDoc.exists) {
          final userData = userDoc.data()!;
          userIdToName[memberId] =
              userData['displayName'] as String? ?? 'Unknown';
        }
      }

      return userIdToName;
    } catch (e) {
      Logger.error('Error getting group members for mentions: $e');
      return {};
    }
  }

  /// Search group members by name for mention autocomplete
  Future<List<MapEntry<String, String>>> searchMembersForMention({
    required String groupId,
    required String query,
    int limit = 10,
  }) async {
    try {
      final members = await getGroupMembersForMentions(groupId: groupId);

      if (query.isEmpty) {
        return members.entries.take(limit).toList();
      }

      // Filter by query (case-insensitive)
      final filtered = members.entries
          .where((entry) =>
              entry.value.toLowerCase().contains(query.toLowerCase()))
          .take(limit)
          .toList();

      return filtered;
    } catch (e) {
      Logger.error('Error searching members for mention: $e');
      return [];
    }
  }

  /// Extract user IDs from mentions in text
  List<String> extractMentionedUserIds(List<Mention> mentions) {
    return mentions.map((mention) => mention.userId).toSet().toList();
  }

  /// Format text with mention highlighting
  String formatTextWithMentions(String text, List<Mention> mentions) {
    if (mentions.isEmpty) return text;

    // Sort mentions by startIndex in reverse order
    final sortedMentions = List<Mention>.from(mentions)
      ..sort((a, b) => b.startIndex.compareTo(a.startIndex));

    var formattedText = text;

    for (final mention in sortedMentions) {
      final before = formattedText.substring(0, mention.startIndex);
      final mentionText = formattedText.substring(
        mention.startIndex,
        mention.startIndex + mention.length,
      );
      final after =
          formattedText.substring(mention.startIndex + mention.length);

      // Wrap mention in special markers for highlighting
      formattedText = '$before<mention>$mentionText</mention>$after';
    }

    return formattedText;
  }
}
