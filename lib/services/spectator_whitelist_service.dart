import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Spectator Whitelist Service
/// Manages allowed spectators for private battles
///
/// Features:
/// - Add/remove users from whitelist
/// - Check if user is whitelisted
/// - Get whitelist for a battle
/// - Batch whitelist operations
class SpectatorWhitelistService {
  factory SpectatorWhitelistService() => _instance;
  SpectatorWhitelistService._internal();
  static final SpectatorWhitelistService _instance =
      SpectatorWhitelistService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Add a user to the spectator whitelist for a private battle
  /// Returns null on success, error message on failure
  Future<String?> addToWhitelist(String battleId, String userId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return 'User not authenticated';

      // Get battle document
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battleData = battleDoc.data()!;

      // Check if current user is the battle creator
      final creatorId = battleData['creatorId'] as String?;
      if (creatorId != currentUser.uid) {
        return 'Only the battle creator can manage spectator access';
      }

      // Get current whitelist
      final allowedSpectators =
          List<String>.from(battleData['allowedSpectators'] ?? []);

      // Check if user already in whitelist
      if (allowedSpectators.contains(userId)) {
        return 'User is already in the whitelist';
      }

      // Add user to whitelist
      allowedSpectators.add(userId);

      // Update battle document
      await _firestore.collection('battles').doc(battleId).update({
        'allowedSpectators': allowedSpectators,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info(
          '✅ Added user $userId to spectator whitelist for battle $battleId');
      return null; // Success
    } catch (e) {
      Logger.error('Error adding user to whitelist: $e');
      return 'Failed to add user to whitelist: $e';
    }
  }

  /// Remove a user from the spectator whitelist
  /// Returns null on success, error message on failure
  Future<String?> removeFromWhitelist(String battleId, String userId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return 'User not authenticated';

      // Get battle document
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battleData = battleDoc.data()!;

      // Check if current user is the battle creator
      final creatorId = battleData['creatorId'] as String?;
      if (creatorId != currentUser.uid) {
        return 'Only the battle creator can manage spectator access';
      }

      // Get current whitelist
      final allowedSpectators =
          List<String>.from(battleData['allowedSpectators'] ?? []);

      // Check if user is in whitelist
      if (!allowedSpectators.contains(userId)) {
        return 'User is not in the whitelist';
      }

      // Remove user from whitelist
      allowedSpectators.remove(userId);

      // Update battle document
      await _firestore.collection('battles').doc(battleId).update({
        'allowedSpectators': allowedSpectators,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info(
          '✅ Removed user $userId from spectator whitelist for battle $battleId');
      return null; // Success
    } catch (e) {
      Logger.error('Error removing user from whitelist: $e');
      return 'Failed to remove user from whitelist: $e';
    }
  }

  /// Add multiple users to the whitelist at once
  Future<String?> addBatchToWhitelist(
      String battleId, List<String> userIds) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return 'User not authenticated';

      // Get battle document
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battleData = battleDoc.data()!;

      // Check if current user is the battle creator
      final creatorId = battleData['creatorId'] as String?;
      if (creatorId != currentUser.uid) {
        return 'Only the battle creator can manage spectator access';
      }

      // Get current whitelist
      final allowedSpectators =
          List<String>.from(battleData['allowedSpectators'] ?? []);

      // Add new users (avoiding duplicates)
      for (final userId in userIds) {
        if (!allowedSpectators.contains(userId)) {
          allowedSpectators.add(userId);
        }
      }

      // Update battle document
      await _firestore.collection('battles').doc(battleId).update({
        'allowedSpectators': allowedSpectators,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info(
          '✅ Added ${userIds.length} users to spectator whitelist for battle $battleId');
      return null; // Success
    } catch (e) {
      Logger.error('Error adding batch users to whitelist: $e');
      return 'Failed to add users to whitelist: $e';
    }
  }

  /// Check if a user is whitelisted for a private battle
  Future<bool> isUserWhitelisted(String battleId, String userId) async {
    try {
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return false;

      final battleData = battleDoc.data()!;
      final allowedSpectators =
          List<String>.from(battleData['allowedSpectators'] ?? []);

      return allowedSpectators.contains(userId);
    } catch (e) {
      Logger.error('Error checking whitelist: $e');
      return false;
    }
  }

  /// Get the full whitelist for a battle (with user details)
  Future<List<WhitelistedUser>> getWhitelist(String battleId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return [];

      // Get battle document
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return [];

      final battleData = battleDoc.data()!;

      // Check if current user is the battle creator
      final creatorId = battleData['creatorId'] as String?;
      if (creatorId != currentUser.uid) {
        Logger.info('Non-creator tried to access whitelist');
        return [];
      }

      final allowedSpectators =
          List<String>.from(battleData['allowedSpectators'] ?? []);

      // Fetch user details for each whitelisted user
      final whitelistedUsers = <WhitelistedUser>[];
      for (final userId in allowedSpectators) {
        try {
          final userDoc =
              await _firestore.collection('users').doc(userId).get();
          if (userDoc.exists) {
            final userData = userDoc.data()!;
            whitelistedUsers.add(WhitelistedUser(
              userId: userId,
              username: userData['username'] as String? ?? 'Unknown',
              displayName: userData['displayName'] as String? ?? 'Unknown User',
              avatarUrl: userData['avatarUrl'] as String?,
            ));
          }
        } catch (e) {
          Logger.error('Error fetching user $userId details: $e');
        }
      }

      return whitelistedUsers;
    } catch (e) {
      Logger.error('Error getting whitelist: $e');
      return [];
    }
  }

  /// Clear the entire whitelist (remove all allowed spectators)
  Future<String?> clearWhitelist(String battleId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return 'User not authenticated';

      // Get battle document
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      if (!battleDoc.exists) return 'Battle not found';

      final battleData = battleDoc.data()!;

      // Check if current user is the battle creator
      final creatorId = battleData['creatorId'] as String?;
      if (creatorId != currentUser.uid) {
        return 'Only the battle creator can manage spectator access';
      }

      // Clear whitelist
      await _firestore.collection('battles').doc(battleId).update({
        'allowedSpectators': [],
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('✅ Cleared spectator whitelist for battle $battleId');
      return null; // Success
    } catch (e) {
      Logger.error('Error clearing whitelist: $e');
      return 'Failed to clear whitelist: $e';
    }
  }

  /// Search users to add to whitelist (friends search)
  Future<List<WhitelistedUser>> searchUsersToAdd(
      String battleId, String searchQuery) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return [];

      // Get user's friends
      final friendsDoc =
          await _firestore.collection('friendships').doc(currentUser.uid).get();
      final friendIds =
          List<String>.from(friendsDoc.data()?['friendIds'] ?? []);

      if (friendIds.isEmpty) return [];

      // Get current whitelist to exclude already added users
      final battleDoc =
          await _firestore.collection('battles').doc(battleId).get();
      final allowedSpectators = battleDoc.exists
          ? List<String>.from(battleDoc.data()!['allowedSpectators'] ?? [])
          : <String>[];

      // Search through friends
      final results = <WhitelistedUser>[];
      for (final friendId in friendIds) {
        // Skip if already whitelisted
        if (allowedSpectators.contains(friendId)) continue;

        final userDoc =
            await _firestore.collection('users').doc(friendId).get();
        if (userDoc.exists) {
          final userData = userDoc.data()!;
          final username = userData['username'] as String? ?? '';
          final displayName = userData['displayName'] as String? ?? '';

          // Check if search query matches
          if (username.toLowerCase().contains(searchQuery.toLowerCase()) ||
              displayName.toLowerCase().contains(searchQuery.toLowerCase())) {
            results.add(WhitelistedUser(
              userId: friendId,
              username: username,
              displayName: displayName,
              avatarUrl: userData['avatarUrl'] as String?,
            ));
          }
        }
      }

      return results;
    } catch (e) {
      Logger.error('Error searching users: $e');
      return [];
    }
  }
}

/// Model for whitelisted user with display information
class WhitelistedUser {
  final String userId;
  final String username;
  final String displayName;
  final String? avatarUrl;

  WhitelistedUser({
    required this.userId,
    required this.username,
    required this.displayName,
    this.avatarUrl,
  });
}
