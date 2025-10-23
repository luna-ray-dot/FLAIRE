import 'package:flutter/foundation.dart';
import '../core/services/service_registry.dart';

/// Friend request status
enum FriendRequestStatus {
  pending,
  accepted,
  rejected,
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

  UserProfile({
    required this.userId,
    required this.username,
    this.avatarUrl,
    this.xp = 0,
    this.level = 1,
    Map<String, dynamic>? stats,
    required this.created,
  }) : stats = stats ?? {};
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
}

/// Social Service - Manages social features and user connections
class SocialService implements Disposable {
  final Map<String, FriendRequest> _friendRequests = {};
  final Map<String, List<String>> _friendships =
      {}; // userId -> list of friend userIds
  final Map<String, UserProfile> _userProfiles = {};
  final List<ActivityPost> _activityFeed = [];

  SocialService();

  /// Send a friend request
  Future<String> sendFriendRequest(String fromUserId, String toUserId) async {
    debugPrint(
        'SocialService: Sending friend request from $fromUserId to $toUserId');

    // Check if already friends
    final friends = _friendships[fromUserId] ?? [];
    if (friends.contains(toUserId)) {
      throw Exception('Users are already friends');
    }

    // Check for existing pending request
    final existing = _friendRequests.values.any((req) =>
        req.fromUserId == fromUserId &&
        req.toUserId == toUserId &&
        req.status == FriendRequestStatus.pending);

    if (existing) {
      throw Exception('Friend request already sent');
    }

    final requestId = 'request_${DateTime.now().millisecondsSinceEpoch}';
    final request = FriendRequest(
      id: requestId,
      fromUserId: fromUserId,
      toUserId: toUserId,
      createdAt: DateTime.now(),
    );

    _friendRequests[requestId] = request;

    return requestId;
  }

  /// Accept a friend request
  Future<void> acceptFriendRequest(String requestId) async {
    debugPrint('SocialService: Accepting friend request: $requestId');

    final request = _friendRequests[requestId];
    if (request == null) {
      throw Exception('Friend request not found');
    }

    if (request.status != FriendRequestStatus.pending) {
      throw Exception('Friend request already processed');
    }

    // Update request status
    request.status = FriendRequestStatus.accepted;
    request.respondedAt = DateTime.now();

    // Add friendship (bidirectional)
    _friendships
        .putIfAbsent(request.fromUserId, () => [])
        .add(request.toUserId);
    _friendships
        .putIfAbsent(request.toUserId, () => [])
        .add(request.fromUserId);

    debugPrint(
        'SocialService: ${request.fromUserId} and ${request.toUserId} are now friends');
  }

  /// Reject a friend request
  Future<void> rejectFriendRequest(String requestId) async {
    debugPrint('SocialService: Rejecting friend request: $requestId');

    final request = _friendRequests[requestId];
    if (request == null) {
      throw Exception('Friend request not found');
    }

    request.status = FriendRequestStatus.rejected;
    request.respondedAt = DateTime.now();
  }

  /// Get user's friends list
  Future<List<Map<String, dynamic>>> getFriends(String userId) async {
    debugPrint('SocialService: Fetching friends for user: $userId');

    final friendIds = _friendships[userId] ?? [];

    return friendIds.map((friendId) {
      final profile = _userProfiles[friendId];
      return {
        'userId': friendId,
        'username': profile?.username ?? 'User',
        'avatarUrl': profile?.avatarUrl,
        'level': profile?.level ?? 1,
        'xp': profile?.xp ?? 0,
      };
    }).toList();
  }

  /// Get pending friend requests for a user
  Future<List<Map<String, dynamic>>> getPendingRequests(String userId) async {
    final pending = _friendRequests.values
        .where((req) =>
            req.toUserId == userId && req.status == FriendRequestStatus.pending)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return pending.map((req) {
      final fromProfile = _userProfiles[req.fromUserId];
      return {
        'id': req.id,
        'fromUserId': req.fromUserId,
        'fromUsername': fromProfile?.username ?? 'User',
        'fromAvatarUrl': fromProfile?.avatarUrl,
        'createdAt': req.createdAt.toIso8601String(),
      };
    }).toList();
  }

  /// Get activity feed
  Future<List<Map<String, dynamic>>> getActivityFeed(String userId) async {
    debugPrint('SocialService: Fetching activity feed for user: $userId');

    // Get user's friends to filter feed
    final friendIds = _friendships[userId] ?? [];
    final relevantUsers = {...friendIds, userId};

    // Filter posts from user and friends, sort by most recent
    final relevantPosts = _activityFeed
        .where((post) => relevantUsers.contains(post.userId))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return relevantPosts.take(50).map((post) {
      final profile = _userProfiles[post.userId];
      return {
        'id': post.id,
        'userId': post.userId,
        'username': profile?.username ?? 'User',
        'avatarUrl': profile?.avatarUrl,
        'content': post.content,
        'imageUrl': post.imageUrl,
        'metadata': post.metadata,
        'likes': post.likes,
        'createdAt': post.createdAt.toIso8601String(),
      };
    }).toList();
  }

  /// Post an update
  Future<String> postUpdate({
    required String userId,
    required String content,
    String? imageUrl,
    Map<String, dynamic>? metadata,
  }) async {
    debugPrint('SocialService: Posting update for user: $userId');

    final postId = 'post_${DateTime.now().millisecondsSinceEpoch}';
    final post = ActivityPost(
      id: postId,
      userId: userId,
      content: content,
      imageUrl: imageUrl,
      metadata: metadata,
      createdAt: DateTime.now(),
    );

    _activityFeed.add(post);

    return postId;
  }

  /// Like a post
  Future<void> likePost(String postId, String userId) async {
    final post = _activityFeed.firstWhere(
      (p) => p.id == postId,
      orElse: () => throw Exception('Post not found'),
    );

    if (!post.likedBy.contains(userId)) {
      post.likedBy.add(userId);
      post.likes++;
    }
  }

  /// Get leaderboard
  Future<List<Map<String, dynamic>>> getLeaderboard({
    required String category,
    String? timeRange,
    int limit = 100,
  }) async {
    debugPrint('SocialService: Fetching leaderboard for category: $category');

    final profiles = _userProfiles.values.toList();

    // Sort based on category
    switch (category) {
      case 'xp':
        profiles.sort((a, b) => b.xp.compareTo(a.xp));
        break;
      case 'level':
        profiles.sort((a, b) => b.level.compareTo(a.level));
        break;
      case 'battles':
        profiles.sort((a, b) {
          final aBattles = (a.stats['battlesWon'] as int?) ?? 0;
          final bBattles = (b.stats['battlesWon'] as int?) ?? 0;
          return bBattles.compareTo(aBattles);
        });
        break;
      default:
        profiles.sort((a, b) => b.xp.compareTo(a.xp));
    }

    return profiles.take(limit).toList().asMap().entries.map((entry) {
      final rank = entry.key + 1;
      final profile = entry.value;
      return {
        'rank': rank,
        'userId': profile.userId,
        'username': profile.username,
        'avatarUrl': profile.avatarUrl,
        'level': profile.level,
        'xp': profile.xp,
        'stats': profile.stats,
      };
    }).toList();
  }

  /// Get user profile
  Future<Map<String, dynamic>> getUserProfile(String userId) async {
    debugPrint('SocialService: Fetching profile for user: $userId');

    // Get or create profile
    final profile = _userProfiles.putIfAbsent(
      userId,
      () => UserProfile(
        userId: userId,
        username: 'User_$userId',
        created: DateTime.now(),
      ),
    );

    final friendCount = (_friendships[userId] ?? []).length;

    return {
      'userId': profile.userId,
      'username': profile.username,
      'avatarUrl': profile.avatarUrl,
      'xp': profile.xp,
      'level': profile.level,
      'stats': profile.stats,
      'friendCount': friendCount,
      'created': profile.created.toIso8601String(),
    };
  }

  /// Update user profile
  Future<void> updateUserProfile({
    required String userId,
    String? username,
    String? avatarUrl,
    int? xp,
    Map<String, dynamic>? stats,
  }) async {
    final profile = _userProfiles.putIfAbsent(
      userId,
      () => UserProfile(
        userId: userId,
        username: username ?? 'User_$userId',
        created: DateTime.now(),
      ),
    );

    if (username != null) profile.username = username;
    if (avatarUrl != null) profile.avatarUrl = avatarUrl;
    if (xp != null) {
      profile.xp = xp;
      // Calculate level from XP (every 1000 XP = 1 level)
      profile.level = (xp / 1000).floor() + 1;
    }
    if (stats != null) profile.stats.addAll(stats);
  }

  @override
  void dispose() {
    _friendRequests.clear();
    _friendships.clear();
    _userProfiles.clear();
    _activityFeed.clear();
    debugPrint('SocialService: Disposed');
  }
}
