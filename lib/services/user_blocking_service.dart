import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

class UserBlockingService {
  factory UserBlockingService() => _instance;
  UserBlockingService._internal();

  static final UserBlockingService _instance = UserBlockingService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Block a user
  Future<bool> blockUser({
    required String currentUserId,
    required String targetUserId,
    required String reason,
  }) async {
    try {
      final batch = _firestore.batch();
      
      // Add to blocked users collection
      final blockedUserRef = _firestore
          .collection('blocked_users')
          .doc('${currentUserId}_$targetUserId');
      
      batch.set(blockedUserRef, {
        'blockerId': currentUserId,
        'blockedId': targetUserId,
        'reason': reason,
        'blockedAt': FieldValue.serverTimestamp(),
        'isActive': true,
      });

      // Update blocker's blocked list
      final blockerRef = _firestore.collection('users').doc(currentUserId);
      batch.update(blockerRef, {
        'blockedUsers': FieldValue.arrayUnion([targetUserId]),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Update blocked user's blocked by list
      final blockedRef = _firestore.collection('users').doc(targetUserId);
      batch.update(blockedRef, {
        'blockedBy': FieldValue.arrayUnion([currentUserId]),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Log the blocking action
      final logRef = _firestore.collection('user_actions').doc();
      batch.set(logRef, {
        'userId': currentUserId,
        'action': 'block_user',
        'targetUserId': targetUserId,
        'reason': reason,
        'timestamp': FieldValue.serverTimestamp(),
        'metadata': {
          'ipAddress': 'unknown', // Would be populated in real implementation
          'userAgent': 'mobile_app',
        },
      });

      await batch.commit();
      
      Logger.info('User $targetUserId blocked by $currentUserId');
      return true;
    } catch (e) {
      Logger.error('Error blocking user: $e');
      return false;
    }
  }

  /// Unblock a user
  Future<bool> unblockUser({
    required String currentUserId,
    required String targetUserId,
  }) async {
    try {
      final batch = _firestore.batch();
      
      // Remove from blocked users collection
      final blockedUserRef = _firestore
          .collection('blocked_users')
          .doc('${currentUserId}_$targetUserId');
      
      batch.update(blockedUserRef, {
        'isActive': false,
        'unblockedAt': FieldValue.serverTimestamp(),
      });

      // Update blocker's blocked list
      final blockerRef = _firestore.collection('users').doc(currentUserId);
      batch.update(blockerRef, {
        'blockedUsers': FieldValue.arrayRemove([targetUserId]),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Update blocked user's blocked by list
      final blockedRef = _firestore.collection('users').doc(targetUserId);
      batch.update(blockedRef, {
        'blockedBy': FieldValue.arrayRemove([currentUserId]),
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      // Log the unblocking action
      final logRef = _firestore.collection('user_actions').doc();
      batch.set(logRef, {
        'userId': currentUserId,
        'action': 'unblock_user',
        'targetUserId': targetUserId,
        'timestamp': FieldValue.serverTimestamp(),
        'metadata': {
          'ipAddress': 'unknown',
          'userAgent': 'mobile_app',
        },
      });

      await batch.commit();
      
      Logger.info('User $targetUserId unblocked by $currentUserId');
      return true;
    } catch (e) {
      Logger.error('Error unblocking user: $e');
      return false;
    }
  }

  /// Get list of blocked users for a given user
  Future<List<Map<String, dynamic>>> getBlockedUsers(String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection('blocked_users')
          .where('blockerId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('blockedAt', descending: true)
          .get();

      final blockedUsers = <Map<String, dynamic>>[];
      
      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        final blockedUserId = data['blockedId'] as String;
        
        // Get user profile information
        final userDoc = await _firestore
            .collection('users')
            .doc(blockedUserId)
            .get();
        
        if (userDoc.exists) {
          final userData = userDoc.data()!;
          blockedUsers.add({
            'id': blockedUserId,
            'name': userData['displayName'] ?? 'Unknown User',
            'email': userData['email'] ?? 'unknown@example.com',
            'blockedAt': (data['blockedAt'] as Timestamp).toDate(),
            'reason': data['reason'] ?? 'No reason provided',
            'profileImageUrl': userData['profileImageUrl'],
          });
        }
      }
      
      return blockedUsers;
    } catch (e) {
      Logger.error('Error getting blocked users: $e');
      return [];
    }
  }

  /// Check if a user is blocked by another user
  Future<bool> isUserBlocked({
    required String currentUserId,
    required String targetUserId,
  }) async {
    try {
      final doc = await _firestore
          .collection('blocked_users')
          .doc('${currentUserId}_$targetUserId')
          .get();
      
      if (!doc.exists) return false;
      
      final data = doc.data()!;
      return data['isActive'] == true;
    } catch (e) {
      Logger.error('Error checking if user is blocked: $e');
      return false;
    }
  }

  /// Get blocking statistics for a user
  Future<Map<String, dynamic>> getBlockingStats(String userId) async {
    try {
      final blockedQuery = await _firestore
          .collection('blocked_users')
          .where('blockerId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      final blockedByQuery = await _firestore
          .collection('blocked_users')
          .where('blockedId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      return {
        'blockedCount': blockedQuery.docs.length,
        'blockedByCount': blockedByQuery.docs.length,
        'totalBlocks': blockedQuery.docs.length + blockedByQuery.docs.length,
      };
    } catch (e) {
      Logger.error('Error getting blocking stats: $e');
      return {
        'blockedCount': 0,
        'blockedByCount': 0,
        'totalBlocks': 0,
      };
    }
  }

  /// Report a user for inappropriate behavior
  Future<bool> reportUser({
    required String reporterId,
    required String reportedUserId,
    required String reason,
    required String category,
    String? description,
    List<String>? evidenceUrls,
  }) async {
    try {
      final reportRef = _firestore.collection('user_reports').doc();
      
      await reportRef.set({
        'reporterId': reporterId,
        'reportedUserId': reportedUserId,
        'reason': reason,
        'category': category,
        'description': description,
        'evidenceUrls': evidenceUrls ?? [],
        'status': 'pending',
        'reportedAt': FieldValue.serverTimestamp(),
        'metadata': {
          'ipAddress': 'unknown',
          'userAgent': 'mobile_app',
        },
      });

      Logger.info('User $reportedUserId reported by $reporterId for $reason');
      return true;
    } catch (e) {
      Logger.error('Error reporting user: $e');
      return false;
    }
  }

  /// Get user reports for moderation
  Future<List<Map<String, dynamic>>> getUserReports({
    String? status,
    int limit = 50,
  }) async {
    try {
      Query query = _firestore
          .collection('user_reports')
          .orderBy('reportedAt', descending: true)
          .limit(limit);

      if (status != null) {
        query = query.where('status', isEqualTo: status);
      }

      final querySnapshot = await query.get();
      
      return querySnapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting user reports: $e');
      return [];
    }
  }

  /// Update report status (for moderation)
  Future<bool> updateReportStatus({
    required String reportId,
    required String status,
    String? moderatorId,
    String? notes,
  }) async {
    try {
      await _firestore.collection('user_reports').doc(reportId).update({
        'status': status,
        'moderatorId': moderatorId,
        'moderatorNotes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Report $reportId status updated to $status');
      return true;
    } catch (e) {
      Logger.error('Error updating report status: $e');
      return false;
    }
  }
}
