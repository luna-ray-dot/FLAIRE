import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';

/// Service for tracking and retrieving recently viewed marketplace items
class RecentlyViewedService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const int _maxRecentItems = 20;

  /// Record that a user viewed an item
  Future<void> recordView({
    required String userId,
    required String itemId,
  }) async {
    try {
      final docRef = _firestore
          .collection('user_activity')
          .doc(userId)
          .collection('recently_viewed')
          .doc(itemId);

      await docRef.set({
        'itemId': itemId,
        'viewedAt': FieldValue.serverTimestamp(),
      });

      // Clean up old entries (keep only max recent items)
      await _cleanupOldEntries(userId);

      Logger.info('Recorded view: user=$userId, item=$itemId');
    } catch (e) {
      Logger.error('Error recording view: $e');
    }
  }

  /// Get recently viewed items for a user
  Future<List<MarketplaceItem>> getRecentlyViewed(
    String userId, {
    int limit = 10,
  }) async {
    try {
      // Get recently viewed item IDs
      final snapshot = await _firestore
          .collection('user_activity')
          .doc(userId)
          .collection('recently_viewed')
          .orderBy('viewedAt', descending: true)
          .limit(limit)
          .get();

      if (snapshot.docs.isEmpty) {
        return [];
      }

      final itemIds = snapshot.docs.map((doc) => doc.id).toList();

      // Fetch the actual items
      final items = <MarketplaceItem>[];
      for (final itemId in itemIds) {
        try {
          final itemDoc = await _firestore
              .collection('marketplace_items')
              .doc(itemId)
              .get();

          if (itemDoc.exists) {
            final item = MarketplaceItem.fromFirestore(itemDoc);
            // Only include published items
            if (item.status == MarketplaceItemStatus.published) {
              items.add(item);
            }
          }
        } catch (e) {
          // Skip items that can't be loaded
          Logger.warning('Could not load item $itemId: $e');
        }
      }

      return items;
    } on FirebaseException {
      // Rethrow Firebase errors so UI can handle them
      rethrow;
    } catch (e) {
      Logger.error('Error getting recently viewed: $e');
      return [];
    }
  }

  /// Get stream of recently viewed items
  Stream<List<String>> streamRecentlyViewedIds(String userId,
      {int limit = 10}) {
    return _firestore
        .collection('user_activity')
        .doc(userId)
        .collection('recently_viewed')
        .orderBy('viewedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());
  }

  /// Clear recently viewed history
  Future<void> clearHistory(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('user_activity')
          .doc(userId)
          .collection('recently_viewed')
          .get();

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      Logger.info('Cleared recently viewed for user: $userId');
    } catch (e) {
      Logger.error('Error clearing history: $e');
    }
  }

  /// Remove a specific item from history
  Future<void> removeFromHistory(String userId, String itemId) async {
    try {
      await _firestore
          .collection('user_activity')
          .doc(userId)
          .collection('recently_viewed')
          .doc(itemId)
          .delete();

      Logger.info('Removed item $itemId from recently viewed');
    } catch (e) {
      Logger.error('Error removing from history: $e');
    }
  }

  /// Cleanup old entries to maintain max limit
  Future<void> _cleanupOldEntries(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('user_activity')
          .doc(userId)
          .collection('recently_viewed')
          .orderBy('viewedAt', descending: true)
          .get();

      if (snapshot.docs.length > _maxRecentItems) {
        final batch = _firestore.batch();
        final toDelete = snapshot.docs.skip(_maxRecentItems);
        for (final doc in toDelete) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    } catch (e) {
      Logger.error('Error cleaning up old entries: $e');
    }
  }

  /// Get count of recently viewed items
  Future<int> getRecentlyViewedCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('user_activity')
          .doc(userId)
          .collection('recently_viewed')
          .count()
          .get();

      return snapshot.count ?? 0;
    } catch (e) {
      Logger.error('Error getting recently viewed count: $e');
      return 0;
    }
  }
}
