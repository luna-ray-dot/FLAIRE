import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

enum PresenceStatus { online, away, studying, inBattle, offline }

/// Real-time user presence tracking service
/// Tracks user online status, current activity, and study sessions
class UserPresenceService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Update user's presence status
  Future<void> updatePresence({
    required String userId,
    required PresenceStatus status,
    String? currentActivity,
    String? currentSubject,
  }) async {
    try {
      await _firestore.collection('user_presence').doc(userId).set({
        'status': status.name,
        'lastSeen': FieldValue.serverTimestamp(),
        'currentActivity': currentActivity,
        'currentSubject': currentSubject,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Logger.info('Updated presence for $userId: ${status.name}');
    } catch (e) {
      Logger.error('Error updating presence: $e');
    }
  }

  /// Set user online when app opens
  Future<void> setOnline(String userId) async {
    await updatePresence(userId: userId, status: PresenceStatus.online);
  }

  /// Set user offline when app closes
  Future<void> setOffline(String userId) async {
    await updatePresence(userId: userId, status: PresenceStatus.offline);
  }

  /// Set user as studying
  Future<void> setStudying(String userId, String subject) async {
    await updatePresence(
      userId: userId,
      status: PresenceStatus.studying,
      currentActivity: 'Studying',
      currentSubject: subject,
    );
  }

  /// Set user as in battle
  Future<void> setInBattle(String userId) async {
    await updatePresence(
      userId: userId,
      status: PresenceStatus.inBattle,
      currentActivity: 'In Battle',
    );
  }

  /// Set user as away
  Future<void> setAway(String userId) async {
    await updatePresence(userId: userId, status: PresenceStatus.away);
  }

  /// Listen to friend's presence
  Stream<Map<String, dynamic>> listenToPresence(String userId) {
    return _firestore
        .collection('user_presence')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) {
        return {
          'status': PresenceStatus.offline.name,
          'lastSeen': DateTime.now(),
        };
      }
      return snapshot.data()!;
    });
  }

  /// Get online friends (for a list of friend IDs)
  /// Handles Firestore 'in' query limit of 10 items by batching
  Stream<List<Map<String, dynamic>>> getOnlineFriends(List<String> friendIds) {
    if (friendIds.isEmpty) {
      return Stream.value([]);
    }

    // Firestore 'in' query supports max 10 items, so batch queries
    final chunks = <List<String>>[];
    for (var i = 0; i < friendIds.length; i += 10) {
      chunks.add(friendIds.sublist(
        i,
        i + 10 > friendIds.length ? friendIds.length : i + 10,
      ));
    }

    // Query each chunk and combine results
    return Stream.fromFuture(
      Future.wait(chunks.map((chunk) async {
        final snapshot = await _firestore
            .collection('user_presence')
            .where(FieldPath.documentId, whereIn: chunk)
            .where('status', whereIn: ['online', 'studying', 'inBattle']).get();

        return snapshot.docs.map((doc) {
          final data = doc.data();
          return {
            'userId': doc.id,
            ...data,
          };
        }).toList();
      })),
    ).map((results) => results.expand((list) => list).toList());
  }

  /// Get presence status for a single user
  Future<Map<String, dynamic>> getPresence(String userId) async {
    try {
      final doc =
          await _firestore.collection('user_presence').doc(userId).get();

      if (!doc.exists) {
        return {
          'status': PresenceStatus.offline.name,
          'lastSeen': DateTime.now(),
        };
      }

      return doc.data()!;
    } catch (e) {
      Logger.error('Error getting presence: $e');
      return {
        'status': PresenceStatus.offline.name,
        'lastSeen': DateTime.now(),
      };
    }
  }

  /// Batch get presence for multiple users
  Future<Map<String, Map<String, dynamic>>> getBatchPresence(
      List<String> userIds) async {
    final Map<String, Map<String, dynamic>> presenceMap = {};

    if (userIds.isEmpty) return presenceMap;

    try {
      // Batch queries in chunks of 10 (Firestore limit)
      for (var i = 0; i < userIds.length; i += 10) {
        final chunk = userIds.sublist(
          i,
          i + 10 > userIds.length ? userIds.length : i + 10,
        );

        final snapshot = await _firestore
            .collection('user_presence')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();

        for (final doc in snapshot.docs) {
          presenceMap[doc.id] = doc.data();
        }

        // Add offline status for users not found
        for (final userId in chunk) {
          if (!presenceMap.containsKey(userId)) {
            presenceMap[userId] = {
              'status': PresenceStatus.offline.name,
              'lastSeen': DateTime.now(),
            };
          }
        }
      }
    } catch (e) {
      Logger.error('Error getting batch presence: $e');
    }

    return presenceMap;
  }

  /// Listen to multiple friends' presence
  Stream<Map<String, Map<String, dynamic>>> listenToMultiplePresence(
      List<String> userIds) {
    if (userIds.isEmpty) {
      return Stream.value({});
    }

    // Combine all streams
    return Stream.periodic(const Duration(seconds: 2), (_) async {
      final presenceMap = <String, Map<String, dynamic>>{};
      for (final userId in userIds) {
        final presence = await getPresence(userId);
        presenceMap[userId] = presence;
      }
      return presenceMap;
    }).asyncMap((fn) => fn);
  }

  /// Clean up stale presence (users who haven't updated in 5 minutes)
  Future<void> cleanupStalePresence() async {
    try {
      final fiveMinutesAgo =
          DateTime.now().subtract(const Duration(minutes: 5));

      final snapshot = await _firestore
          .collection('user_presence')
          .where('updatedAt', isLessThan: Timestamp.fromDate(fiveMinutesAgo))
          .where('status', whereNotIn: ['offline']).get();

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {
          'status': PresenceStatus.offline.name,
        });
      }

      await batch.commit();
      Logger.info('Cleaned up ${snapshot.docs.length} stale presence records');
    } catch (e) {
      Logger.error('Error cleaning up stale presence: $e');
    }
  }
}
