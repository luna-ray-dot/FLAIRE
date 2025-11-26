import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../utils/logger.dart';
import '../../utils/haptics_service.dart';
import '../../utils/notification_integration.dart';
import 'lp_economy_service.dart';
import 'marketplace_service.dart';

/// Bundle/Collection Service
/// Enables purchasing curated collections with discounts
/// Enterprise feature for marketplace enhancement
class BundleService {
  factory BundleService() => _instance;
  BundleService._internal();
  static final BundleService _instance = BundleService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final HapticsService _haptics = HapticsService();
  final LPEconomyService _lpService = LPEconomyService();
  final MarketplaceService _marketplaceService = MarketplaceService();

  // ============================================================================
  // BUNDLE MANAGEMENT
  // ============================================================================

  /// Create a new bundle
  Future<String> createBundle({
    required String curatorId,
    required String title,
    required String description,
    required List<String> itemIds,
    required int discountPercent, // 5-50%
    String? imageUrl,
    BundleType type = BundleType.userCreated,
  }) async {
    try {
      Logger.info('Creating bundle: $title with ${itemIds.length} items');

      if (itemIds.length < 2) {
        throw Exception('Bundle must contain at least 2 items');
      }

      if (discountPercent < 5 || discountPercent > 50) {
        throw Exception('Discount must be between 5% and 50%');
      }

      // Calculate total price and discounted price
      int totalOriginalPrice = 0;
      final validItemIds = <String>[];

      for (final itemId in itemIds) {
        final itemDoc =
            await _firestore.collection('marketplace_items').doc(itemId).get();

        if (itemDoc.exists) {
          final item = MarketplaceItem.fromFirestore(itemDoc);
          if (item.isPublished) {
            totalOriginalPrice += item.priceLP;
            validItemIds.add(itemId);
          }
        }
      }

      if (validItemIds.length < 2) {
        throw Exception('Not enough valid items for bundle');
      }

      final discountAmount =
          (totalOriginalPrice * discountPercent / 100).round();
      final bundlePrice = totalOriginalPrice - discountAmount;

      // Get curator name
      final curatorName = await _getCuratorName(curatorId);

      final bundleData = {
        'curatorId': curatorId,
        'curatorName': curatorName,
        'title': title,
        'description': description,
        'itemIds': validItemIds,
        'itemCount': validItemIds.length,
        'originalPrice': totalOriginalPrice,
        'discountPercent': discountPercent,
        'discountAmount': discountAmount,
        'bundlePrice': bundlePrice,
        'imageUrl': imageUrl,
        'type': type.toString().split('.').last,
        'status': BundleStatus.active.toString().split('.').last,
        'purchaseCount': 0,
        'totalRevenue': 0,
        'avgRating': 0.0,
        'ratingCount': 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final docRef =
          await _firestore.collection('marketplace_bundles').add(bundleData);

      _haptics.success();
      Logger.info('Bundle created: ${docRef.id}');

      return docRef.id;
    } catch (e) {
      Logger.error('Error creating bundle: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Get bundle by ID
  Future<MarketplaceBundle?> getBundle(String bundleId) async {
    try {
      final doc = await _firestore
          .collection('marketplace_bundles')
          .doc(bundleId)
          .get();

      if (!doc.exists) return null;

      return MarketplaceBundle.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting bundle: $e');
      return null;
    }
  }

  /// Get all active bundles
  Future<List<MarketplaceBundle>> getActiveBundles({
    BundleType? typeFilter,
    int limit = 20,
  }) async {
    try {
      Query query = _firestore.collection('marketplace_bundles').where('status',
          isEqualTo: BundleStatus.active.toString().split('.').last);

      if (typeFilter != null) {
        query = query.where('type',
            isEqualTo: typeFilter.toString().split('.').last);
      }

      final snapshot = await query
          .orderBy('purchaseCount', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => MarketplaceBundle.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting bundles: $e');
      return [];
    }
  }

  /// Get featured bundles (Editor's Picks)
  Future<List<MarketplaceBundle>> getFeaturedBundles({int limit = 5}) async {
    return getActiveBundles(typeFilter: BundleType.editorsPick, limit: limit);
  }

  /// Get bundles by curator
  Future<List<MarketplaceBundle>> getBundlesByCurator(String curatorId) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_bundles')
          .where('curatorId', isEqualTo: curatorId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => MarketplaceBundle.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting curator bundles: $e');
      return [];
    }
  }

  /// Get bundle items with full details
  Future<List<MarketplaceItem>> getBundleItems(String bundleId) async {
    try {
      final bundle = await getBundle(bundleId);
      if (bundle == null) return [];

      final items = <MarketplaceItem>[];
      for (final itemId in bundle.itemIds) {
        final itemDoc =
            await _firestore.collection('marketplace_items').doc(itemId).get();

        if (itemDoc.exists) {
          items.add(MarketplaceItem.fromFirestore(itemDoc));
        }
      }

      return items;
    } catch (e) {
      Logger.error('Error getting bundle items: $e');
      return [];
    }
  }

  // ============================================================================
  // BUNDLE PURCHASE
  // ============================================================================

  /// Check if user owns all items in bundle
  Future<BundleOwnershipStatus> checkBundleOwnership(
    String userId,
    String bundleId,
  ) async {
    try {
      final bundle = await getBundle(bundleId);
      if (bundle == null) {
        return BundleOwnershipStatus(
          ownedItemIds: [],
          unownedItemIds: [],
          fullyOwned: false,
        );
      }

      final ownedItems = <String>[];
      final unownedItems = <String>[];

      for (final itemId in bundle.itemIds) {
        final isUnlocked =
            await _marketplaceService.isItemUnlocked(userId, itemId);
        if (isUnlocked) {
          ownedItems.add(itemId);
        } else {
          unownedItems.add(itemId);
        }
      }

      return BundleOwnershipStatus(
        ownedItemIds: ownedItems,
        unownedItemIds: unownedItems,
        fullyOwned: unownedItems.isEmpty,
      );
    } catch (e) {
      Logger.error('Error checking bundle ownership: $e');
      return BundleOwnershipStatus(
        ownedItemIds: [],
        unownedItemIds: [],
        fullyOwned: false,
      );
    }
  }

  /// Calculate effective bundle price (excluding already owned items)
  Future<BundlePriceBreakdown> calculateEffectivePrice(
    String userId,
    String bundleId,
  ) async {
    try {
      final bundle = await getBundle(bundleId);
      if (bundle == null) {
        throw Exception('Bundle not found');
      }

      final ownership = await checkBundleOwnership(userId, bundleId);

      if (ownership.fullyOwned) {
        return BundlePriceBreakdown(
          originalPrice: bundle.originalPrice,
          discountPercent: bundle.discountPercent,
          discountAmount: bundle.discountAmount,
          bundlePrice: bundle.bundlePrice,
          alreadyOwnedValue: bundle.originalPrice,
          effectivePrice: 0,
          itemsToPurchase: 0,
        );
      }

      // Calculate price for unowned items only
      int unownedOriginalPrice = 0;
      for (final itemId in ownership.unownedItemIds) {
        final itemDoc =
            await _firestore.collection('marketplace_items').doc(itemId).get();

        if (itemDoc.exists) {
          final item = MarketplaceItem.fromFirestore(itemDoc);
          unownedOriginalPrice += item.priceLP;
        }
      }

      // Apply bundle discount to remaining items
      final effectiveDiscount =
          (unownedOriginalPrice * bundle.discountPercent / 100).round();
      final effectivePrice = unownedOriginalPrice - effectiveDiscount;

      final ownedValue = bundle.originalPrice - unownedOriginalPrice;

      return BundlePriceBreakdown(
        originalPrice: bundle.originalPrice,
        discountPercent: bundle.discountPercent,
        discountAmount: effectiveDiscount,
        bundlePrice: bundle.bundlePrice,
        alreadyOwnedValue: ownedValue,
        effectivePrice: effectivePrice,
        itemsToPurchase: ownership.unownedItemIds.length,
      );
    } catch (e) {
      Logger.error('Error calculating effective price: $e');
      rethrow;
    }
  }

  /// Purchase bundle
  Future<BundlePurchaseResult> purchaseBundle({
    required String userId,
    required String bundleId,
  }) async {
    try {
      Logger.info('Processing bundle purchase: $bundleId for user $userId');

      final bundle = await getBundle(bundleId);
      if (bundle == null) {
        throw Exception('Bundle not found');
      }

      if (bundle.status != BundleStatus.active) {
        throw Exception('Bundle is not available');
      }

      // Check ownership and calculate effective price
      final priceBreakdown = await calculateEffectivePrice(userId, bundleId);

      if (priceBreakdown.itemsToPurchase == 0) {
        throw Exception('You already own all items in this bundle');
      }

      // Check user's LP balance
      final wallet = await _lpService.getWallet(userId);
      if (wallet.balance < priceBreakdown.effectivePrice) {
        throw Exception('Insufficient LP balance');
      }

      // Get items to purchase
      final ownership = await checkBundleOwnership(userId, bundleId);
      final purchasedItems = <MarketplaceItem>[];
      final failedItems = <String>[];

      await _firestore.runTransaction((txn) async {
        // Deduct total from buyer
        await _lpService.spendLP(
          userId: userId,
          amount: priceBreakdown.effectivePrice,
          type: LPTransactionType.bundlePurchased,
          source: 'Bundle: ${bundle.title}',
          relatedItemId: bundleId,
          metadata: {
            'bundleId': bundleId,
            'bundleTitle': bundle.title,
            'itemCount': priceBreakdown.itemsToPurchase,
            'discountPercent': bundle.discountPercent,
            'originalPrice': priceBreakdown.originalPrice,
            'effectivePrice': priceBreakdown.effectivePrice,
          },
        );

        // Process each unowned item
        for (final itemId in ownership.unownedItemIds) {
          try {
            final itemDoc = await _firestore
                .collection('marketplace_items')
                .doc(itemId)
                .get();

            if (!itemDoc.exists) {
              failedItems.add(itemId);
              continue;
            }

            final item = MarketplaceItem.fromFirestore(itemDoc);

            // Calculate creator earnings (70% of discounted item price)
            final itemDiscountedPrice =
                (item.priceLP * (100 - bundle.discountPercent) / 100).round();
            final creatorEarnings = (itemDiscountedPrice * 0.70).round();

            // Award LP to creator
            final soldType = item.type == MarketplaceItemType.note
                ? LPTransactionType.noteSold
                : LPTransactionType.deckSold;

            await _lpService.awardLP(
              userId: item.creatorId,
              amount: creatorEarnings,
              type: soldType,
              source: 'Bundle sale: ${item.title}',
              relatedItemId: item.id,
              metadata: {
                'bundleId': bundleId,
                'bundleTitle': bundle.title,
              },
              showNotification: true,
            );

            // Create unlock record
            txn.set(_firestore.collection('marketplace_unlocks').doc(), {
              'userId': userId,
              'itemId': item.id,
              'itemType': item.type.toString().split('.').last,
              'creatorId': item.creatorId,
              'pricePaid': itemDiscountedPrice,
              'fromBundle': true,
              'bundleId': bundleId,
              'unlockedAt': FieldValue.serverTimestamp(),
            });

            // Update item stats
            txn.update(
                _firestore.collection('marketplace_items').doc(item.id), {
              'unlockCount': FieldValue.increment(1),
              'totalRevenue': FieldValue.increment(itemDiscountedPrice),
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
            Logger.error('Failed to process bundle item $itemId: $e');
            failedItems.add(itemId);
          }
        }

        // Update bundle stats
        txn.update(_firestore.collection('marketplace_bundles').doc(bundleId), {
          'purchaseCount': FieldValue.increment(1),
          'totalRevenue': FieldValue.increment(priceBreakdown.effectivePrice),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      // Import decks to user's collection
      for (final item in purchasedItems) {
        if (item.type == MarketplaceItemType.deck && item.fullDeckRef != null) {
          await _importDeckToUserCollection(userId, item);
        }
      }

      _haptics.heavyImpact();

      // Notify curator of bundle sale
      if (bundle.curatorId != userId) {
        // Award curator a small commission (5% of effective price)
        final curatorCommission =
            (priceBreakdown.effectivePrice * 0.05).round();
        if (curatorCommission > 0) {
          await _lpService.awardLP(
            userId: bundle.curatorId,
            amount: curatorCommission,
            type: LPTransactionType.bundleSold,
            source: 'Bundle curation commission: ${bundle.title}',
            relatedItemId: bundleId,
            showNotification: true,
          );
        }
      }

      // Send notification to buyer
      await NotificationIntegration.itemUnlocked(
        buyerId: userId,
        itemTitle: 'Bundle: ${bundle.title} (${purchasedItems.length} items)',
        itemId: bundleId,
        lpSpent: priceBreakdown.effectivePrice,
      );

      Logger.info('Bundle purchase completed: ${purchasedItems.length} items');

      return BundlePurchaseResult(
        success: true,
        purchasedItems: purchasedItems,
        failedItemIds: failedItems,
        totalSpent: priceBreakdown.effectivePrice,
        discountSaved: priceBreakdown.discountAmount,
      );
    } catch (e) {
      Logger.error('Bundle purchase failed: $e');
      _haptics.error();
      return BundlePurchaseResult(
        success: false,
        purchasedItems: [],
        failedItemIds: [],
        totalSpent: 0,
        discountSaved: 0,
        errorMessage: e.toString(),
      );
    }
  }

  /// Import deck to user's collection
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
    } catch (e) {
      Logger.error('Error importing deck: $e');
    }
  }

  Future<String> _getCuratorName(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        return data?['displayName'] as String? ??
            data?['name'] as String? ??
            'Curator';
      }
      return 'Curator';
    } catch (e) {
      return 'Curator';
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
  // BUNDLE RATING
  // ============================================================================

  /// Rate a bundle
  Future<void> rateBundle({
    required String userId,
    required String bundleId,
    required double rating,
    String? review,
  }) async {
    try {
      if (rating < 1 || rating > 5) {
        throw Exception('Rating must be between 1 and 5');
      }

      // Check if user purchased the bundle
      final purchaseCheck = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId)
          .where('bundleId', isEqualTo: bundleId)
          .limit(1)
          .get();

      if (purchaseCheck.docs.isEmpty) {
        throw Exception('You must purchase the bundle to rate it');
      }

      // Check for existing rating
      final existingRating = await _firestore
          .collection('bundle_ratings')
          .where('userId', isEqualTo: userId)
          .where('bundleId', isEqualTo: bundleId)
          .limit(1)
          .get();

      if (existingRating.docs.isNotEmpty) {
        // Update existing rating
        await existingRating.docs.first.reference.update({
          'rating': rating,
          'review': review,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Create new rating
        await _firestore.collection('bundle_ratings').add({
          'userId': userId,
          'bundleId': bundleId,
          'rating': rating,
          'review': review,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Recalculate average rating
      await _recalculateBundleRating(bundleId);

      _haptics.lightImpact();
      Logger.info('Bundle rated: $bundleId - $rating stars');
    } catch (e) {
      Logger.error('Error rating bundle: $e');
      rethrow;
    }
  }

  Future<void> _recalculateBundleRating(String bundleId) async {
    try {
      final ratings = await _firestore
          .collection('bundle_ratings')
          .where('bundleId', isEqualTo: bundleId)
          .get();

      if (ratings.docs.isEmpty) return;

      double sum = 0;
      for (final doc in ratings.docs) {
        sum += (doc['rating'] as num).toDouble();
      }

      final avgRating = sum / ratings.docs.length;

      await _firestore.collection('marketplace_bundles').doc(bundleId).update({
        'avgRating': avgRating,
        'ratingCount': ratings.docs.length,
      });
    } catch (e) {
      Logger.error('Error recalculating bundle rating: $e');
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Bundle Type
enum BundleType {
  userCreated, // Created by users
  editorsPick, // Curated by platform
  seasonal, // Back-to-school, finals, etc.
  subjectPack, // Subject-specific bundles
  beginnerPack, // For new users
}

/// Bundle Status
enum BundleStatus {
  active,
  inactive,
  expired,
}

/// Marketplace Bundle Model
class MarketplaceBundle {
  final String id;
  final String curatorId;
  final String curatorName;
  final String title;
  final String description;
  final List<String> itemIds;
  final int itemCount;
  final int originalPrice;
  final int discountPercent;
  final int discountAmount;
  final int bundlePrice;
  final String? imageUrl;
  final BundleType type;
  final BundleStatus status;
  final int purchaseCount;
  final int totalRevenue;
  final double avgRating;
  final int ratingCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  MarketplaceBundle({
    required this.id,
    required this.curatorId,
    required this.curatorName,
    required this.title,
    required this.description,
    required this.itemIds,
    required this.itemCount,
    required this.originalPrice,
    required this.discountPercent,
    required this.discountAmount,
    required this.bundlePrice,
    this.imageUrl,
    required this.type,
    required this.status,
    required this.purchaseCount,
    required this.totalRevenue,
    required this.avgRating,
    required this.ratingCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory MarketplaceBundle.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MarketplaceBundle(
      id: doc.id,
      curatorId: data['curatorId'] ?? '',
      curatorName: data['curatorName'] ?? 'Curator',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      itemIds: List<String>.from(data['itemIds'] ?? []),
      itemCount: data['itemCount'] ?? 0,
      originalPrice: data['originalPrice'] ?? 0,
      discountPercent: data['discountPercent'] ?? 0,
      discountAmount: data['discountAmount'] ?? 0,
      bundlePrice: data['bundlePrice'] ?? 0,
      imageUrl: data['imageUrl'],
      type: BundleType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => BundleType.userCreated,
      ),
      status: BundleStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => BundleStatus.active,
      ),
      purchaseCount: data['purchaseCount'] ?? 0,
      totalRevenue: data['totalRevenue'] ?? 0,
      avgRating: (data['avgRating'] ?? 0.0).toDouble(),
      ratingCount: data['ratingCount'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  int get savings => discountAmount;
  bool get isActive => status == BundleStatus.active;
}

/// Bundle Ownership Status
class BundleOwnershipStatus {
  final List<String> ownedItemIds;
  final List<String> unownedItemIds;
  final bool fullyOwned;

  BundleOwnershipStatus({
    required this.ownedItemIds,
    required this.unownedItemIds,
    required this.fullyOwned,
  });

  int get ownedCount => ownedItemIds.length;
  int get unownedCount => unownedItemIds.length;
  int get totalCount => ownedItemIds.length + unownedItemIds.length;
}

/// Bundle Price Breakdown
class BundlePriceBreakdown {
  final int originalPrice;
  final int discountPercent;
  final int discountAmount;
  final int bundlePrice;
  final int alreadyOwnedValue;
  final int effectivePrice;
  final int itemsToPurchase;

  BundlePriceBreakdown({
    required this.originalPrice,
    required this.discountPercent,
    required this.discountAmount,
    required this.bundlePrice,
    required this.alreadyOwnedValue,
    required this.effectivePrice,
    required this.itemsToPurchase,
  });

  bool get hasOwnedItems => alreadyOwnedValue > 0;
  int get totalSavings => originalPrice - effectivePrice;
}

/// Bundle Purchase Result
class BundlePurchaseResult {
  final bool success;
  final List<MarketplaceItem> purchasedItems;
  final List<String> failedItemIds;
  final int totalSpent;
  final int discountSaved;
  final String? errorMessage;

  BundlePurchaseResult({
    required this.success,
    required this.purchasedItems,
    required this.failedItemIds,
    required this.totalSpent,
    required this.discountSaved,
    this.errorMessage,
  });

  int get successCount => purchasedItems.length;
  int get failCount => failedItemIds.length;
}
