import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/bundle_discount.dart';
import '../../utils/logger.dart';

/// Bundle Discount Service
/// Handles all bundle discount operations including CRUD, pricing calculations, and analytics
class BundleDiscountService {
  static final BundleDiscountService _instance =
      BundleDiscountService._internal();
  factory BundleDiscountService() => _instance;
  BundleDiscountService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== CREATE ====================

  /// Create a new bundle discount
  Future<String> createBundle({
    required String creatorId,
    required String creatorName,
    String? creatorAvatarUrl,
    required String title,
    required String description,
    String? imageUrl,
    required BundleType type,
    required List<BundleRule> rules,
    required List<String> itemIds,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    int? maxPurchases,
    int? maxPerUser,
    List<String> tags = const [],
    String? subject,
  }) async {
    try {
      Logger.info('Creating bundle: $title');

      // Fetch item prices
      final itemPrices = await _fetchItemPrices(itemIds);
      final originalTotal =
          itemPrices.values.fold(0, (total, price) => total + price);

      // Calculate bundle price using the primary rule
      final primaryRule = rules.first;
      int bundlePrice;
      double savingsPercent;

      if (primaryRule.fixedPriceLP != null) {
        bundlePrice = primaryRule.fixedPriceLP!;
        savingsPercent = ((originalTotal - bundlePrice) / originalTotal * 100);
      } else {
        bundlePrice =
            (originalTotal * (1 - primaryRule.discountPercent / 100)).round();
        savingsPercent = primaryRule.discountPercent;
      }

      final bundle = BundleDiscount(
        id: '',
        creatorId: creatorId,
        creatorName: creatorName,
        creatorAvatarUrl: creatorAvatarUrl,
        title: title,
        description: description,
        imageUrl: imageUrl,
        type: type,
        status: BundleStatus.draft,
        rules: rules,
        originalTotalLP: originalTotal,
        bundlePriceLP: bundlePrice,
        savingsPercent: savingsPercent,
        itemIds: itemIds,
        minItemCount: itemIds.length,
        maxItemCount: itemIds.length,
        createdAt: DateTime.now(),
        scheduledStart: scheduledStart,
        scheduledEnd: scheduledEnd,
        isTimeLimited: scheduledEnd != null,
        maxPurchases: maxPurchases,
        maxPerUser: maxPerUser,
        tags: tags,
        subject: subject,
      );

      final docRef = await _firestore
          .collection('marketplace_bundles')
          .add(bundle.toFirestore());

      Logger.info('Bundle created successfully: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      Logger.error('Error creating bundle: $e');
      rethrow;
    }
  }

  /// Fetch item prices from marketplace
  Future<Map<String, int>> _fetchItemPrices(List<String> itemIds) async {
    final prices = <String, int>{};

    for (var itemId in itemIds) {
      final doc =
          await _firestore.collection('marketplace_items').doc(itemId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        prices[itemId] = data['priceLP'] ?? 0;
      }
    }

    return prices;
  }

  // ==================== READ ====================

  /// Get active bundles
  Stream<List<BundleDiscount>> getActiveBundles({
    String? subject,
    String? creatorId,
    int limit = 50,
  }) {
    try {
      Query query = _firestore
          .collection('marketplace_bundles')
          .where('status', isEqualTo: 'active');

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      if (creatorId != null) {
        query = query.where('creatorId', isEqualTo: creatorId);
      }

      return query
          .orderBy('priority', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map((doc) => BundleDiscount.fromFirestore(doc))
              .where((bundle) => bundle.isActive) // Double-check active status
              .toList());
    } catch (e) {
      Logger.error('Error fetching active bundles: $e');
      return Stream.value([]);
    }
  }

  /// Get bundle by ID
  Future<BundleDiscount?> getBundleById(String bundleId) async {
    try {
      final doc = await _firestore
          .collection('marketplace_bundles')
          .doc(bundleId)
          .get();
      if (doc.exists) {
        return BundleDiscount.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      Logger.error('Error fetching bundle: $e');
      return null;
    }
  }

  /// Get bundles for specific items
  Future<List<BundleDiscount>> getBundlesForItems(List<String> itemIds) async {
    try {
      final bundles = <BundleDiscount>[];

      // Query bundles that contain any of these items
      final querySnapshot = await _firestore
          .collection('marketplace_bundles')
          .where('status', isEqualTo: 'active')
          .where('itemIds', arrayContainsAny: itemIds)
          .get();

      for (var doc in querySnapshot.docs) {
        final bundle = BundleDiscount.fromFirestore(doc);
        if (bundle.isActive) {
          bundles.add(bundle);
        }
      }

      return bundles;
    } catch (e) {
      Logger.error('Error fetching bundles for items: $e');
      return [];
    }
  }

  /// Get creator's bundles
  Future<List<BundleDiscount>> getCreatorBundles(String creatorId) async {
    try {
      final querySnapshot = await _firestore
          .collection('marketplace_bundles')
          .where('creatorId', isEqualTo: creatorId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => BundleDiscount.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error fetching creator bundles: $e');
      return [];
    }
  }

  /// Get trending bundles
  Future<List<BundleDiscount>> getTrendingBundles({int limit = 10}) async {
    try {
      final querySnapshot = await _firestore
          .collection('marketplace_bundles')
          .where('status', isEqualTo: 'active')
          .where('isTrending', isEqualTo: true)
          .orderBy('purchaseCount', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => BundleDiscount.fromFirestore(doc))
          .where((bundle) => bundle.isActive)
          .toList();
    } catch (e) {
      Logger.error('Error fetching trending bundles: $e');
      return [];
    }
  }

  // ==================== UPDATE ====================

  /// Update bundle
  Future<void> updateBundle({
    required String bundleId,
    String? title,
    String? description,
    String? imageUrl,
    BundleStatus? status,
    List<BundleRule>? rules,
    List<String>? itemIds,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    bool? isFeatured,
    int? priority,
  }) async {
    try {
      Logger.info('Updating bundle: $bundleId');

      final updates = <String, dynamic>{};

      if (title != null) updates['title'] = title;
      if (description != null) updates['description'] = description;
      if (imageUrl != null) updates['imageUrl'] = imageUrl;
      if (status != null) updates['status'] = status.toString().split('.').last;
      if (rules != null) {
        updates['rules'] = rules.map((r) => r.toMap()).toList();
      }
      if (scheduledStart != null) {
        updates['scheduledStart'] = Timestamp.fromDate(scheduledStart);
      }
      if (scheduledEnd != null) {
        updates['scheduledEnd'] = Timestamp.fromDate(scheduledEnd);
      }
      if (isFeatured != null) updates['isFeatured'] = isFeatured;
      if (priority != null) updates['priority'] = priority;

      // Recalculate pricing if items changed
      if (itemIds != null) {
        updates['itemIds'] = itemIds;
        final bundle = await getBundleById(bundleId);
        if (bundle != null) {
          final itemPrices = await _fetchItemPrices(itemIds);
          final originalTotal =
              itemPrices.values.fold(0, (total, price) => total + price);
          final primaryRule = bundle.rules.first;

          int bundlePrice;
          double savingsPercent;

          if (primaryRule.fixedPriceLP != null) {
            bundlePrice = primaryRule.fixedPriceLP!;
            savingsPercent =
                ((originalTotal - bundlePrice) / originalTotal * 100);
          } else {
            bundlePrice =
                (originalTotal * (1 - primaryRule.discountPercent / 100))
                    .round();
            savingsPercent = primaryRule.discountPercent;
          }

          updates['originalTotalLP'] = originalTotal;
          updates['bundlePriceLP'] = bundlePrice;
          updates['savingsPercent'] = savingsPercent;
        }
      }

      await _firestore
          .collection('marketplace_bundles')
          .doc(bundleId)
          .update(updates);

      Logger.info('Bundle updated successfully');
    } catch (e) {
      Logger.error('Error updating bundle: $e');
      rethrow;
    }
  }

  /// Activate bundle
  Future<void> activateBundle(String bundleId) async {
    await updateBundle(bundleId: bundleId, status: BundleStatus.active);
  }

  /// Pause bundle
  Future<void> pauseBundle(String bundleId) async {
    await updateBundle(bundleId: bundleId, status: BundleStatus.paused);
  }

  /// Archive bundle
  Future<void> archiveBundle(String bundleId) async {
    await updateBundle(bundleId: bundleId, status: BundleStatus.archived);
  }

  // ==================== DELETE ====================

  /// Delete bundle
  Future<void> deleteBundle(String bundleId) async {
    try {
      Logger.info('Deleting bundle: $bundleId');
      await _firestore.collection('marketplace_bundles').doc(bundleId).delete();
      Logger.info('Bundle deleted successfully');
    } catch (e) {
      Logger.error('Error deleting bundle: $e');
      rethrow;
    }
  }

  // ==================== PRICING & VALIDATION ====================

  /// Calculate discount for items
  Future<Map<String, dynamic>> calculateBundleDiscount({
    required String bundleId,
    required List<String> selectedItemIds,
  }) async {
    try {
      final bundle = await getBundleById(bundleId);
      if (bundle == null || !bundle.isActive) {
        return {
          'eligible': false,
          'reason': 'Bundle not available',
        };
      }

      // Fetch item prices
      final itemPrices = await _fetchItemPrices(selectedItemIds);

      // Calculate original price
      final originalPrice =
          itemPrices.values.fold(0, (total, price) => total + price);

      // Calculate discount
      final discount = bundle.calculateDiscount(selectedItemIds, itemPrices);

      return {
        'eligible': true,
        'bundleId': bundleId,
        'originalPrice': originalPrice,
        'discount': discount,
        'finalPrice': originalPrice - discount,
        'savingsPercent': (discount / originalPrice * 100).toStringAsFixed(1),
      };
    } catch (e) {
      Logger.error('Error calculating bundle discount: $e');
      return {'eligible': false, 'reason': 'Calculation error'};
    }
  }

  /// Find best bundle for cart items
  Future<Map<String, dynamic>?> findBestBundle(List<String> cartItemIds) async {
    try {
      final availableBundles = await getBundlesForItems(cartItemIds);

      if (availableBundles.isEmpty) return null;

      // Calculate savings for each bundle
      Map<String, dynamic>? bestDeal;
      int maxSavings = 0;

      for (var bundle in availableBundles) {
        // Check if cart contains all bundle items
        final hasAllItems =
            bundle.itemIds.every((id) => cartItemIds.contains(id));
        if (!hasAllItems) continue;

        final result = await calculateBundleDiscount(
          bundleId: bundle.id,
          selectedItemIds: bundle.itemIds,
        );

        if (result['eligible'] == true) {
          final savings = result['discount'] as int;
          if (savings > maxSavings) {
            maxSavings = savings;
            bestDeal = {
              'bundle': bundle,
              'savings': savings,
              'originalPrice': result['originalPrice'],
              'finalPrice': result['finalPrice'],
              'savingsPercent': result['savingsPercent'],
            };
          }
        }
      }

      return bestDeal;
    } catch (e) {
      Logger.error('Error finding best bundle: $e');
      return null;
    }
  }

  /// Check user purchase eligibility
  Future<bool> canUserPurchaseBundle({
    required String bundleId,
    required String userId,
  }) async {
    try {
      final bundle = await getBundleById(bundleId);
      if (bundle == null || !bundle.isActive) return false;

      // Check max per user limit
      if (bundle.maxPerUser != null) {
        final userPurchases = await _firestore
            .collection('bundle_purchases')
            .where('bundleId', isEqualTo: bundleId)
            .where('buyerId', isEqualTo: userId)
            .get();

        if (userPurchases.docs.length >= bundle.maxPerUser!) {
          return false;
        }
      }

      return true;
    } catch (e) {
      Logger.error('Error checking purchase eligibility: $e');
      return false;
    }
  }

  // ==================== PURCHASE ====================

  /// Record bundle purchase
  Future<String> recordBundlePurchase({
    required String bundleId,
    required String buyerId,
    required List<String> itemIds,
    required int originalPrice,
    required int discountAmount,
    required int finalPrice,
  }) async {
    try {
      Logger.info('Recording bundle purchase: $bundleId');

      final purchase = BundlePurchase(
        id: '',
        bundleId: bundleId,
        buyerId: buyerId,
        itemIds: itemIds,
        originalPrice: originalPrice,
        discountAmount: discountAmount,
        finalPrice: finalPrice,
        purchasedAt: DateTime.now(),
      );

      final docRef = await _firestore
          .collection('bundle_purchases')
          .add(purchase.toFirestore());

      // Update bundle stats
      await _updateBundleStats(bundleId, finalPrice);

      Logger.info('Bundle purchase recorded: ${docRef.id}');
      return docRef.id;
    } catch (e) {
      Logger.error('Error recording bundle purchase: $e');
      rethrow;
    }
  }

  /// Update bundle statistics after purchase
  Future<void> _updateBundleStats(String bundleId, int revenue) async {
    try {
      await _firestore.collection('marketplace_bundles').doc(bundleId).update({
        'currentPurchases': FieldValue.increment(1),
        'purchaseCount': FieldValue.increment(1),
        'totalRevenue': FieldValue.increment(revenue),
      });

      // Recalculate conversion rate
      final bundle = await getBundleById(bundleId);
      if (bundle != null && bundle.viewCount > 0) {
        final conversionRate =
            (bundle.purchaseCount + 1) / bundle.viewCount * 100;
        await _firestore
            .collection('marketplace_bundles')
            .doc(bundleId)
            .update({'conversionRate': conversionRate});
      }
    } catch (e) {
      Logger.error('Error updating bundle stats: $e');
    }
  }

  // ==================== ANALYTICS ====================

  /// Track bundle view
  Future<void> trackBundleView(String bundleId) async {
    try {
      await _firestore.collection('marketplace_bundles').doc(bundleId).update({
        'viewCount': FieldValue.increment(1),
      });
    } catch (e) {
      Logger.error('Error tracking bundle view: $e');
    }
  }

  /// Track cart add
  Future<void> trackCartAdd(String bundleId) async {
    try {
      await _firestore.collection('marketplace_bundles').doc(bundleId).update({
        'cartAddCount': FieldValue.increment(1),
      });
    } catch (e) {
      Logger.error('Error tracking cart add: $e');
    }
  }

  /// Get bundle analytics
  Future<Map<String, dynamic>> getBundleAnalytics(String bundleId) async {
    try {
      final bundle = await getBundleById(bundleId);
      if (bundle == null) return {};

      return {
        'views': bundle.viewCount,
        'cartAdds': bundle.cartAddCount,
        'purchases': bundle.purchaseCount,
        'revenue': bundle.totalRevenue,
        'conversionRate': bundle.conversionRate,
        'avgRating': bundle.avgRating,
        'ratingCount': bundle.ratingCount,
        'itemPurchases': bundle.itemPurchaseCount,
      };
    } catch (e) {
      Logger.error('Error fetching bundle analytics: $e');
      return {};
    }
  }

  /// Get top performing bundles
  Future<List<Map<String, dynamic>>> getTopBundles({
    String? creatorId,
    int limit = 10,
  }) async {
    try {
      Query query = _firestore.collection('marketplace_bundles');

      if (creatorId != null) {
        query = query.where('creatorId', isEqualTo: creatorId);
      }

      final querySnapshot = await query
          .orderBy('totalRevenue', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs.map((doc) {
        final bundle = BundleDiscount.fromFirestore(doc);
        return {
          'bundle': bundle,
          'revenue': bundle.totalRevenue,
          'purchases': bundle.purchaseCount,
          'conversionRate': bundle.conversionRate,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error fetching top bundles: $e');
      return [];
    }
  }

  // ==================== RECOMMENDATIONS ====================

  /// Get recommended bundles for user
  Future<List<BundleDiscount>> getRecommendedBundles({
    required String userId,
    int limit = 5,
  }) async {
    try {
      // Get user's purchased items and interests
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();

      if (userData == null) return [];

      // Get active bundles
      final bundles = await _firestore
          .collection('marketplace_bundles')
          .where('status', isEqualTo: 'active')
          .orderBy('priority', descending: true)
          .limit(limit * 2)
          .get();

      final recommendedBundles = bundles.docs
          .map((doc) => BundleDiscount.fromFirestore(doc))
          .where((bundle) => bundle.isActive)
          .take(limit)
          .toList();

      return recommendedBundles;
    } catch (e) {
      Logger.error('Error getting recommended bundles: $e');
      return [];
    }
  }
}
