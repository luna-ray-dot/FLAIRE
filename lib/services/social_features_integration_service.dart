import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Social features integration service
/// Manages friends, social graph, activity feeds, and social interactions
class SocialFeaturesIntegrationService {
  factory SocialFeaturesIntegrationService() => _instance;
  SocialFeaturesIntegrationService._internal();
  static final SocialFeaturesIntegrationService _instance =
      SocialFeaturesIntegrationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Send friend request
  Future<bool> sendFriendRequest({
    required String fromUserId,
    required String toUserId,
  }) async {
    try {
      // Check if already friends
      final existingFriendship = await _firestore
          .collection('friendships')
          .where('users', arrayContains: fromUserId)
          .get();

      for (final doc in existingFriendship.docs) {
        final users = List<String>.from(doc.data()['users'] ?? []);
        if (users.contains(toUserId)) {
          Logger.warning('Users are already friends');
          return false;
        }
      }

      // Check if request already exists
      final existingRequest = await _firestore
          .collection('friend_requests')
          .where('fromUserId', isEqualTo: fromUserId)
          .where('toUserId', isEqualTo: toUserId)
          .where('status', isEqualTo: 'pending')
          .get();

      if (existingRequest.docs.isNotEmpty) {
        Logger.warning('Friend request already sent');
        return false;
      }

      // Create friend request
      await _firestore.collection('friend_requests').add({
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Create notification
      await _createNotification(
        userId: toUserId,
        type: 'friend_request',
        message: 'You have a new friend request',
        data: {'fromUserId': fromUserId},
      );

      Logger.info('Friend request sent from $fromUserId to $toUserId');
      return true;
    } catch (e) {
      Logger.error('Error sending friend request: $e');
      return false;
    }
  }

  /// Accept friend request
  Future<bool> acceptFriendRequest({
    required String requestId,
    required String userId,
  }) async {
    try {
      final requestDoc =
          await _firestore.collection('friend_requests').doc(requestId).get();

      if (!requestDoc.exists) {
        Logger.warning('Friend request not found');
        return false;
      }

      final requestData = requestDoc.data() as Map<String, dynamic>;
      final fromUserId = requestData['fromUserId'];
      final toUserId = requestData['toUserId'];

      if (toUserId != userId) {
        Logger.warning('User not authorized to accept this request');
        return false;
      }

      // Create friendship
      await _firestore.collection('friendships').add({
        'users': [fromUserId, toUserId],
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Update request status
      await requestDoc.reference.update({'status': 'accepted'});

      // Create notification
      await _createNotification(
        userId: fromUserId,
        type: 'friend_request_accepted',
        message: 'Your friend request was accepted',
        data: {'userId': toUserId},
      );

      // Add to social graph
      await _updateSocialGraph(fromUserId, toUserId, 'friend');

      Logger.info('Friend request accepted: $requestId');
      return true;
    } catch (e) {
      Logger.error('Error accepting friend request: $e');
      return false;
    }
  }

  /// Reject friend request
  Future<bool> rejectFriendRequest({
    required String requestId,
    required String userId,
  }) async {
    try {
      final requestDoc =
          await _firestore.collection('friend_requests').doc(requestId).get();

      if (!requestDoc.exists) return false;

      final requestData = requestDoc.data() as Map<String, dynamic>;
      if (requestData['toUserId'] != userId) return false;

      await requestDoc.reference.update({'status': 'rejected'});

      Logger.info('Friend request rejected: $requestId');
      return true;
    } catch (e) {
      Logger.error('Error rejecting friend request: $e');
      return false;
    }
  }

  /// Remove friend
  Future<bool> removeFriend({
    required String userId,
    required String friendId,
  }) async {
    try {
      final friendships = await _firestore
          .collection('friendships')
          .where('users', arrayContains: userId)
          .get();

      for (final doc in friendships.docs) {
        final users = List<String>.from(doc.data()['users'] ?? []);
        if (users.contains(friendId)) {
          await doc.reference.delete();
          Logger.info('Friendship removed between $userId and $friendId');
          return true;
        }
      }

      return false;
    } catch (e) {
      Logger.error('Error removing friend: $e');
      return false;
    }
  }

  /// Get friends list
  Future<List<Map<String, dynamic>>> getFriends(String userId) async {
    try {
      final friendships = await _firestore
          .collection('friendships')
          .where('users', arrayContains: userId)
          .get();

      final friends = <Map<String, dynamic>>[];

      for (final doc in friendships.docs) {
        final users = List<String>.from(doc.data()['users'] ?? []);
        final friendId =
            users.firstWhere((id) => id != userId, orElse: () => '');

        if (friendId.isEmpty) continue;

        // Get friend data
        final friendDoc =
            await _firestore.collection('users').doc(friendId).get();
        if (!friendDoc.exists) continue;

        final friendData = friendDoc.data() as Map<String, dynamic>;

        // Get activity status
        final activityDoc =
            await _firestore.collection('user_activity').doc(friendId).get();
        final isOnline =
            activityDoc.exists && (activityDoc.data()?['status'] == 'online');

        friends.add({
          'userId': friendId,
          'displayName': friendData['displayName'] ?? 'Anonymous',
          'photoURL': friendData['photoURL'],
          'isOnline': isOnline,
          'friendshipId': doc.id,
        });
      }

      return friends;
    } catch (e) {
      Logger.error('Error getting friends: $e');
      return [];
    }
  }

  /// Get pending friend requests
  Future<List<Map<String, dynamic>>> getPendingRequests(String userId) async {
    try {
      final requests = await _firestore
          .collection('friend_requests')
          .where('toUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .get();

      final pendingRequests = <Map<String, dynamic>>[];

      for (final doc in requests.docs) {
        final data = doc.data();
        final fromUserId = data['fromUserId'];

        // Get sender data
        final userDoc =
            await _firestore.collection('users').doc(fromUserId).get();
        if (!userDoc.exists) continue;

        final userData = userDoc.data() as Map<String, dynamic>;

        pendingRequests.add({
          'requestId': doc.id,
          'fromUserId': fromUserId,
          'displayName': userData['displayName'] ?? 'Anonymous',
          'photoURL': userData['photoURL'],
          'createdAt': data['createdAt'],
        });
      }

      return pendingRequests;
    } catch (e) {
      Logger.error('Error getting pending requests: $e');
      return [];
    }
  }

  /// Block user
  Future<bool> blockUser({
    required String userId,
    required String blockedUserId,
  }) async {
    try {
      // Remove friendship if exists
      await removeFriend(userId: userId, friendId: blockedUserId);

      // Add to blocked list
      await _firestore.collection('user_blocks').add({
        'userId': userId,
        'blockedUserId': blockedUserId,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info('User $blockedUserId blocked by $userId');
      return true;
    } catch (e) {
      Logger.error('Error blocking user: $e');
      return false;
    }
  }

  /// Unblock user
  Future<bool> unblockUser({
    required String userId,
    required String blockedUserId,
  }) async {
    try {
      final blocks = await _firestore
          .collection('user_blocks')
          .where('userId', isEqualTo: userId)
          .where('blockedUserId', isEqualTo: blockedUserId)
          .get();

      for (final doc in blocks.docs) {
        await doc.reference.delete();
      }

      Logger.info('User $blockedUserId unblocked by $userId');
      return true;
    } catch (e) {
      Logger.error('Error unblocking user: $e');
      return false;
    }
  }

  /// Get activity feed
  Future<List<Map<String, dynamic>>> getActivityFeed({
    required String userId,
    int limit = 50,
  }) async {
    try {
      // Get friends
      final friends = await getFriends(userId);
      final friendIds = friends.map((f) => f['userId'] as String).toList();
      friendIds.add(userId); // Include own activities

      // Get recent activities
      final activities = <Map<String, dynamic>>[];

      // Battle completions
      final battles = await _firestore
          .collection('battles')
          .where('participants', arrayContainsAny: friendIds)
          .where('status', isEqualTo: 'completed')
          .orderBy('completedAt', descending: true)
          .limit(20)
          .get();

      for (final doc in battles.docs) {
        final data = doc.data();
        activities.add({
          'type': 'battle_completed',
          'timestamp': data['completedAt'],
          'data': {
            'battleId': doc.id,
            'participants': data['participants'],
            'winner': data['winnerId'],
          },
        });
      }

      // Quest completions
      final quests = await _firestore
          .collection('user_quest_progress')
          .where('userId', whereIn: friendIds)
          .where('status', isEqualTo: 'completed')
          .orderBy('completedAt', descending: true)
          .limit(20)
          .get();

      for (final doc in quests.docs) {
        final data = doc.data();
        activities.add({
          'type': 'quest_completed',
          'timestamp': data['completedAt'],
          'data': {
            'userId': data['userId'],
            'questId': data['questId'],
            'xpEarned': data['xpEarned'],
          },
        });
      }

      // Achievement unlocks
      final achievements = await _firestore
          .collection('user_achievements')
          .where('userId', whereIn: friendIds)
          .orderBy('unlockedAt', descending: true)
          .limit(20)
          .get();

      for (final doc in achievements.docs) {
        final data = doc.data();
        activities.add({
          'type': 'achievement_unlocked',
          'timestamp': data['unlockedAt'],
          'data': {
            'userId': data['userId'],
            'achievementId': data['achievementId'],
            'achievementName': data['achievementName'],
          },
        });
      }

      // Sort by timestamp
      activities.sort((a, b) {
        final aTime = a['timestamp'] as Timestamp?;
        final bTime = b['timestamp'] as Timestamp?;
        if (aTime == null || bTime == null) return 0;
        return bTime.compareTo(aTime);
      });

      return activities.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting activity feed: $e');
      return [];
    }
  }

  /// Get friend recommendations
  Future<List<Map<String, dynamic>>> getFriendRecommendations({
    required String userId,
    int limit = 10,
  }) async {
    try {
      // Get current friends
      final friends = await getFriends(userId);
      final friendIds = friends.map((f) => f['userId'] as String).toList();
      friendIds.add(userId); // Exclude self

      // Get user's subjects
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      final userSubjects = List<String>.from(userData?['subjects'] ?? []);

      // Find users with similar interests
      final recommendations = <Map<String, dynamic>>[];

      if (userSubjects.isNotEmpty) {
        final similarUsers = await _firestore
            .collection('users')
            .where('subjects', arrayContainsAny: userSubjects)
            .limit(50)
            .get();

        for (final doc in similarUsers.docs) {
          final candidateId = doc.id;

          // Skip if already friends or self
          if (friendIds.contains(candidateId)) continue;

          final candidateData = doc.data();
          final candidateSubjects =
              List<String>.from(candidateData['subjects'] ?? []);

          // Calculate similarity score
          final commonSubjects =
              userSubjects.where((s) => candidateSubjects.contains(s)).length;
          final similarityScore = commonSubjects / userSubjects.length;

          if (similarityScore > 0.3) {
            // Get activity status
            final activityDoc = await _firestore
                .collection('user_activity')
                .doc(candidateId)
                .get();
            final lastActiveTimestamp =
                activityDoc.data()?['lastActive'] as Timestamp?;
            final isActive = lastActiveTimestamp != null &&
                lastActiveTimestamp.toDate().isAfter(
                      DateTime.now().subtract(const Duration(days: 7)),
                    );

            recommendations.add({
              'userId': candidateId,
              'displayName': candidateData['displayName'] ?? 'Anonymous',
              'photoURL': candidateData['photoURL'],
              'commonSubjects': commonSubjects,
              'similarityScore': similarityScore,
              'isActive': isActive,
            });
          }
        }
      }

      // Sort by similarity score
      recommendations.sort((a, b) => (b['similarityScore'] as double)
          .compareTo(a['similarityScore'] as double));

      return recommendations.take(limit).toList();
    } catch (e) {
      Logger.error('Error getting friend recommendations: $e');
      return [];
    }
  }

  /// Invite friend to battle
  Future<bool> inviteFriendToBattle({
    required String userId,
    required String friendId,
    required String subject,
    required String battleDifficulty,
  }) async {
    try {
      // Check if they are friends
      final friends = await getFriends(userId);
      final isFriend = friends.any((f) => f['userId'] == friendId);

      if (!isFriend) {
        Logger.warning('Can only invite friends to battles');
        return false;
      }

      // Create invitation
      await _firestore.collection('battle_invitations').add({
        'fromUserId': userId,
        'toUserId': friendId,
        'subject': subject,
        'difficulty': battleDifficulty,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Create notification
      await _createNotification(
        userId: friendId,
        type: 'battle_invitation',
        message: 'You have been invited to a battle',
        data: {
          'fromUserId': userId,
          'subject': subject,
          'difficulty': battleDifficulty,
        },
      );

      Logger.info('Battle invitation sent from $userId to $friendId');
      return true;
    } catch (e) {
      Logger.error('Error inviting friend to battle: $e');
      return false;
    }
  }

  /// Update social graph
  Future<void> _updateSocialGraph(
    String userId1,
    String userId2,
    String relationship,
  ) async {
    try {
      await _firestore.collection('social_graph').add({
        'userId1': userId1,
        'userId2': userId2,
        'relationship': relationship,
        'createdAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Social graph updated: $userId1 -> $userId2 ($relationship)');
    } catch (e) {
      Logger.error('Error updating social graph: $e');
    }
  }

  /// Create notification
  Future<void> _createNotification({
    required String userId,
    required String type,
    required String message,
    Map<String, dynamic>? data,
  }) async {
    try {
      await _firestore.collection('notifications').add({
        'userId': userId,
        'type': type,
        'message': message,
        'data': data,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      Logger.error('Error creating notification: $e');
    }
  }

  /// Get social stats
  Future<Map<String, dynamic>> getSocialStats(String userId) async {
    try {
      final friends = await getFriends(userId);
      final pendingRequests = await getPendingRequests(userId);

      // Get sent requests
      final sentRequests = await _firestore
          .collection('friend_requests')
          .where('fromUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .get();

      // Get battle invitations
      final invitations = await _firestore
          .collection('battle_invitations')
          .where('toUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .get();

      return {
        'friendCount': friends.length,
        'onlineFriends': friends.where((f) => f['isOnline'] == true).length,
        'pendingRequests': pendingRequests.length,
        'sentRequests': sentRequests.docs.length,
        'battleInvitations': invitations.docs.length,
      };
    } catch (e) {
      Logger.error('Error getting social stats: $e');
      return {};
    }
  }

  /// Search users
  Future<List<Map<String, dynamic>>> searchUsers({
    required String query,
    required String currentUserId,
    int limit = 20,
  }) async {
    try {
      if (query.isEmpty) return [];

      final results = await _firestore
          .collection('users')
          .where('displayName', isGreaterThanOrEqualTo: query)
          .where('displayName', isLessThan: '${query}z')
          .limit(limit)
          .get();

      final users = <Map<String, dynamic>>[];

      for (final doc in results.docs) {
        if (doc.id == currentUserId) continue; // Skip self

        final data = doc.data();
        users.add({
          'userId': doc.id,
          'displayName': data['displayName'] ?? 'Anonymous',
          'photoURL': data['photoURL'],
        });
      }

      return users;
    } catch (e) {
      Logger.error('Error searching users: $e');
      return [];
    }
  }
}
