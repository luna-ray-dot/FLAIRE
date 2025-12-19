import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';

/// Social Sharing Service
/// Handles sharing achievements, battle results, milestones, and analytics to activity feed
class SocialSharingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ============================================================================
  // SHARE TO ACTIVITY FEED
  // ============================================================================

  /// Share achievement to activity feed
  Future<String> shareAchievement({
    required String userId,
    required String achievementId,
    required String achievementTitle,
    required String achievementDescription,
    required String achievementIcon,
    String? imageUrl,
  }) async {
    final postRef = _firestore.collection('activity_feed').doc();

    final post = {
      'postId': postRef.id,
      'userId': userId,
      'type': 'achievement',
      'title': 'Unlocked: $achievementTitle',
      'content': achievementDescription,
      'icon': achievementIcon,
      'imageUrl': imageUrl,
      'metadata': {
        'achievementId': achievementId,
        'achievementTitle': achievementTitle,
      },
      'likes': 0,
      'comments': 0,
      'shares': 0,
      'visibility': 'public',
      'createdAt': FieldValue.serverTimestamp(),
    };

    await postRef.set(post);

    // Notify friends
    await _notifyFriends(
        userId, postRef.id, 'unlocked an achievement: $achievementTitle');

    return postRef.id;
  }

  /// Share battle result to activity feed
  Future<String> shareBattleResult({
    required String userId,
    required String battleId,
    required String opponentId,
    required String opponentName,
    required bool won,
    required int userScore,
    required int opponentScore,
    required String battleMode,
  }) async {
    final postRef = _firestore.collection('activity_feed').doc();

    final result = won ? 'Won' : 'Lost';
    final emoji = won ? '🏆' : '⚔️';

    final post = {
      'postId': postRef.id,
      'userId': userId,
      'type': 'battle_result',
      'title': '$emoji $result a battle against $opponentName!',
      'content': 'Score: $userScore - $opponentScore • Mode: $battleMode',
      'icon': emoji,
      'metadata': {
        'battleId': battleId,
        'opponentId': opponentId,
        'opponentName': opponentName,
        'won': won,
        'userScore': userScore,
        'opponentScore': opponentScore,
        'battleMode': battleMode,
      },
      'likes': 0,
      'comments': 0,
      'shares': 0,
      'visibility': 'public',
      'createdAt': FieldValue.serverTimestamp(),
    };

    await postRef.set(post);

    // Notify friends
    await _notifyFriends(
        userId, postRef.id, '$result a battle $userScore-$opponentScore');

    return postRef.id;
  }

  /// Share milestone to activity feed
  Future<String> shareMilestone({
    required String userId,
    required String milestoneType,
    required String title,
    required String description,
    required int value,
    String? icon,
  }) async {
    final postRef = _firestore.collection('activity_feed').doc();

    final post = {
      'postId': postRef.id,
      'userId': userId,
      'type': 'milestone',
      'title': '🎯 $title',
      'content': description,
      'icon': icon ?? '🎯',
      'metadata': {
        'milestoneType': milestoneType,
        'value': value,
      },
      'likes': 0,
      'comments': 0,
      'shares': 0,
      'visibility': 'public',
      'createdAt': FieldValue.serverTimestamp(),
    };

    await postRef.set(post);

    // Notify friends
    await _notifyFriends(userId, postRef.id, 'reached a milestone: $title');

    return postRef.id;
  }

  /// Share analytics insight to activity feed
  Future<String> shareAnalyticsInsight({
    required String userId,
    required String insightType,
    required String title,
    required String description,
    required Map<String, dynamic> metrics,
  }) async {
    final postRef = _firestore.collection('activity_feed').doc();

    final post = {
      'postId': postRef.id,
      'userId': userId,
      'type': 'analytics_insight',
      'title': '📊 $title',
      'content': description,
      'icon': '📊',
      'metadata': {
        'insightType': insightType,
        'metrics': metrics,
      },
      'likes': 0,
      'comments': 0,
      'shares': 0,
      'visibility': 'public',
      'createdAt': FieldValue.serverTimestamp(),
    };

    await postRef.set(post);

    // Notify friends
    await _notifyFriends(userId, postRef.id, 'shared an insight: $title');

    return postRef.id;
  }

  /// Share level up to activity feed
  Future<String> shareLevelUp({
    required String userId,
    required int newLevel,
    required int totalXP,
  }) async {
    final postRef = _firestore.collection('activity_feed').doc();

    final post = {
      'postId': postRef.id,
      'userId': userId,
      'type': 'level_up',
      'title': '⬆️ Leveled up to Level $newLevel!',
      'content': 'Total XP: ${totalXP.toStringAsFixed(0)}',
      'icon': '⬆️',
      'metadata': {
        'newLevel': newLevel,
        'totalXP': totalXP,
      },
      'likes': 0,
      'comments': 0,
      'shares': 0,
      'visibility': 'public',
      'createdAt': FieldValue.serverTimestamp(),
    };

    await postRef.set(post);

    // Notify friends
    await _notifyFriends(userId, postRef.id, 'reached Level $newLevel!');

    return postRef.id;
  }

  /// Share streak milestone
  Future<String> shareStreak({
    required String userId,
    required int streakDays,
    required String streakType,
  }) async {
    final postRef = _firestore.collection('activity_feed').doc();

    final emoji = streakDays >= 100
        ? '🔥🔥🔥'
        : streakDays >= 30
            ? '🔥🔥'
            : '🔥';

    final post = {
      'postId': postRef.id,
      'userId': userId,
      'type': 'streak',
      'title': '$emoji $streakDays Day Streak!',
      'content': 'Maintained a $streakDays day $streakType streak',
      'icon': emoji,
      'metadata': {
        'streakDays': streakDays,
        'streakType': streakType,
      },
      'likes': 0,
      'comments': 0,
      'shares': 0,
      'visibility': 'public',
      'createdAt': FieldValue.serverTimestamp(),
    };

    await postRef.set(post);

    // Notify friends
    await _notifyFriends(
        userId, postRef.id, 'reached a $streakDays day streak!');

    return postRef.id;
  }

  // ============================================================================
  // EXTERNAL SHARING
  // ============================================================================

  /// Share achievement externally (social media, messaging)
  Future<void> shareAchievementExternal({
    required String achievementTitle,
    required String achievementDescription,
    String? imageUrl,
  }) async {
    final text = '''
🏆 Achievement Unlocked!

$achievementTitle

$achievementDescription

Join me on FLAIREmm! 🎓
''';

    if (imageUrl != null) {
      await Share.share(
        text,
        subject: 'Achievement Unlocked: $achievementTitle',
      );
    } else {
      await Share.share(
        text,
        subject: 'Achievement Unlocked: $achievementTitle',
      );
    }
  }

  /// Share battle result externally
  Future<void> shareBattleExternal({
    required String opponentName,
    required bool won,
    required int userScore,
    required int opponentScore,
    required String battleMode,
  }) async {
    final result = won ? 'Won' : 'Lost';
    final emoji = won ? '🏆' : '⚔️';

    final text = '''
$emoji Battle $result!

I $result a $battleMode battle against $opponentName!
Score: $userScore - $opponentScore

Challenge me on FLAIREmm! 🎮
''';

    await Share.share(
      text,
      subject: 'Battle Result',
    );
  }

  /// Share milestone externally
  Future<void> shareMilestoneExternal({
    required String title,
    required String description,
    required int value,
  }) async {
    final text = '''
🎯 Milestone Reached!

$title

$description

Achieved on FLAIREmm! 🎓
''';

    await Share.share(
      text,
      subject: 'Milestone: $title',
    );
  }

  /// Share level up externally
  Future<void> shareLevelUpExternal({
    required int newLevel,
    required int totalXP,
  }) async {
    final text = '''
⬆️ Level Up!

I just reached Level $newLevel!
Total XP: ${totalXP.toStringAsFixed(0)}

Join me on FLAIREmm and level up together! 🎓
''';

    await Share.share(
      text,
      subject: 'Level Up!',
    );
  }

  /// Share analytics summary externally
  Future<void> shareAnalyticsSummaryExternal({
    required double totalRevenue,
    required int totalStudents,
    required double averageRating,
    required String period,
  }) async {
    final text = '''
📊 My Creator Analytics

Period: $period

💰 Revenue: \$${totalRevenue.toStringAsFixed(2)}
👥 Students: $totalStudents
⭐ Rating: ${averageRating.toStringAsFixed(1)}/5.0

Building amazing courses on FLAIREmm! 🎓
''';

    await Share.share(
      text,
      subject: 'My Creator Stats',
    );
  }

  // ============================================================================
  // INTERACTION WITH SHARED POSTS
  // ============================================================================

  /// Like a shared post
  Future<void> likePost(String postId, String userId) async {
    final postRef = _firestore.collection('activity_feed').doc(postId);
    final likeRef = postRef.collection('likes').doc(userId);

    await _firestore.runTransaction((transaction) async {
      final likeDoc = await transaction.get(likeRef);

      if (likeDoc.exists) {
        // Unlike
        transaction.delete(likeRef);
        transaction.update(postRef, {'likes': FieldValue.increment(-1)});
      } else {
        // Like
        transaction.set(likeRef, {
          'userId': userId,
          'likedAt': FieldValue.serverTimestamp(),
        });
        transaction.update(postRef, {'likes': FieldValue.increment(1)});

        // Notify post author
        final postDoc = await transaction.get(postRef);
        if (postDoc.exists) {
          final authorId = postDoc.data()!['userId'] as String;
          if (authorId != userId) {
            await _createNotification(
              userId: authorId,
              type: 'like',
              message: 'Someone liked your post',
              relatedId: postId,
            );
          }
        }
      }
    });
  }

  /// Comment on a shared post
  Future<void> commentOnPost({
    required String postId,
    required String userId,
    required String content,
  }) async {
    final postRef = _firestore.collection('activity_feed').doc(postId);
    final commentRef = postRef.collection('comments').doc();

    await commentRef.set({
      'commentId': commentRef.id,
      'userId': userId,
      'content': content,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await postRef.update({
      'comments': FieldValue.increment(1),
    });

    // Notify post author
    final postDoc = await postRef.get();
    if (postDoc.exists) {
      final authorId = postDoc.data()!['userId'] as String;
      if (authorId != userId) {
        await _createNotification(
          userId: authorId,
          type: 'comment',
          message: 'Someone commented on your post',
          relatedId: postId,
        );
      }
    }
  }

  /// Get comments for a post
  Future<List<Map<String, dynamic>>> getPostComments(String postId) async {
    final snapshot = await _firestore
        .collection('activity_feed')
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  Future<void> _notifyFriends(
      String userId, String postId, String action) async {
    // Get user's friends
    final friendsSnapshot = await _firestore
        .collection('friendships')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'accepted')
        .get();

    final batch = _firestore.batch();

    for (final doc in friendsSnapshot.docs) {
      final friendId = doc.data()['friendId'] as String;

      final notificationRef = _firestore.collection('notifications').doc();
      batch.set(notificationRef, {
        'notificationId': notificationRef.id,
        'userId': friendId,
        'type': 'friend_activity',
        'message': 'Your friend $action',
        'relatedId': postId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> _createNotification({
    required String userId,
    required String type,
    required String message,
    required String relatedId,
  }) async {
    await _firestore.collection('notifications').add({
      'userId': userId,
      'type': type,
      'message': message,
      'relatedId': relatedId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Get activity feed for user (their posts + friends' posts)
  Future<List<Map<String, dynamic>>> getActivityFeed({
    required String userId,
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    // Get user's friends
    final friendsSnapshot = await _firestore
        .collection('friendships')
        .where('userId', isEqualTo: userId)
        .where('status', isEqualTo: 'accepted')
        .get();

    final friendIds = friendsSnapshot.docs
        .map((doc) => doc.data()['friendId'] as String)
        .toList();

    friendIds.add(userId); // Include own posts

    Query query = _firestore
        .collection('activity_feed')
        .where('userId', whereIn: friendIds)
        .where('visibility', isEqualTo: 'public')
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => doc.data() as Map<String, dynamic>)
        .toList();
  }

  /// Get user's shared posts
  Future<List<Map<String, dynamic>>> getUserPosts({
    required String userId,
    int limit = 20,
  }) async {
    final snapshot = await _firestore
        .collection('activity_feed')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  /// Delete a shared post
  Future<void> deletePost(String postId, String userId) async {
    final postRef = _firestore.collection('activity_feed').doc(postId);
    final postDoc = await postRef.get();

    if (!postDoc.exists) {
      throw Exception('Post not found');
    }

    final authorId = postDoc.data()!['userId'] as String;
    if (authorId != userId) {
      throw Exception('Not authorized to delete this post');
    }

    // Delete post and its subcollections
    await postRef.delete();
  }
}
