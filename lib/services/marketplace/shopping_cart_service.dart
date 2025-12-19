import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../utils/logger.dart';
import '../../utils/haptics_service.dart';
import '../../utils/notification_integration.dart';
import '../app_sound_notification_service.dart';
import 'lp_economy_service.dart';
import 'marketplace_service.dart';

/// Shopping Cart Service
/// Enables multi-item checkout with bulk discounts
/// Enterprise feature for marketplace enhancement
class ShoppingCartService {
  factory ShoppingCartService() => _instance;
  ShoppingCartService._internal();
  static final ShoppingCartService _instance = ShoppingCartService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HapticsService _haptics = HapticsService();
  final LPEconomyService _lpService = LPEconomyService();
  final MarketplaceService _marketplaceService = MarketplaceService();

  // Bulk discount thresholds
  static const Map<int, double> bulkDiscounts = {
    3: 0.05, // 5% off for 3+ items
    5: 0.10, // 10% off for 5+ items
    10: 0.15, // 15% off for 10+ items
  };

  // ============================================================================
  // CART MANAGEMENT
  // ============================================================================

  /// Get user's cart
  Future<ShoppingCart> getCart(String userId) async {
    try {
      final cartDoc =
          await _firestore.collection('shopping_carts').doc(userId).get();

      if (!cartDoc.exists) {
        return ShoppingCart(
          userId: userId,
          items: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }

      return ShoppingCart.fromFirestore(cartDoc);
    } catch (e) {
      Logger.error('Error getting cart: $e');
      return ShoppingCart(
        userId: userId,
        items: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
  }

  /// Add item to cart
  Future<void> addToCart({
    required String userId,
    required String itemId,
  }) async {
    try {
      Logger.info('Adding item $itemId to cart for user $userId');

      // Check if item exists and is published
      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();

      if (!itemDoc.exists) {
        throw Exception('Item not found');
      }

      final item = MarketplaceItem.fromFirestore(itemDoc);

      if (!item.isPublished) {
        throw Exception('Item is not available');
      }

      // Check if user already owns this item
      final isUnlocked =
          await _marketplaceService.isItemUnlocked(userId, itemId);
      if (isUnlocked) {
        throw Exception('You already own this item');
      }

      // Check if user is the creator
      if (item.creatorId == userId) {
        throw Exception('Cannot add your own item to cart');
      }

      // Get or create cart
      final cartRef = _firestore.collection('shopping_carts').doc(userId);
      final cartDoc = await cartRef.get();

      if (cartDoc.exists) {
        // Check if item already in cart
        final cartData = cartDoc.data()!;
        final existingItems = List<String>.from(cartData['itemIds'] ?? []);

        if (existingItems.contains(itemId)) {
          throw Exception('Item already in cart');
        }

        // Add to existing cart
        await cartRef.update({
          'itemIds': FieldValue.arrayUnion([itemId]),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Create new cart
        await cartRef.set({
          'userId': userId,
          'itemIds': [itemId],
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      _haptics.success();

      // 🔊 Play add to cart sound
      await AppSoundNotificationService.instance
          .onAddToCart(itemName: item.title);

      Logger.info('Item added to cart successfully');
    } catch (e) {
      Logger.error('Error adding to cart: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Remove item from cart
  Future<void> removeFromCart({
    required String userId,
    required String itemId,
  }) async {
    try {
      Logger.info('Removing item $itemId from cart for user $userId');

      await _firestore.collection('shopping_carts').doc(userId).update({
        'itemIds': FieldValue.arrayRemove([itemId]),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      _haptics.lightImpact();

      // 🔊 Play remove from cart sound
      await AppSoundNotificationService.instance
          .onRemoveFromCart(itemName: 'Item');

      Logger.info('Item removed from cart');
    } catch (e) {
      Logger.error('Error removing from cart: $e');
      rethrow;
    }
  }

  /// Clear entire cart
  Future<void> clearCart(String userId) async {
    try {
      await _firestore.collection('shopping_carts').doc(userId).delete();
      _haptics.lightImpact();
      Logger.info('Cart cleared for user $userId');
    } catch (e) {
      Logger.error('Error clearing cart: $e');
      rethrow;
    }
  }

  /// Get cart items with full details
  Future<List<MarketplaceItem>> getCartItems(String userId) async {
    try {
      final cart = await getCart(userId);

      if (cart.items.isEmpty) return [];

      // Fetch all items
      final items = <MarketplaceItem>[];
      for (final itemId in cart.items) {
        final itemDoc =
            await _firestore.collection('marketplace_items').doc(itemId).get();

        if (itemDoc.exists) {
          items.add(MarketplaceItem.fromFirestore(itemDoc));
        }
      }

      return items;
    } catch (e) {
      Logger.error('Error getting cart items: $e');
      return [];
    }
  }

  /// Get cart count
  Future<int> getCartCount(String userId) async {
    try {
      final cart = await getCart(userId);
      return cart.items.length;
    } catch (e) {
      return 0;
    }
  }

  /// Watch cart changes in real-time
  Stream<ShoppingCart> watchCart(String userId) {
    return _firestore
        .collection('shopping_carts')
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) {
        return ShoppingCart(
          userId: userId,
          items: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }
      return ShoppingCart.fromFirestore(doc);
    });
  }

  // ============================================================================
  // CHECKOUT
  // ============================================================================

  /// Calculate cart totals with discounts
  Future<CartSummary> calculateCartSummary(String userId) async {
    try {
      final items = await getCartItems(userId);

      if (items.isEmpty) {
        return CartSummary(
          itemCount: 0,
          subtotal: 0,
          bulkDiscount: 0,
          bulkDiscountPercent: 0,
          total: 0,
          items: [],
        );
      }

      // Calculate subtotal
      final subtotal =
          items.fold<int>(0, (total, item) => total + item.priceLP);

      // Calculate bulk discount
      double discountPercent = 0;
      for (final entry in bulkDiscounts.entries) {
        if (items.length >= entry.key) {
          discountPercent = entry.value;
        }
      }

      final bulkDiscount = (subtotal * discountPercent).round();
      final total = subtotal - bulkDiscount;

      return CartSummary(
        itemCount: items.length,
        subtotal: subtotal,
        bulkDiscount: bulkDiscount,
        bulkDiscountPercent: (discountPercent * 100).round(),
        total: total,
        items: items,
      );
    } catch (e) {
      Logger.error('Error calculating cart summary: $e');
      rethrow;
    }
  }

  /// Checkout cart - purchase all items
  Future<CheckoutResult> checkout(String userId) async {
    try {
      Logger.info('Processing checkout for user $userId');

      // Get cart summary
      final summary = await calculateCartSummary(userId);

      if (summary.items.isEmpty) {
        throw Exception('Cart is empty');
      }

      // Check user's LP balance
      final wallet = await _lpService.getWallet(userId);
      if (wallet.balance < summary.total) {
        throw Exception('Insufficient LP balance');
      }

      // Process purchase in transaction
      final purchasedItems = <MarketplaceItem>[];
      final failedItems = <String>[];

      await _firestore.runTransaction((txn) async {
        // Deduct total from buyer
        await _lpService.spendLP(
          userId: userId,
          amount: summary.total,
          type: LPTransactionType.cartCheckout,
          source: 'Cart checkout: ${summary.itemCount} items',
          metadata: {
            'itemCount': summary.itemCount,
            'subtotal': summary.subtotal,
            'bulkDiscount': summary.bulkDiscount,
            'total': summary.total,
          },
        );

        // Process each item
        for (final item in summary.items) {
          try {
            // Check if not already unlocked
            final isUnlocked =
                await _marketplaceService.isItemUnlocked(userId, item.id);
            if (isUnlocked) {
              failedItems.add(item.id);
              continue;
            }

            // Calculate creator earnings (70% of item price, not discounted)
            final creatorEarnings = (item.priceLP * 0.70).round();

            // Award LP to creator
            final soldType = item.type == MarketplaceItemType.note
                ? LPTransactionType.noteSold
                : LPTransactionType.deckSold;

            await _lpService.awardLP(
              userId: item.creatorId,
              amount: creatorEarnings,
              type: soldType,
              source: 'Sold: ${item.title}',
              relatedItemId: item.id,
              showNotification: true,
            );

            // Create unlock record
            txn.set(_firestore.collection('marketplace_unlocks').doc(), {
              'userId': userId,
              'itemId': item.id,
              'itemType': item.type.toString().split('.').last,
              'creatorId': item.creatorId,
              'pricePaid': item.priceLP,
              'fromCart': true,
              'unlockedAt': FieldValue.serverTimestamp(),
            });

            // Update item stats
            txn.update(
                _firestore.collection('marketplace_items').doc(item.id), {
              'unlockCount': FieldValue.increment(1),
              'totalRevenue': FieldValue.increment(item.priceLP),
              'lastUpdated': FieldValue.serverTimestamp(),
            });

            purchasedItems.add(item);

            // Notify creator
            final buyerName = await _getBuyerName(userId);
            await NotificationIntegration.itemPurchased(
              creatorId: item.creatorId,
              buyerName: buyerName,
              itemTitle: item.title,
              lpEarned: creatorEarnings,
              itemId: item.id,
            );
          } catch (e) {
            Logger.error('Failed to process item ${item.id}: $e');
            failedItems.add(item.id);
          }
        }
      });

      // Clear cart after successful checkout
      await clearCart(userId);

      // Import decks to user's collection
      for (final item in purchasedItems) {
        if (item.type == MarketplaceItemType.deck && item.fullDeckRef != null) {
          await _importDeckToUserCollection(userId, item);
        }
      }

      _haptics.heavyImpact();

      // Send checkout notification to buyer
      await NotificationIntegration.itemUnlocked(
        buyerId: userId,
        itemTitle: '${purchasedItems.length} items from cart',
        itemId: 'cart_checkout',
        lpSpent: summary.total,
      );

      // 🔊 Play checkout success sound
      await AppSoundNotificationService.instance.onCheckoutComplete(
        userId: userId,
        itemCount: purchasedItems.length,
        totalSpent: summary.total,
      );

      Logger.info(
          'Checkout completed: ${purchasedItems.length} items purchased');

      return CheckoutResult(
        success: true,
        purchasedItems: purchasedItems,
        failedItemIds: failedItems,
        totalSpent: summary.total,
        bulkDiscountApplied: summary.bulkDiscount,
      );
    } catch (e) {
      Logger.error('Checkout failed: $e');
      _haptics.error();
      return CheckoutResult(
        success: false,
        purchasedItems: [],
        failedItemIds: [],
        totalSpent: 0,
        bulkDiscountApplied: 0,
        errorMessage: e.toString(),
      );
    }
  }

  /// Import deck to user's collection after purchase
  Future<void> _importDeckToUserCollection(
      String userId, MarketplaceItem deck) async {
    try {
      if (deck.fullDeckRef == null) return;

      final cardsSnapshot = await _firestore
          .collection('marketplace_decks')
          .doc(deck.fullDeckRef)
          .collection('cards')
          .orderBy('order')
          .get();

      if (cardsSnapshot.docs.isEmpty) return;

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
        'createdAt': FieldValue.serverTimestamp(),
      });

      final batch = _firestore.batch();
      for (final cardDoc in cardsSnapshot.docs) {
        final cardRef = userDeckRef.collection('cards').doc();
        batch.set(cardRef, cardDoc.data());
      }
      await batch.commit();

      Logger.info('Deck imported to user collection: ${userDeckRef.id}');
    } catch (e) {
      Logger.error('Error importing deck: $e');
    }
  }

  Future<String> _getBuyerName(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        return data?['displayName'] as String? ??
            data?['name'] as String? ??
            'User';
      }
      return 'User';
    } catch (e) {
      return 'User';
    }
  }

  // ============================================================================
  // BUNDLE DISCOUNT INTEGRATION
  // ============================================================================

  /// Get eligible bundle discounts for cart items
  Future<List<dynamic>> getEligibleBundles(String userId) async {
    try {
      final cart = await getCart(userId);
      if (cart.items.isEmpty) return [];

      // Get eligible bundles from marketplace service
      final itemIds = cart.items;
      final bundles = await _marketplaceService.getEligibleBundles(itemIds);

      return bundles;
    } catch (e) {
      Logger.error('Error getting eligible bundles: $e');
      return [];
    }
  }

  /// Get bundle preview for cart
  Future<Map<String, dynamic>?> getBundlePreview(String userId) async {
    try {
      final cart = await getCart(userId);
      if (cart.items.isEmpty) return null;

      final itemIds = cart.items;
      final preview = await _marketplaceService.getBundlePreview(itemIds);

      return preview;
    } catch (e) {
      Logger.error('Error getting bundle preview: $e');
      return null;
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Shopping Cart Model
class ShoppingCart {
  final String userId;
  final List<String> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  ShoppingCart({
    required this.userId,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ShoppingCart.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ShoppingCart(
      userId: data['userId'] ?? doc.id,
      items: List<String>.from(data['itemIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  int get itemCount => items.length;
}

/// Cart Summary with calculated totals
class CartSummary {
  final int itemCount;
  final int subtotal;
  final int bulkDiscount;
  final int bulkDiscountPercent;
  final int total;
  final List<MarketplaceItem> items;

  CartSummary({
    required this.itemCount,
    required this.subtotal,
    required this.bulkDiscount,
    required this.bulkDiscountPercent,
    required this.total,
    required this.items,
  });

  bool get hasDiscount => bulkDiscount > 0;
  int get savings => bulkDiscount;
}

/// Checkout Result
class CheckoutResult {
  final bool success;
  final List<MarketplaceItem> purchasedItems;
  final List<String> failedItemIds;
  final int totalSpent;
  final int bulkDiscountApplied;
  final String? errorMessage;

  CheckoutResult({
    required this.success,
    required this.purchasedItems,
    required this.failedItemIds,
    required this.totalSpent,
    required this.bulkDiscountApplied,
    this.errorMessage,
  });

  int get successCount => purchasedItems.length;
  int get failCount => failedItemIds.length;
}
