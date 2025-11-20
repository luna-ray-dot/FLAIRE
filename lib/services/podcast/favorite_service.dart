import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../utils/logger.dart';

/// Service for managing user's favorite podcasts
class FavoriteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get the favorites collection for the current user
  CollectionReference get _favoritesCollection {
    final userId = _auth.currentUser?.uid ?? '';
    return _firestore.collection('users').doc(userId).collection('favorites');
  }

  /// Toggle favorite status for a podcast
  Future<bool> toggleFavorite(String podcastId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final ref = _favoritesCollection.doc(podcastId);
      final doc = await ref.get();

      if (doc.exists) {
        // Remove from favorites
        await ref.delete();
        Logger.info('Removed podcast $podcastId from favorites');
        return false;
      } else {
        // Add to favorites
        await ref.set({
          'podcastId': podcastId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        Logger.info('Added podcast $podcastId to favorites');
        return true;
      }
    } catch (e) {
      Logger.error('Error toggling favorite', null, e);
      rethrow;
    }
  }

  /// Check if a podcast is favorited
  Future<bool> isFavorite(String podcastId) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return false;

      final doc = await _favoritesCollection.doc(podcastId).get();
      return doc.exists;
    } catch (e) {
      Logger.error('Error checking favorite status', null, e);
      return false;
    }
  }

  /// Get all favorite podcast IDs for the current user
  Future<List<String>> getFavoritePodcastIds() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return [];

      final snapshot = await _favoritesCollection.get();
      return snapshot.docs.map((doc) => doc.id).toList();
    } catch (e) {
      Logger.error('Error getting favorite podcasts', null, e);
      return [];
    }
  }

  /// Stream favorite status for a podcast
  Stream<bool> watchFavoriteStatus(String podcastId) {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return Stream.value(false);
    }

    return _favoritesCollection
        .doc(podcastId)
        .snapshots()
        .map((doc) => doc.exists);
  }

  /// Stream all favorite podcast IDs
  Stream<List<String>> watchFavoritePodcastIds() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return Stream.value([]);
    }

    return _favoritesCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => doc.id).toList();
    });
  }

  /// Get count of favorite podcasts
  Future<int> getFavoriteCount() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return 0;

      final snapshot = await _favoritesCollection.get();
      return snapshot.docs.length;
    } catch (e) {
      Logger.error('Error getting favorite count', null, e);
      return 0;
    }
  }

  /// Remove all favorites (used for cleanup/testing)
  Future<void> clearAllFavorites() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final snapshot = await _favoritesCollection.get();
      final batch = _firestore.batch();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      Logger.info('Cleared all favorites for user $userId');
    } catch (e) {
      Logger.error('Error clearing favorites', null, e);
    }
  }
}
