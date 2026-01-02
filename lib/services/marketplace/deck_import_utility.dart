import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';

/// Shared utility for importing purchased decks to user's collection
/// Extracted to avoid code duplication across marketplace services
class DeckImportUtility {
  factory DeckImportUtility() => _instance;
  DeckImportUtility._internal();
  static final DeckImportUtility _instance = DeckImportUtility._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Import a purchased deck to user's flashcard collection
  /// 
  /// This copies the deck cards from the marketplace to the user's personal collection,
  /// allowing them to study the purchased content.
  Future<String?> importDeckToUserCollection(
    String userId,
    MarketplaceItem deck,
  ) async {
    try {
      if (deck.fullDeckRef == null) {
        Logger.warning('Cannot import deck ${deck.id}: no fullDeckRef');
        return null;
      }

      // Fetch cards from marketplace deck
      final cardsSnapshot = await _firestore
          .collection('marketplace_decks')
          .doc(deck.fullDeckRef)
          .collection('cards')
          .orderBy('order')
          .get();

      if (cardsSnapshot.docs.isEmpty) {
        Logger.warning('Cannot import deck ${deck.id}: no cards found');
        return null;
      }

      // Create deck in user's collection
      final userDeckRef = await _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcard_decks')
          .add({
        'title': deck.title,
        'description': deck.description,
        'subject': deck.subject,
        'tags': deck.tags,
        'cardCount': deck.cardCount,
        'isPurchased': true,
        'marketplaceItemId': deck.id,
        'originalCreatorId': deck.creatorId,
        'createdAt': FieldValue.serverTimestamp(),
        'lastStudied': null,
        'masteryLevel': 0.0,
      });

      // Copy cards to user's deck
      final batch = _firestore.batch();
      for (final cardDoc in cardsSnapshot.docs) {
        final cardRef = userDeckRef.collection('cards').doc();
        final cardData = Map<String, dynamic>.from(cardDoc.data());
        // Reset study progress for new owner
        cardData['masteryLevel'] = 0.0;
        cardData['reviewCount'] = 0;
        cardData['lastReviewed'] = null;
        cardData['nextReview'] = null;
        batch.set(cardRef, cardData);
      }
      await batch.commit();

      Logger.info('Deck imported to user collection: ${userDeckRef.id}');
      return userDeckRef.id;
    } catch (e) {
      Logger.error('Error importing deck ${deck.id}: $e');
      return null;
    }
  }

  /// Batch import multiple decks (e.g., for cart checkout or bundle purchase)
  Future<Map<String, String?>> importMultipleDecks(
    String userId,
    List<MarketplaceItem> decks,
  ) async {
    final results = <String, String?>{};
    
    for (final deck in decks) {
      if (deck.type == MarketplaceItemType.deck && deck.fullDeckRef != null) {
        final importedDeckId = await importDeckToUserCollection(userId, deck);
        results[deck.id] = importedDeckId;
      }
    }
    
    return results;
  }

  /// Check if a deck has already been imported to user's collection
  Future<bool> isDeckImported(String userId, String marketplaceItemId) async {
    try {
      final existingDeck = await _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcard_decks')
          .where('marketplaceItemId', isEqualTo: marketplaceItemId)
          .limit(1)
          .get();

      return existingDeck.docs.isNotEmpty;
    } catch (e) {
      Logger.error('Error checking deck import status: $e');
      return false;
    }
  }

  /// Get user's imported deck ID for a marketplace item
  Future<String?> getImportedDeckId(String userId, String marketplaceItemId) async {
    try {
      final existingDeck = await _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcard_decks')
          .where('marketplaceItemId', isEqualTo: marketplaceItemId)
          .limit(1)
          .get();

      if (existingDeck.docs.isNotEmpty) {
        return existingDeck.docs.first.id;
      }
      return null;
    } catch (e) {
      Logger.error('Error getting imported deck ID: $e');
      return null;
    }
  }
}

