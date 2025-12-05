import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/friend.dart';
import '../models/study_buddy.dart';
import '../utils/logger.dart';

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
}
