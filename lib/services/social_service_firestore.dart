import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';
import '../utils/notification_integration.dart';

/// Friend request status
enum FriendRequestStatus {
  pending,
  accepted,
  rejected,
  expired,
}

/// Privacy settings for user profile
enum ProfileVisibility {
  public,
  friendsOnly,
  private,
}

/// Friend request data model
class FriendRequest {
  final String id;
  final String fromUserId;
  final String toUserId;
  FriendRequestStatus status;
  final DateTime createdAt;
  DateTime? respondedAt;

  FriendRequest({
    required this.id,
    required this.fromUserId,
    required this.toUserId,
    this.status = FriendRequestStatus.pending,
    required this.createdAt,
    this.respondedAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'respondedAt':
          respondedAt != null ? Timestamp.fromDate(respondedAt!) : null,
    };
  }

  factory FriendRequest.fromFirestore(String id, Map<String, dynamic> data) {
    return FriendRequest(
      id: id,
      fromUserId: data['fromUserId'] as String,
      toUserId: data['toUserId'] as String,
      status: FriendRequestStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => FriendRequestStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      respondedAt: data['respondedAt'] != null
          ? (data['respondedAt'] as Timestamp).toDate()
          : null,
    );
  }
}

/// Privacy settings model
class PrivacySettings {
  ProfileVisibility profileVisibility;
  bool showXP;
  bool showLevel;
  bool showBattleHistory;
  bool showFriendsList;
  bool allowFriendRequests;
  bool showActivityFeed;

  PrivacySettings({
    this.profileVisibility = ProfileVisibility.public,
    this.showXP = true,
    this.showLevel = true,
    this.showBattleHistory = true,
    this.showFriendsList = true,
    this.allowFriendRequests = true,
    this.showActivityFeed = true,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'profileVisibility': profileVisibility.name,
      'showXP': showXP,
      'showLevel': showLevel,
      'showBattleHistory': showBattleHistory,
      'showFriendsList': showFriendsList,
      'allowFriendRequests': allowFriendRequests,
      'showActivityFeed': showActivityFeed,
    };
  }

  factory PrivacySettings.fromFirestore(Map<String, dynamic> data) {
    return PrivacySettings(
      profileVisibility: ProfileVisibility.values.firstWhere(
        (e) => e.name == data['profileVisibility'],
        orElse: () => ProfileVisibility.public,
      ),
      showXP: data['showXP'] ?? true,
      showLevel: data['showLevel'] ?? true,
      showBattleHistory: data['showBattleHistory'] ?? true,
      showFriendsList: data['showFriendsList'] ?? true,
      allowFriendRequests: data['allowFriendRequests'] ?? true,
      showActivityFeed: data['showActivityFeed'] ?? true,
    );
  }
}

/// User profile data model
class UserProfile {
  final String userId;
  String username;
  String? avatarUrl;
  int xp;
  int level;
  Map<String, dynamic> stats;
  final DateTime created;
  PrivacySettings privacySettings;
  bool isOnline;
  DateTime? lastSeen;
  List<String> blockedUsers;

  UserProfile({
    required this.userId,
    required this.username,
    this.avatarUrl,
    this.xp = 0,
    this.level = 1,
    Map<String, dynamic>? stats,
    required this.created,
    PrivacySettings? privacySettings,
    this.isOnline = false,
    this.lastSeen,
    List<String>? blockedUsers,
  })  : stats = stats ?? {},
        privacySettings = privacySettings ?? PrivacySettings(),
        blockedUsers = blockedUsers ?? [];

  Map<String, dynamic> toFirestore() {
    return {
      'username': username,
      'avatarUrl': avatarUrl,
      'xp': xp,
      'level': level,
      'stats': stats,
      'created': Timestamp.fromDate(created),
      'privacySettings': privacySettings.toFirestore(),
      'isOnline': isOnline,
      'lastSeen': lastSeen != null ? Timestamp.fromDate(lastSeen!) : null,
      'blockedUsers': blockedUsers,
    };
  }

  factory UserProfile.fromFirestore(String userId, Map<String, dynamic> data) {
    return UserProfile(
      userId: userId,
      username: data['username'] as String,
      avatarUrl: data['avatarUrl'] as String?,
      xp: data['xp'] as int? ?? 0,
      level: data['level'] as int? ?? 1,
      stats: Map<String, dynamic>.from(data['stats'] ?? {}),
      created: (data['created'] as Timestamp).toDate(),
      privacySettings: data['privacySettings'] != null
          ? PrivacySettings.fromFirestore(data['privacySettings'])
          : PrivacySettings(),
      isOnline: data['isOnline'] as bool? ?? false,
      lastSeen: data['lastSeen'] != null
          ? (data['lastSeen'] as Timestamp).toDate()
          : null,
      blockedUsers: List<String>.from(data['blockedUsers'] ?? []),
    );
  }
}

/// Activity post data model
class ActivityPost {
  final String id;
  final String userId;
  final String content;
  final String? imageUrl;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  int likes;
  final List<String> likedBy;

  ActivityPost({
    required this.id,
    required this.userId,
    required this.content,
    this.imageUrl,
    this.metadata,
    required this.createdAt,
    this.likes = 0,
    List<String>? likedBy,
  }) : likedBy = likedBy ?? [];

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'content': content,
      'imageUrl': imageUrl,
      'metadata': metadata,
      'createdAt': Timestamp.fromDate(createdAt),
      'likes': likes,
      'likedBy': likedBy,
    };
  }

  factory ActivityPost.fromFirestore(String id, Map<String, dynamic> data) {
    return ActivityPost(
      id: id,
      userId: data['userId'] as String,
      content: data['content'] as String,
      imageUrl: data['imageUrl'] as String?,
      metadata: data['metadata'] as Map<String, dynamic>?,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      likes: data['likes'] as int? ?? 0,
      likedBy: List<String>.from(data['likedBy'] ?? []),
    );
  }
}

/// Social Service with Firestore Integration - Manages social features and user connections
class SocialServiceFirestore implements Disposable {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Rate limiting
  final Map<String, DateTime> _lastFriendRequestTime = {};
  static const Duration _friendRequestCooldown = Duration(hours: 1);
  static const Duration _friendRequestExpiration = Duration(days: 30);

  // Collections
  CollectionReference get _friendRequestsCollection =>
      _firestore.collection('friend_requests');
  CollectionReference get _friendshipsCollection =>
      _firestore.collection('friendships');
  CollectionReference get _userProfilesCollection =>
      _firestore.collection('user_profiles');
  CollectionReference get _activityFeedCollection =>
      _firestore.collection('activity_feed');
  CollectionReference get _blockedUsersCollection =>
      _firestore.collection('blocked_users');

  SocialServiceFirestore();

  /// Sanitize user input to prevent XSS
  String _sanitize(String input) {
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '') // Strip HTML
        .replaceAll(RegExp(r'''[<>"']'''), '') // Remove dangerous chars
        .trim();
  }

  /// Check if username is appropriate (no banned words)
  bool _isAppropriateUsername(String username) {
    final bannedWords = [
      'admin',
      'moderator',
      'system',
      'support'
    ]; // Expand this list
    final lowerUsername = username.toLowerCase();
    return !bannedWords.any((word) => lowerUsername.contains(word));
  }

  /// Rate limiting check for friend requests
  bool _canSendFriendRequest(String userId) {
    final lastRequestTime = _lastFriendRequestTime[userId];
    if (lastRequestTime == null) return true;

    final timeSinceLastRequest = DateTime.now().difference(lastRequestTime);
    return timeSinceLastRequest >= _friendRequestCooldown;
  }

  /// Check if user is blocked
  Future<bool> isBlocked(String userId, String targetUserId) async {
    final doc =
        await _blockedUsersCollection.doc('${userId}_$targetUserId').get();
    return doc.exists;
  }

  /// Block a user
  Future<void> blockUser(String userId, String blockedUserId) async {
    debugPrint('SocialService: User $userId blocking $blockedUserId');

    if (userId == blockedUserId) {
      throw Exception('Cannot block yourself');
    }

    await _firestore.runTransaction((transaction) async {
      // Add to blocked list
      final blockDoc = _blockedUsersCollection.doc('${userId}_$blockedUserId');
      transaction.set(blockDoc, {
        'blockerId': userId,
        'blockedId': blockedUserId,
        'blockedAt': FieldValue.serverTimestamp(),
      });

      // Remove friendship if exists
      final friendship1 =
          _friendshipsCollection.doc('${userId}_$blockedUserId');
      final friendship2 =
          _friendshipsCollection.doc('${blockedUserId}_$userId');

      transaction.delete(friendship1);
      transaction.delete(friendship2);

      // Reject any pending friend requests
      final requests = await _friendRequestsCollection
          .where('fromUserId', isEqualTo: blockedUserId)
          .where('toUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .get();

      for (final doc in requests.docs) {
        transaction.update(doc.reference, {
          'status': 'rejected',
          'respondedAt': FieldValue.serverTimestamp(),
        });
      }
    });

    debugPrint('SocialService: User $blockedUserId has been blocked');
  }

  /// Unblock a user
  Future<void> unblockUser(String userId, String blockedUserId) async {
    await _blockedUsersCollection.doc('${userId}_$blockedUserId').delete();
    debugPrint('SocialService: User $blockedUserId has been unblocked');
  }

  /// Get list of blocked users
  Future<List<String>> getBlockedUsers(String userId) async {
    final snapshot = await _blockedUsersCollection
        .where('blockerId', isEqualTo: userId)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['blockedId'] as String;
    }).toList();
  }

  /// Send a friend request with transaction protection
  Future<String> sendFriendRequest(String fromUserId, String toUserId) async {
    debugPrint(
        'SocialService: Sending friend request from $fromUserId to $toUserId');

    if (fromUserId == toUserId) {
      throw Exception('Cannot send friend request to yourself');
    }

    // Rate limiting check
    if (!_canSendFriendRequest(fromUserId)) {
      throw Exception(
          'Too many friend requests. Please wait before sending more.');
    }

    // Check if blocked
    final isBlockedByTarget = await isBlocked(toUserId, fromUserId);
    final hasBlockedTarget = await isBlocked(fromUserId, toUserId);

    if (isBlockedByTarget || hasBlockedTarget) {
      throw Exception('Cannot send friend request to this user');
    }

    // Check target's privacy settings
    final targetProfile = await getUserProfile(toUserId);
    if (targetProfile != null &&
        !targetProfile.privacySettings.allowFriendRequests) {
      throw Exception('This user is not accepting friend requests');
    }

    String? requestId;

    await _firestore.runTransaction((transaction) async {
      // Check if already friends
      final friendship1 = await transaction
          .get(_friendshipsCollection.doc('${fromUserId}_$toUserId'));
      final friendship2 = await transaction
          .get(_friendshipsCollection.doc('${toUserId}_$fromUserId'));

      if (friendship1.exists || friendship2.exists) {
        throw Exception('Users are already friends');
      }

      // Check for existing pending request in both directions
      final existingAB = await _friendRequestsCollection
          .where('fromUserId', isEqualTo: fromUserId)
          .where('toUserId', isEqualTo: toUserId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      final existingBA = await _friendRequestsCollection
          .where('fromUserId', isEqualTo: toUserId)
          .where('toUserId', isEqualTo: fromUserId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (existingAB.docs.isNotEmpty) {
        throw Exception('Friend request already sent');
      }

      // If bidirectional request exists, auto-accept
      if (existingBA.docs.isNotEmpty) {
        final bidirectionalRequestRef = existingBA.docs.first.reference;
        transaction.update(bidirectionalRequestRef, {
          'status': 'accepted',
          'respondedAt': FieldValue.serverTimestamp(),
        });

        // Create friendships
        transaction.set(
          _friendshipsCollection.doc('${fromUserId}_$toUserId'),
          {
            'userId': fromUserId,
            'friendId': toUserId,
            'createdAt': FieldValue.serverTimestamp(),
          },
        );
        transaction.set(
          _friendshipsCollection.doc('${toUserId}_$fromUserId'),
          {
            'userId': toUserId,
            'friendId': fromUserId,
            'createdAt': FieldValue.serverTimestamp(),
          },
        );

        requestId = existingBA.docs.first.id;
        return;
      }

      // Create new friend request
      final newRequestRef = _friendRequestsCollection.doc();
      requestId = newRequestRef.id;

      transaction.set(newRequestRef, {
        'fromUserId': fromUserId,
        'toUserId': toUserId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
        'respondedAt': null,
      });
    });

    // Update rate limiting
    _lastFriendRequestTime[fromUserId] = DateTime.now();

    // Get sender's name for notification
    final senderProfile = await getUserProfile(fromUserId);
    final senderName = senderProfile?.username ?? 'Someone';

    // Send friend request notification
    await NotificationIntegration.friendRequest(
      userId: toUserId,
      fromUserName: senderName,
      fromUserId: fromUserId,
    );

    return requestId!;
  }

  /// Accept a friend request
  Future<void> acceptFriendRequest(String requestId) async {
    debugPrint('SocialService: Accepting friend request: $requestId');

    await _firestore.runTransaction((transaction) async {
      final requestDoc =
          await transaction.get(_friendRequestsCollection.doc(requestId));

      if (!requestDoc.exists) {
        throw Exception('Friend request not found');
      }

      final data = requestDoc.data() as Map<String, dynamic>;
      final status = data['status'] as String;

      if (status != 'pending') {
        throw Exception('Friend request already processed');
      }

      final fromUserId = data['fromUserId'] as String;
      final toUserId = data['toUserId'] as String;

      // Update request status
      transaction.update(requestDoc.reference, {
        'status': 'accepted',
        'respondedAt': FieldValue.serverTimestamp(),
      });

      // Create bidirectional friendship
      transaction.set(
        _friendshipsCollection.doc('${fromUserId}_$toUserId'),
        {
          'userId': fromUserId,
          'friendId': toUserId,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
      transaction.set(
        _friendshipsCollection.doc('${toUserId}_$fromUserId'),
        {
          'userId': toUserId,
          'friendId': fromUserId,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    });

    // Get request data for notification
    final requestDoc = await _friendRequestsCollection.doc(requestId).get();
    final data = requestDoc.data() as Map<String, dynamic>;
    final fromUserId = data['fromUserId'] as String;
    final toUserId = data['toUserId'] as String;

    // Notify the original requester that their request was accepted
    final accepterProfile = await getUserProfile(toUserId);
    final accepterName = accepterProfile?.username ?? 'Someone';

    await NotificationIntegration.friendRequestAccepted(
      userId: fromUserId,
      friendName: accepterName,
      friendId: toUserId,
    );

    debugPrint('SocialService: $fromUserId and $toUserId are now friends');
  }

  /// Reject a friend request
  Future<void> rejectFriendRequest(String requestId) async {
    debugPrint('SocialService: Rejecting friend request: $requestId');

    await _friendRequestsCollection.doc(requestId).update({
      'status': 'rejected',
      'respondedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Remove a friend (unfriend)
  Future<void> removeFriend(String userId, String friendId) async {
    debugPrint(
        'SocialService: Removing friendship between $userId and $friendId');

    await _firestore.runTransaction((transaction) async {
      // Delete bidirectional friendship
      final friendship1 = _friendshipsCollection.doc('${userId}_$friendId');
      final friendship2 = _friendshipsCollection.doc('${friendId}_$userId');

      transaction.delete(friendship1);
      transaction.delete(friendship2);
    });

    debugPrint('SocialService: Friendship removed successfully');
  }

  /// Get user's friends list with privacy filtering
  Future<List<Map<String, dynamic>>> getFriends(String userId,
      {String? viewerId}) async {
    debugPrint('SocialService: Fetching friends for user: $userId');

    // Check privacy settings
    if (viewerId != null && viewerId != userId) {
      final profile = await getUserProfile(userId);
      if (profile != null) {
        if (profile.privacySettings.profileVisibility ==
            ProfileVisibility.private) {
          throw Exception('This profile is private');
        }
        if (profile.privacySettings.profileVisibility ==
            ProfileVisibility.friendsOnly) {
          final isFriend = await areFriends(viewerId, userId);
          if (!isFriend) {
            throw Exception('You must be friends to view this profile');
          }
        }
        if (!profile.privacySettings.showFriendsList) {
          return [];
        }
      }
    }

    final snapshot =
        await _friendshipsCollection.where('userId', isEqualTo: userId).get();

    final friendIds = snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['friendId'] as String;
    }).toList();

    if (friendIds.isEmpty) return [];

    // Batch get friend profiles (max 10 at a time to avoid Firestore 'in' limit)
    final friends = <Map<String, dynamic>>[];

    for (var i = 0; i < friendIds.length; i += 10) {
      final batch = friendIds.skip(i).take(10).toList();
      final profiles = await _userProfilesCollection
          .where(FieldPath.documentId, whereIn: batch)
          .get();

      friends.addAll(profiles.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'userId': doc.id,
          'username': data['username'],
          'avatarUrl': data['avatarUrl'],
          'level': data['level'] ?? 1,
          'xp': data['xp'] ?? 0,
          'isOnline': data['isOnline'] ?? false,
          'lastSeen': data['lastSeen'] != null
              ? (data['lastSeen'] as Timestamp).toDate().toIso8601String()
              : null,
        };
      }));
    }

    return friends;
  }

  /// Check if two users are friends
  Future<bool> areFriends(String userId1, String userId2) async {
    final doc = await _friendshipsCollection.doc('${userId1}_$userId2').get();
    return doc.exists;
  }

  /// Get pending friend requests for a user
  Future<List<Map<String, dynamic>>> getPendingRequests(String userId) async {
    final snapshot = await _friendRequestsCollection
        .where('toUserId', isEqualTo: userId)
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .get();

    final requests = <Map<String, dynamic>>[];

    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final fromUserId = data['fromUserId'] as String;

      // Get sender profile
      final profileDoc = await _userProfilesCollection.doc(fromUserId).get();
      final profileData = profileDoc.data() as Map<String, dynamic>?;

      requests.add({
        'id': doc.id,
        'fromUserId': fromUserId,
        'fromUsername': profileData?['username'] ?? 'User',
        'fromAvatarUrl': profileData?['avatarUrl'],
        'createdAt':
            (data['createdAt'] as Timestamp).toDate().toIso8601String(),
      });
    }

    return requests;
  }

  /// Expire old pending friend requests
  Future<void> expirePendingRequests() async {
    final cutoff = DateTime.now().subtract(_friendRequestExpiration);

    final snapshot = await _friendRequestsCollection
        .where('status', isEqualTo: 'pending')
        .where('createdAt', isLessThan: Timestamp.fromDate(cutoff))
        .get();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {
        'status': 'expired',
        'respondedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    debugPrint(
        'SocialService: Expired ${snapshot.docs.length} old friend requests');
  }

  /// Get activity feed with pagination
  Future<List<Map<String, dynamic>>> getActivityFeed(
    String userId, {
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    debugPrint('SocialService: Fetching activity feed for user: $userId');

    // Get user's friends
    final friendsSnapshot =
        await _friendshipsCollection.where('userId', isEqualTo: userId).get();

    final friendIds = friendsSnapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return data['friendId'] as String;
    }).toList();

    final relevantUsers = [...friendIds, userId];

    if (relevantUsers.isEmpty) return [];

    // Build query with pagination
    Query query = _activityFeedCollection
        .where('userId', whereIn: relevantUsers)
        .orderBy('createdAt', descending: true)
        .limit(limit);

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();

    final posts = <Map<String, dynamic>>[];

    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final postUserId = data['userId'] as String;

      // Get user profile
      final profileDoc = await _userProfilesCollection.doc(postUserId).get();
      final profileData = profileDoc.data() as Map<String, dynamic>?;

      posts.add({
        'id': doc.id,
        'userId': postUserId,
        'username': profileData?['username'] ?? 'User',
        'avatarUrl': profileData?['avatarUrl'],
        'content': data['content'],
        'imageUrl': data['imageUrl'],
        'metadata': data['metadata'],
        'likes': data['likes'] ?? 0,
        'likedBy': List<String>.from(data['likedBy'] ?? []),
        'createdAt':
            (data['createdAt'] as Timestamp).toDate().toIso8601String(),
      });
    }

    return posts;
  }

  /// Post an update
  Future<String> postUpdate({
    required String userId,
    required String content,
    String? imageUrl,
    Map<String, dynamic>? metadata,
  }) async {
    // Sanitize content
    final sanitizedContent = _sanitize(content);

    if (sanitizedContent.isEmpty) {
      throw Exception('Post content cannot be empty');
    }

    if (sanitizedContent.length > 500) {
      throw Exception('Post content too long (max 500 characters)');
    }

    final docRef = await _activityFeedCollection.add({
      'userId': userId,
      'content': sanitizedContent,
      'imageUrl': imageUrl,
      'metadata': metadata,
      'createdAt': FieldValue.serverTimestamp(),
      'likes': 0,
      'likedBy': [],
    });

    debugPrint('SocialService: Posted update: ${docRef.id}');
    return docRef.id;
  }

  /// Like a post
  Future<void> likePost(String postId, String userId) async {
    await _firestore.runTransaction((transaction) async {
      final postDoc =
          await transaction.get(_activityFeedCollection.doc(postId));

      if (!postDoc.exists) {
        throw Exception('Post not found');
      }

      final data = postDoc.data() as Map<String, dynamic>;
      final likedBy = List<String>.from(data['likedBy'] ?? []);

      if (likedBy.contains(userId)) {
        // Unlike
        likedBy.remove(userId);
        transaction.update(postDoc.reference, {
          'likes': FieldValue.increment(-1),
          'likedBy': likedBy,
        });
      } else {
        // Like
        likedBy.add(userId);
        transaction.update(postDoc.reference, {
          'likes': FieldValue.increment(1),
          'likedBy': likedBy,
        });
      }
    });
  }

  /// Get leaderboard
  Future<List<Map<String, dynamic>>> getLeaderboard({
    int limit = 10,
    String? subjectFilter,
  }) async {
    Query query =
        _userProfilesCollection.orderBy('xp', descending: true).limit(limit);

    final snapshot = await query.get();

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return {
        'userId': doc.id,
        'username': data['username'],
        'avatarUrl': data['avatarUrl'],
        'xp': data['xp'] ?? 0,
        'level': data['level'] ?? 1,
      };
    }).toList();
  }

  /// Get user profile
  Future<UserProfile?> getUserProfile(String userId) async {
    final doc = await _userProfilesCollection.doc(userId).get();

    if (!doc.exists) return null;

    return UserProfile.fromFirestore(
        doc.id, doc.data() as Map<String, dynamic>);
  }

  /// Update user profile with validation and history tracking
  Future<void> updateUserProfile({
    required String userId,
    String? username,
    String? avatarUrl,
    int? xp,
    int? level,
    Map<String, dynamic>? stats,
    PrivacySettings? privacySettings,
  }) async {
    final updates = <String, dynamic>{};

    if (username != null) {
      // Sanitize and validate username
      final sanitizedUsername = _sanitize(username);

      if (sanitizedUsername.length < 3) {
        throw Exception('Username must be at least 3 characters');
      }

      if (sanitizedUsername.length > 20) {
        throw Exception('Username must be less than 20 characters');
      }

      if (!_isAppropriateUsername(sanitizedUsername)) {
        throw Exception('Username contains inappropriate content');
      }

      // Check uniqueness
      final existing = await _userProfilesCollection
          .where('username', isEqualTo: sanitizedUsername)
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty && existing.docs.first.id != userId) {
        throw Exception('Username already taken');
      }

      updates['username'] = sanitizedUsername;

      // Store username change history
      await _userProfilesCollection
          .doc(userId)
          .collection('username_history')
          .add({
        'username': sanitizedUsername,
        'changedAt': FieldValue.serverTimestamp(),
      });
    }

    if (avatarUrl != null) updates['avatarUrl'] = avatarUrl;
    if (xp != null) updates['xp'] = xp;
    if (level != null) updates['level'] = level;
    if (stats != null) updates['stats'] = stats;
    if (privacySettings != null) {
      updates['privacySettings'] = privacySettings.toFirestore();
    }

    if (updates.isNotEmpty) {
      await _userProfilesCollection.doc(userId).update(updates);
      debugPrint('SocialService: Updated profile for user: $userId');
    }
  }

  /// Update user presence (online/offline status)
  Future<void> updatePresence(String userId, bool isOnline) async {
    await _userProfilesCollection.doc(userId).update({
      'isOnline': isOnline,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  /// Create initial user profile
  Future<void> createUserProfile({
    required String userId,
    required String username,
    String? avatarUrl,
  }) async {
    final profile = UserProfile(
      userId: userId,
      username: username,
      avatarUrl: avatarUrl,
      created: DateTime.now(),
    );

    await _userProfilesCollection.doc(userId).set(profile.toFirestore());
    debugPrint('SocialService: Created profile for user: $userId');
  }

  /// Report a user for inappropriate behavior
  Future<void> reportUser({
    required String reporterId,
    required String reportedUserId,
    required String reason,
    String? evidence,
    String? additionalDetails,
  }) async {
    debugPrint('SocialService: User $reporterId reporting $reportedUserId');

    if (reporterId == reportedUserId) {
      throw Exception('Cannot report yourself');
    }

    // Create report document
    final reportId = _firestore.collection('user_reports').doc().id;
    await _firestore.collection('user_reports').doc(reportId).set({
      'reportId': reportId,
      'reporterId': reporterId,
      'reportedUserId': reportedUserId,
      'reason': reason,
      'evidence': evidence,
      'additionalDetails': additionalDetails,
      'status': 'pending', // pending, reviewed, resolved, dismissed
      'createdAt': FieldValue.serverTimestamp(),
      'reviewedAt': null,
      'reviewedBy': null,
      'resolution': null,
    });

    // Flag user for moderation if multiple reports
    final reportsSnapshot = await _firestore
        .collection('user_reports')
        .where('reportedUserId', isEqualTo: reportedUserId)
        .where('status', isEqualTo: 'pending')
        .get();

    if (reportsSnapshot.docs.length >= 3) {
      // Auto-flag for urgent review after 3 reports
      await _firestore.collection('users').doc(reportedUserId).update({
        'flaggedForReview': true,
        'flaggedAt': FieldValue.serverTimestamp(),
        'flagReason': 'Multiple user reports',
      });

      debugPrint(
          'SocialService: User $reportedUserId has been flagged for moderation (${reportsSnapshot.docs.length} reports)');
    }

    debugPrint('SocialService: Report created successfully');
  }

  /// Report content (post, comment, etc.)
  Future<void> reportContent({
    required String reporterId,
    required String contentId,
    required String contentType, // 'post', 'comment', 'message', etc.
    required String reason,
    String? evidence,
  }) async {
    debugPrint(
        'SocialService: User $reporterId reporting $contentType: $contentId');

    final reportId = _firestore.collection('content_reports').doc().id;
    await _firestore.collection('content_reports').doc(reportId).set({
      'reportId': reportId,
      'reporterId': reporterId,
      'contentId': contentId,
      'contentType': contentType,
      'reason': reason,
      'evidence': evidence,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    debugPrint('SocialService: Content report created successfully');
  }

  @override
  void dispose() {
    _lastFriendRequestTime.clear();
    debugPrint('SocialService: Disposed');
  }
}
