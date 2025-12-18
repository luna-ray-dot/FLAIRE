import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import '../models/achievement.dart';

/// Service for sharing achievements with friends and on social media
class AchievementSharingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Share achievement as text (simple share)
  Future<void> shareAchievementText({
    required Achievement achievement,
    required String userId,
    required String username,
  }) async {
    try {
      final shareText = _generateShareText(achievement, username);
      await Share.share(
        shareText,
        subject: 'Achievement Unlocked: ${achievement.title}',
      );

      // Log share event
      await _logShareEvent(
        userId: userId,
        achievementId: achievement.id,
        shareType: 'text',
      );
    } catch (e) {
      // Error sharing achievement text
      rethrow;
    }
  }

  /// Share achievement to activity feed (social feed within app)
  Future<void> shareToActivityFeed({
    required Achievement achievement,
    required String userId,
    required String username,
    String? customMessage,
  }) async {
    try {
      // Create activity feed post
      await _firestore.collection('activities').add({
        'userId': userId,
        'username': username,
        'type': 'achievement_unlock',
        'achievementId': achievement.id,
        'achievementTitle': achievement.title,
        'achievementIcon': achievement.icon,
        'achievementCategory': achievement.category,
        'achievementDifficulty': achievement.difficulty,
        'achievementXpReward': achievement.xpReward,
        'customMessage': customMessage,
        'createdAt': FieldValue.serverTimestamp(),
        'likes': 0,
        'comments': 0,
      });

      // Update achievement share count
      await _firestore.collection('achievements').doc(achievement.id).update({
        'shareCount': FieldValue.increment(1),
        'lastSharedAt': FieldValue.serverTimestamp(),
      });

      // Log share event
      await _logShareEvent(
        userId: userId,
        achievementId: achievement.id,
        shareType: 'activity_feed',
      );
    } catch (e) {
      // Error sharing to activity feed
      rethrow;
    }
  }

  /// Share achievement with specific friends
  Future<void> shareWithFriends({
    required Achievement achievement,
    required String userId,
    required String username,
    required List<String> friendIds,
    String? message,
  }) async {
    try {
      // Create notification for each friend
      final batch = _firestore.batch();

      for (final friendId in friendIds) {
        final notificationRef = _firestore.collection('notifications').doc();
        batch.set(notificationRef, {
          'userId': friendId,
          'fromUserId': userId,
          'fromUsername': username,
          'type': 'achievement_shared',
          'achievementId': achievement.id,
          'achievementTitle': achievement.title,
          'achievementIcon': achievement.icon,
          'message': message,
          'createdAt': FieldValue.serverTimestamp(),
          'read': false,
        });
      }

      await batch.commit();

      // Log share event
      await _logShareEvent(
        userId: userId,
        achievementId: achievement.id,
        shareType: 'friends',
        recipientCount: friendIds.length,
      );
    } catch (e) {
      // Error sharing with friends
      rethrow;
    }
  }

  /// Challenge friend based on achievement
  Future<void> challengeFriend({
    required Achievement achievement,
    required String userId,
    required String username,
    required String friendId,
    required String friendName,
    String? message,
  }) async {
    try {
      // Create challenge notification
      await _firestore.collection('notifications').add({
        'userId': friendId,
        'fromUserId': userId,
        'fromUsername': username,
        'type': 'achievement_challenge',
        'achievementId': achievement.id,
        'achievementTitle': achievement.title,
        'achievementIcon': achievement.icon,
        'message': message ?? 'Can you unlock this too?',
        'createdAt': FieldValue.serverTimestamp(),
        'read': false,
      });

      // Create challenge record
      await _firestore.collection('challenges').add({
        'type': 'achievement',
        'challengerId': userId,
        'challengerName': username,
        'challengedId': friendId,
        'challengedName': friendName,
        'achievementId': achievement.id,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(const Duration(days: 7)),
        ),
      });

      // Log challenge event
      await _logShareEvent(
        userId: userId,
        achievementId: achievement.id,
        shareType: 'challenge',
        recipientCount: 1,
      );
    } catch (e) {
      // Error challenging friend
      rethrow;
    }
  }

  /// Get share statistics for an achievement
  Future<Map<String, dynamic>> getShareStats(String achievementId) async {
    try {
      final doc =
          await _firestore.collection('achievements').doc(achievementId).get();

      final data = doc.data();
      return {
        'shareCount': data?['shareCount'] ?? 0,
        'lastSharedAt': data?['lastSharedAt'],
      };
    } catch (e) {
      // Error getting share stats
      return {'shareCount': 0, 'lastSharedAt': null};
    }
  }

  /// Get user's achievement sharing history
  Stream<List<Map<String, dynamic>>> watchUserShares(String userId) {
    return _firestore
        .collection('achievement_shares')
        .where('userId', isEqualTo: userId)
        .orderBy('sharedAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList());
  }

  /// Generate share text for achievement
  String _generateShareText(Achievement achievement, String username) {
    final emoji = _getEmojiForDifficulty(achievement.difficulty);
    final rarity = achievement.difficulty <= 2
        ? 'Common'
        : achievement.difficulty <= 4
            ? 'Rare'
            : 'Legendary';

    return '''
$emoji Achievement Unlocked! $emoji

🏆 ${achievement.title}
📝 ${achievement.description}
⭐ $rarity Achievement
🎁 +${achievement.xpReward} XP

Unlocked by $username on FLAIRE!

#FLAIRE #Achievement #Learning #${achievement.category}
''';
  }

  /// Get emoji based on difficulty
  String _getEmojiForDifficulty(int difficulty) {
    if (difficulty <= 2) return '⚡';
    if (difficulty <= 4) return '🌟';
    return '💎';
  }

  /// Log share event for analytics
  Future<void> _logShareEvent({
    required String userId,
    required String achievementId,
    required String shareType,
    int recipientCount = 0,
  }) async {
    try {
      await _firestore.collection('achievement_shares').add({
        'userId': userId,
        'achievementId': achievementId,
        'shareType': shareType,
        'recipientCount': recipientCount,
        'sharedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Error logging share event
      // Don't throw - logging failure shouldn't break sharing
    }
  }
}
