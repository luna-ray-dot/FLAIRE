import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/friend.dart';
import '../models/study_buddy.dart';
import '../utils/logger.dart';

/// User presence status for real-time tracking
enum PresenceStatus { online, away, studying, inBattle, offline }

/// Presence data for a user
class UserPresence {
  final String oderId;
  final PresenceStatus status;
  final DateTime lastSeen;
  final String? currentActivity;
  final String? currentSubject;

  UserPresence({
    required this.oderId,
    required this.status,
    required this.lastSeen,
    this.currentActivity,
    this.currentSubject,
  });

  factory UserPresence.fromMap(String oderId, Map<String, dynamic> data) {
    return UserPresence(
      oderId: oderId,
      status: PresenceStatus.values.firstWhere(
        (s) => s.name == (data['status'] ?? 'offline'),
        orElse: () => PresenceStatus.offline,
      ),
      lastSeen: (data['lastSeen'] as Timestamp?)?.toDate() ?? DateTime.now(),
      currentActivity: data['currentActivity'],
      currentSubject: data['currentSubject'],
    );
  }

  Map<String, dynamic> toMap() => {
        'status': status.name,
        'lastSeen': FieldValue.serverTimestamp(),
        'currentActivity': currentActivity,
        'currentSubject': currentSubject,
      };

  String get statusText {
    switch (status) {
      case PresenceStatus.online:
        return 'Online';
      case PresenceStatus.away:
        return 'Away';
      case PresenceStatus.studying:
        return 'Studying ${currentSubject ?? ''}';
      case PresenceStatus.inBattle:
        return 'In Battle';
      case PresenceStatus.offline:
        return 'Offline';
    }
  }

  int get statusColor {
    switch (status) {
      case PresenceStatus.online:
        return 0xFF4CAF50; // Green
      case PresenceStatus.away:
        return 0xFFFFC107; // Amber
      case PresenceStatus.studying:
        return 0xFF2196F3; // Blue
      case PresenceStatus.inBattle:
        return 0xFFE91E63; // Pink
      case PresenceStatus.offline:
        return 0xFF9E9E9E; // Gray
    }
  }
}

class SocialProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<Friend> _friends = [];
  List<StudyBuddy> _studyBuddies = [];
  bool _isLoading = false;
  String? _error;

  List<Friend> get friends => _friends;
  List<StudyBuddy> get studyBuddies => _studyBuddies;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Load friends for a user
  Future<void> loadFriends(String userId) async {
    try {
      _setLoading(true);
      _clearError();

      final snapshot = await _firestore
          .collection('friends')
          .where('userId', isEqualTo: userId)
          .get();

      _friends = snapshot.docs.map((doc) => Friend.fromFirestore(doc)).toList();

      Logger.info('Loaded ${_friends.length} friends for user: $userId');
    } catch (e) {
      Logger.error('Error loading friends: $e');
      _setError('Failed to load friends');
    } finally {
      _setLoading(false);
    }
  }

  // Load study buddies for a user
  Future<void> loadStudyBuddies(String userId) async {
    try {
      _setLoading(true);
      _clearError();

      final snapshot = await _firestore
          .collection('study_buddies')
          .where('userId', isEqualTo: userId)
          .get();

      _studyBuddies =
          snapshot.docs.map((doc) => StudyBuddy.fromFirestore(doc)).toList();

      Logger.info(
          'Loaded ${_studyBuddies.length} study buddies for user: $userId');
    } catch (e) {
      Logger.error('Error loading study buddies: $e');
      _setError('Failed to load study buddies');
    } finally {
      _setLoading(false);
    }
  }

  // Send friend request by username (privacy-friendly)
  Future<void> sendFriendRequestByUsername({
    required String userId,
    required String friendUsername,
    required String userDisplayName,
    required String? userProfilePhotoUrl,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      // First, find the friend by username
      final friendSnapshot = await _firestore
          .collection('users')
          .where('username', isEqualTo: friendUsername.toLowerCase())
          .limit(1)
          .get();

      if (friendSnapshot.docs.isEmpty) {
        throw Exception('User not found with username: @$friendUsername');
      }

      final friendDoc = friendSnapshot.docs.first;
      final friendId = friendDoc.id;
      final friendData = friendDoc.data();

      // Check if user is trying to add themselves
      if (friendId == userId) {
        throw Exception('You cannot send a friend request to yourself');
      }

      // Check if friendship already exists
      final existingFriendship = await _firestore
          .collection('friends')
          .where('userId', isEqualTo: userId)
          .where('friendId', isEqualTo: friendId)
          .limit(1)
          .get();

      if (existingFriendship.docs.isNotEmpty) {
        throw Exception('Friend request already sent or friendship exists');
      }

      // Check reverse direction too
      final reverseFriendship = await _firestore
          .collection('friends')
          .where('userId', isEqualTo: friendId)
          .where('friendId', isEqualTo: userId)
          .limit(1)
          .get();

      if (reverseFriendship.docs.isNotEmpty) {
        throw Exception('This user has already sent you a friend request');
      }

      // Create friend request
      final friendRequest = Friend(
        id: '',
        userId: userId,
        friendId: friendId,
        friendDisplayName: friendData['displayName'] ?? 'Unknown',
        friendProfilePhotoUrl: friendData['profilePhotoUrl'],
        status: FriendStatus.pending,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('friends').add(friendRequest.toFirestore());

      Logger.info(
          'Friend request sent from $userId to $friendId (via username)');
    } catch (e) {
      Logger.error('Error sending friend request by username: $e');
      _setError('Failed to send friend request');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Send friend request by email (legacy)
  Future<void> sendFriendRequest({
    required String userId,
    required String friendEmail,
    required String userDisplayName,
    required String? userProfilePhotoUrl,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      // First, find the friend by email
      final friendSnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: friendEmail)
          .limit(1)
          .get();

      if (friendSnapshot.docs.isEmpty) {
        throw Exception('User not found with email: $friendEmail');
      }

      final friendDoc = friendSnapshot.docs.first;
      final friendId = friendDoc.id;
      final friendData = friendDoc.data();

      // Check if friendship already exists
      final existingFriendship = await _firestore
          .collection('friends')
          .where('userId', isEqualTo: userId)
          .where('friendId', isEqualTo: friendId)
          .limit(1)
          .get();

      if (existingFriendship.docs.isNotEmpty) {
        throw Exception('Friendship already exists');
      }

      // Create friend request
      final friendRequest = Friend(
        id: '',
        userId: userId,
        friendId: friendId,
        friendDisplayName: friendData['displayName'] ?? 'Unknown',
        friendProfilePhotoUrl: friendData['profilePhotoUrl'],
        status: FriendStatus.pending,
        createdAt: DateTime.now(),
      );

      await _firestore.collection('friends').add(friendRequest.toFirestore());

      Logger.info('Friend request sent from $userId to $friendId');
    } catch (e) {
      Logger.error('Error sending friend request: $e');
      _setError('Failed to send friend request');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Accept friend request
  Future<void> acceptFriendRequest(String friendId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('friends').doc(friendId).update({
        'status': FriendStatus.accepted.toString().split('.').last,
        'acceptedAt': FieldValue.serverTimestamp(),
      });

      // Update the local list
      final index = _friends.indexWhere((f) => f.id == friendId);
      if (index != -1) {
        _friends[index] = _friends[index].copyWith(
          status: FriendStatus.accepted,
          acceptedAt: DateTime.now(),
        );
        notifyListeners();
      }

      Logger.info('Friend request accepted: $friendId');
    } catch (e) {
      Logger.error('Error accepting friend request: $e');
      _setError('Failed to accept friend request');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Decline friend request
  Future<void> declineFriendRequest(String friendId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('friends').doc(friendId).delete();

      // Remove from local list
      _friends.removeWhere((f) => f.id == friendId);
      notifyListeners();

      Logger.info('Friend request declined: $friendId');
    } catch (e) {
      Logger.error('Error declining friend request: $e');
      _setError('Failed to decline friend request');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Remove friend
  Future<void> removeFriend(String friendId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('friends').doc(friendId).delete();

      // Remove from local list
      _friends.removeWhere((f) => f.id == friendId);
      notifyListeners();

      Logger.info('Friend removed: $friendId');
    } catch (e) {
      Logger.error('Error removing friend: $e');
      _setError('Failed to remove friend');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Block friend
  Future<void> blockFriend(String friendId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('friends').doc(friendId).update({
        'status': FriendStatus.blocked.toString().split('.').last,
      });

      // Update local list
      final index = _friends.indexWhere((f) => f.id == friendId);
      if (index != -1) {
        _friends[index] = _friends[index].copyWith(
          status: FriendStatus.blocked,
        );
        notifyListeners();
      }

      Logger.info('Friend blocked: $friendId');
    } catch (e) {
      Logger.error('Error blocking friend: $e');
      _setError('Failed to block friend');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Add study buddy
  Future<void> addStudyBuddy({
    required String userId,
    required String buddyId,
    required String buddyDisplayName,
    required String? buddyProfilePhotoUrl,
    required List<String> sharedSubjects,
    required StudySessionType preferredSessionType,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final studyBuddy = StudyBuddy(
        id: '',
        userId: userId,
        buddyId: buddyId,
        buddyDisplayName: buddyDisplayName,
        buddyProfilePhotoUrl: buddyProfilePhotoUrl,
        status: StudyBuddyStatus.active,
        createdAt: DateTime.now(),
        sharedSubjects: sharedSubjects,
        preferredSessionType: preferredSessionType,
      );

      await _firestore
          .collection('study_buddies')
          .add(studyBuddy.toFirestore());

      Logger.info('Study buddy added: $buddyId for user: $userId');
    } catch (e) {
      Logger.error('Error adding study buddy: $e');
      _setError('Failed to add study buddy');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Update study buddy
  Future<void> updateStudyBuddy(
      String buddyId, Map<String, dynamic> updates) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('study_buddies').doc(buddyId).update(updates);

      // Update local list
      final index = _studyBuddies.indexWhere((b) => b.id == buddyId);
      if (index != -1) {
        // Update the study buddy with new data
        final updatedBuddy = _studyBuddies[index].copyWith(
          studyGoals: updates['studyGoals'],
          notes: updates['notes'],
          preferredSessionType: updates['preferredSessionType'] != null
              ? StudySessionType.values.firstWhere(
                  (e) =>
                      e.toString().split('.').last ==
                      updates['preferredSessionType'],
                  orElse: () => StudySessionType.collaborative,
                )
              : null,
        );
        _studyBuddies[index] = updatedBuddy;
        notifyListeners();
      }

      Logger.info('Study buddy updated: $buddyId');
    } catch (e) {
      Logger.error('Error updating study buddy: $e');
      _setError('Failed to update study buddy');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Remove study buddy
  Future<void> removeStudyBuddy(String buddyId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestore.collection('study_buddies').doc(buddyId).delete();

      // Remove from local list
      _studyBuddies.removeWhere((b) => b.id == buddyId);
      notifyListeners();

      Logger.info('Study buddy removed: $buddyId');
    } catch (e) {
      Logger.error('Error removing study buddy: $e');
      _setError('Failed to remove study buddy');
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Find potential study buddies
  Future<List<Map<String, dynamic>>> findPotentialStudyBuddies({
    required String userId,
    required List<String> subjects,
    required StudySessionType preferredSessionType,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      // Get users with similar subjects
      final potentialBuddies = <Map<String, dynamic>>[];

      for (final subject in subjects) {
        final query = await _firestore
            .collection('student_profiles')
            .where('subjects', arrayContains: subject)
            .where('userId', isNotEqualTo: userId)
            .limit(10)
            .get();

        for (final doc in query.docs) {
          final data = doc.data();
          final buddyUserId = data['userId'] as String;

          // Skip if already in list
          if (potentialBuddies.any((buddy) => buddy['id'] == buddyUserId)) {
            continue;
          }

          // Calculate compatibility score based on shared subjects and study patterns
          final buddySubjects = List<String>.from(data['subjects'] ?? []);
          final sharedSubjects =
              subjects.where((s) => buddySubjects.contains(s)).length;
          final compatibilityScore = sharedSubjects / subjects.length;

          // Get user profile
          final userDoc =
              await _firestore.collection('users').doc(buddyUserId).get();

          if (userDoc.exists) {
            final userData = userDoc.data()!;
            potentialBuddies.add({
              'id': buddyUserId,
              'displayName': userData['displayName'] ?? 'Anonymous',
              'profilePhotoUrl': userData['profilePhotoUrl'],
              'subjects': buddySubjects,
              'compatibilityScore': compatibilityScore,
              'studyGoals': data['studyGoals'] ?? 'Not specified',
              'preferredTime': data['preferredStudyTime'] ?? 'Not specified',
            });
          }
        }
      }

      // Sort by compatibility score
      potentialBuddies.sort((a, b) => (b['compatibilityScore'] as double)
          .compareTo(a['compatibilityScore'] as double));

      Logger.info('Found ${potentialBuddies.length} potential study buddies');
      return potentialBuddies;
    } catch (e) {
      Logger.error('Error finding potential study buddies: $e');
      _setError('Failed to find study buddies');
      return [];
    } finally {
      _setLoading(false);
    }
  }

  // Get friend suggestions based on similar interests/subjects
  Future<List<Map<String, dynamic>>> getFriendSuggestions(String userId) async {
    try {
      _setLoading(true);
      _clearError();

      // Get current user's data to find their subjects/interests
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (!userDoc.exists) {
        return [];
      }

      final userData = userDoc.data()!;
      List<String> userSubjects = [];

      // Try to get subjects from onboardingAnswers
      if (userData['onboardingAnswers'] != null) {
        final onboarding =
            userData['onboardingAnswers'] as Map<String, dynamic>;
        if (onboarding['1'] != null && onboarding['1'] is List) {
          userSubjects = List<String>.from(onboarding['1']);
        }
      }

      // Fallback to subjects field
      if (userSubjects.isEmpty && userData['subjects'] != null) {
        userSubjects = List<String>.from(userData['subjects']);
      }

      // Get existing friend IDs to exclude from suggestions
      final friendIds = _friends.map((f) => f.friendId).toSet();
      friendIds.add(userId); // Exclude self

      // Query users with similar subjects
      List<Map<String, dynamic>> suggestions = [];

      if (userSubjects.isNotEmpty) {
        // Find users with overlapping subjects
        final querySnapshot = await _firestore
            .collection('users')
            .where('onboardingCompleted', isEqualTo: true)
            .limit(50) // Limit to reduce cost
            .get();

        for (final doc in querySnapshot.docs) {
          if (friendIds.contains(doc.id)) continue;

          final data = doc.data();
          List<String> theirSubjects = [];

          // Get their subjects
          if (data['onboardingAnswers'] != null) {
            final onboarding =
                data['onboardingAnswers'] as Map<String, dynamic>;
            if (onboarding['1'] != null && onboarding['1'] is List) {
              theirSubjects = List<String>.from(onboarding['1']);
            }
          }
          if (theirSubjects.isEmpty && data['subjects'] != null) {
            theirSubjects = List<String>.from(data['subjects']);
          }

          // Calculate compatibility based on shared subjects
          final sharedSubjects =
              userSubjects.where((s) => theirSubjects.contains(s)).toList();
          if (sharedSubjects.isNotEmpty) {
            final compatibilityScore =
                sharedSubjects.length / userSubjects.length;

            suggestions.add({
              'id': doc.id,
              'displayName': data['displayName'] ?? 'User',
              'email': data['email'] ?? '',
              'profilePhotoUrl': data['profilePhoto'],
              'compatibilityScore': compatibilityScore,
              'reason': 'Studies ${sharedSubjects.take(2).join(", ")}',
              'sharedSubjects': sharedSubjects,
            });
          }
        }

        // Sort by compatibility score
        suggestions.sort((a, b) => (b['compatibilityScore'] as double)
            .compareTo(a['compatibilityScore'] as double));

        // Limit to top 10
        suggestions = suggestions.take(10).toList();
      }

      Logger.info('Found ${suggestions.length} friend suggestions');
      return suggestions;
    } catch (e) {
      Logger.error('Error getting friend suggestions: $e');
      _setError('Failed to get friend suggestions');
      return [];
    } finally {
      _setLoading(false);
    }
  }

  // Get social statistics
  Future<Map<String, dynamic>> getSocialStats(String userId) async {
    try {
      final friends =
          _friends.where((f) => f.status == FriendStatus.accepted).length;
      final pendingRequests =
          _friends.where((f) => f.status == FriendStatus.pending).length;
      final studyBuddies = _studyBuddies
          .where((b) => b.status == StudyBuddyStatus.active)
          .length;

      final totalStudySessions = _studyBuddies.fold(
          0, (total, buddy) => total + buddy.totalStudySessions);
      final totalStudyTime = _studyBuddies.fold(
          0, (total, buddy) => total + buddy.totalStudyTimeMinutes);

      return {
        'friends': friends,
        'pendingRequests': pendingRequests,
        'studyBuddies': studyBuddies,
        'totalStudySessions': totalStudySessions,
        'totalStudyTime': totalStudyTime,
        'averageCompatibility': _studyBuddies.isNotEmpty
            ? _studyBuddies
                    .map((b) => b.compatibilityScore)
                    .reduce((a, b) => a + b) /
                _studyBuddies.length
            : 0.0,
      };
    } catch (e) {
      Logger.error('Error getting social stats: $e');
      return {};
    }
  }

  // ============================================================================
  // ⭐ A+ REAL-TIME PRESENCE TRACKING
  // ============================================================================

  final Map<String, UserPresence> _friendPresences = {};
  StreamSubscription<QuerySnapshot>? _presenceSubscription;
  Timer? _presenceHeartbeat;
  String? _currentUserId;

  Map<String, UserPresence> get friendPresences => _friendPresences;

  /// Initialize presence tracking for the current user
  Future<void> initializePresence(String userId) async {
    try {
      _currentUserId = userId;

      // Set user as online
      await updatePresence(
        userId: userId,
        status: PresenceStatus.online,
      );

      // Start heartbeat to keep presence updated
      _startPresenceHeartbeat(userId);

      // Subscribe to friends' presence changes
      _subscribeToFriendsPresence(userId);

      Logger.info('✅ Presence tracking initialized for $userId');
    } catch (e) {
      Logger.error('Failed to initialize presence: $e');
    }
  }

  /// Update user's presence status
  Future<void> updatePresence({
    required String userId,
    required PresenceStatus status,
    String? currentActivity,
    String? currentSubject,
  }) async {
    try {
      await _firestore.collection('presence').doc(userId).set({
        'status': status.name,
        'lastSeen': FieldValue.serverTimestamp(),
        'currentActivity': currentActivity,
        'currentSubject': currentSubject,
      }, SetOptions(merge: true));

      Logger.debug('Presence updated: ${status.name}');
    } catch (e) {
      Logger.error('Failed to update presence: $e');
    }
  }

  /// Set user as studying a specific subject
  Future<void> setStudying({
    required String userId,
    required String subjectName,
  }) async {
    await updatePresence(
      userId: userId,
      status: PresenceStatus.studying,
      currentActivity: 'Studying',
      currentSubject: subjectName,
    );
  }

  /// Set user as in a battle
  Future<void> setInBattle({
    required String userId,
    String? battleName,
  }) async {
    await updatePresence(
      userId: userId,
      status: PresenceStatus.inBattle,
      currentActivity: 'Battle',
      currentSubject: battleName,
    );
  }

  /// Set user as away (idle detection)
  Future<void> setAway(String userId) async {
    await updatePresence(
      userId: userId,
      status: PresenceStatus.away,
    );
  }

  /// Set user as offline
  Future<void> setOffline(String userId) async {
    await updatePresence(
      userId: userId,
      status: PresenceStatus.offline,
    );
  }

  /// Get presence for a specific user
  Future<UserPresence?> getUserPresence(String userId) async {
    try {
      final doc = await _firestore.collection('presence').doc(userId).get();
      if (!doc.exists) return null;
      return UserPresence.fromMap(userId, doc.data()!);
    } catch (e) {
      Logger.error('Failed to get presence for $userId: $e');
      return null;
    }
  }

  /// Get online friends count
  int get onlineFriendsCount {
    return _friendPresences.values
        .where((p) => p.status != PresenceStatus.offline)
        .length;
  }

  /// Get friends who are currently studying
  List<UserPresence> get studyingFriends {
    return _friendPresences.values
        .where((p) => p.status == PresenceStatus.studying)
        .toList();
  }

  /// Get friends who are available for battle
  List<UserPresence> get availableForBattle {
    return _friendPresences.values
        .where((p) => p.status == PresenceStatus.online)
        .toList();
  }

  /// Start presence heartbeat to maintain online status
  void _startPresenceHeartbeat(String userId) {
    _presenceHeartbeat?.cancel();
    _presenceHeartbeat = Timer.periodic(
      const Duration(minutes: 2),
      (_) async {
        // Update last seen to maintain online status
        await _firestore.collection('presence').doc(userId).update({
          'lastSeen': FieldValue.serverTimestamp(),
        });
      },
    );
  }

  /// Subscribe to friends' presence changes
  void _subscribeToFriendsPresence(String userId) {
    _presenceSubscription?.cancel();

    // Get accepted friends' IDs
    final friendIds = _friends
        .where((f) => f.status == FriendStatus.accepted)
        .map((f) => f.friendId)
        .toList();

    if (friendIds.isEmpty) return;

    // Listen to presence changes for all friends
    _presenceSubscription = _firestore
        .collection('presence')
        .where(FieldPath.documentId,
            whereIn: friendIds.take(10).toList()) // Firestore limit
        .snapshots()
        .listen((snapshot) {
      for (final doc in snapshot.docs) {
        _friendPresences[doc.id] = UserPresence.fromMap(doc.id, doc.data());
      }
      notifyListeners();
    });
  }

  /// Check if a friend is online
  bool isFriendOnline(String friendId) {
    final presence = _friendPresences[friendId];
    if (presence == null) return false;

    // Consider user offline if last seen > 5 minutes ago
    final fiveMinutesAgo = DateTime.now().subtract(const Duration(minutes: 5));
    if (presence.lastSeen.isBefore(fiveMinutesAgo)) {
      return false;
    }

    return presence.status != PresenceStatus.offline;
  }

  /// Get friend's presence status string
  String getFriendStatus(String friendId) {
    final presence = _friendPresences[friendId];
    if (presence == null) return 'Offline';

    if (!isFriendOnline(friendId)) return 'Offline';

    return presence.statusText;
  }

  /// Get friend's status color
  int getFriendStatusColor(String friendId) {
    final presence = _friendPresences[friendId];
    if (presence == null || !isFriendOnline(friendId)) {
      return 0xFF9E9E9E; // Gray for offline
    }
    return presence.statusColor;
  }

  // ============================================================================
  // ⭐ SHARED DECK INVITATIONS
  // ============================================================================

  /// Generate a shareable invite link for a flashcard deck
  Future<String?> generateDeckInviteLink({
    required String deckId,
    required String deckName,
    required String creatorId,
    int? maxUses,
    Duration? expiresIn,
  }) async {
    try {
      final inviteCode = _generateInviteCode();
      final expiresAt = expiresIn != null
          ? DateTime.now().add(expiresIn)
          : DateTime.now().add(const Duration(days: 7)); // Default 7 days

      await _firestore.collection('deck_invites').doc(inviteCode).set({
        'deckId': deckId,
        'deckName': deckName,
        'creatorId': creatorId,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': expiresAt,
        'maxUses': maxUses,
        'currentUses': 0,
        'isActive': true,
      });

      // Return shareable link format
      return 'flaire://deck/invite/$inviteCode';
    } catch (e) {
      Logger.error('Failed to generate deck invite link: $e');
      return null;
    }
  }

  /// Join a shared deck via invite code
  Future<Map<String, dynamic>> joinDeckByInvite({
    required String inviteCode,
    required String userId,
  }) async {
    try {
      final doc =
          await _firestore.collection('deck_invites').doc(inviteCode).get();

      if (!doc.exists) {
        return {'success': false, 'error': 'Invite not found'};
      }

      final data = doc.data()!;

      // Check if expired
      final expiresAt = (data['expiresAt'] as Timestamp).toDate();
      if (expiresAt.isBefore(DateTime.now())) {
        return {'success': false, 'error': 'Invite has expired'};
      }

      // Check if max uses reached
      final maxUses = data['maxUses'] as int?;
      final currentUses = data['currentUses'] as int? ?? 0;
      if (maxUses != null && currentUses >= maxUses) {
        return {'success': false, 'error': 'Invite has reached maximum uses'};
      }

      // Check if already a member
      final deckId = data['deckId'] as String;
      final existingMember = await _firestore
          .collection('shared_decks')
          .doc(deckId)
          .collection('members')
          .doc(userId)
          .get();

      if (existingMember.exists) {
        return {
          'success': false,
          'error': 'You are already a member of this deck'
        };
      }

      // Add user to deck members
      await _firestore
          .collection('shared_decks')
          .doc(deckId)
          .collection('members')
          .doc(userId)
          .set({
        'joinedAt': FieldValue.serverTimestamp(),
        'role': 'member',
        'invitedBy': data['creatorId'],
      });

      // Increment use count
      await _firestore.collection('deck_invites').doc(inviteCode).update({
        'currentUses': FieldValue.increment(1),
      });

      return {
        'success': true,
        'deckId': deckId,
        'deckName': data['deckName'],
      };
    } catch (e) {
      Logger.error('Failed to join deck by invite: $e');
      return {'success': false, 'error': 'Failed to join deck: $e'};
    }
  }

  /// Get shared decks the user is a member of
  Future<List<Map<String, dynamic>>> getSharedDecks(String userId) async {
    try {
      // Find all decks where user is a member
      final membershipQuery = await _firestore
          .collectionGroup('members')
          .where(FieldPath.documentId, isEqualTo: userId)
          .get();

      final decks = <Map<String, dynamic>>[];

      for (final doc in membershipQuery.docs) {
        // Get parent deck info
        final deckRef = doc.reference.parent.parent;
        if (deckRef != null) {
          final deckDoc = await deckRef.get();
          if (deckDoc.exists) {
            decks.add({
              'id': deckDoc.id,
              ...deckDoc.data()!,
              'memberSince': doc.data()['joinedAt'],
              'role': doc.data()['role'],
            });
          }
        }
      }

      return decks;
    } catch (e) {
      Logger.error('Failed to get shared decks: $e');
      return [];
    }
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    return List.generate(8, (i) => chars[(random + i * 7) % chars.length])
        .join();
  }

  // ============================================================================
  // END A+ FEATURES
  // ============================================================================

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }

  @override
  void dispose() {
    _presenceSubscription?.cancel();
    _presenceHeartbeat?.cancel();

    // Set offline when disposing
    if (_currentUserId != null) {
      setOffline(_currentUserId!);
    }

    super.dispose();
  }
}
