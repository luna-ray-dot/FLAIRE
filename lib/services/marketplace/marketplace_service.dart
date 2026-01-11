import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../models/flashcard.dart';
import '../../utils/logger.dart';
import '../../utils/haptics_service.dart';
import '../../utils/notification_integration.dart';
import '../../core/events/app_event_bus.dart';
import '../app_sound_notification_service.dart';
import 'lp_economy_service.dart';
import 'safety_service.dart';
import 'bundle_discount_service.dart';
import '../../models/marketplace/bundle_discount.dart';
import '../input_sanitization_service.dart';
import '../rate_limiting_service.dart';

/// Marketplace Service
/// Handles note publishing, unlocking, ratings, and searches
class MarketplaceService {
  factory MarketplaceService() => _instance;
  MarketplaceService._internal();
  static final MarketplaceService _instance = MarketplaceService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final HapticsService _haptics = HapticsService();
  final LPEconomyService _lpService = LPEconomyService();
  final SafetyService _safetyService = SafetyService();
  final BundleDiscountService _bundleService = BundleDiscountService();
  final InputSanitizationService _sanitizer = InputSanitizationService();
  final RateLimitingService _rateLimiter = RateLimitingService();

  // Escrow settings
  static const Duration escrowReviewPeriod = Duration(days: 7);
  static const Duration refundWindow = Duration(days: 7);
  static const int maxReasonablePriceMultiplier = 2; // 2x average price

  // Price validation limits
  static const int minPriceLP = 10; // Minimum 10 LP to prevent spam
  static const int maxPriceLP = 100000; // Maximum 100,000 LP to prevent abuse
  static const int maxTitleLength = 200;
  static const int maxDescriptionLength = 5000;

  // ============================================================================
  // 🆕 ESCROW & REFUND SYSTEM
  // ============================================================================

  /// Purchase item with escrow protection
  Future<String> purchaseWithEscrow({
    required String buyerId,
    required String itemId,
    required int price,
    required MarketplaceItemType itemType,
  }) async {
    try {
      // SECURITY: Rate limiting for purchases
      final rateLimitResult = _rateLimiter.checkAndRecord(
        userId: buyerId,
        operationType: 'marketplace_purchase',
      );
      if (!rateLimitResult.allowed) {
        throw RateLimitException(
          'Too many purchases. ${rateLimitResult.message}',
          retryAfter: rateLimitResult.retryAfter,
        );
      }

      Logger.info('Purchasing item $itemId with escrow for $buyerId');

      final escrowId = 'escrow_${DateTime.now().millisecondsSinceEpoch}';

      await _firestore.runTransaction((transaction) async {
        // 1. Hold LP in escrow
        final escrowDoc =
            _firestore.collection('escrow_transactions').doc(escrowId);
        transaction.set(escrowDoc, {
          'buyerId': buyerId,
          'itemId': itemId,
          'itemType': itemType.name,
          'amount': price,
          'status': 'held', // held, released, refunded
          'createdAt': FieldValue.serverTimestamp(),
          'expiresAt': FieldValue.serverTimestamp(), // Will be 7 days from now
          'reviewPeriodEnds': Timestamp.fromDate(
            DateTime.now().add(escrowReviewPeriod),
          ),
        });

        // 2. Deduct LP from buyer (held in escrow)
        final buyerDoc =
            await transaction.get(_firestore.collection('users').doc(buyerId));
        final buyerData = buyerDoc.data() as Map<String, dynamic>;
        final currentLP = buyerData['learningPoints'] as int? ?? 0;

        if (currentLP < price) {
          throw Exception('Insufficient LP balance');
        }

        transaction.update(buyerDoc.reference, {
          'learningPoints': FieldValue.increment(-price),
          'lpHeldInEscrow': FieldValue.increment(price),
        });

        // 3. Grant temporary access
        final accessDoc = _firestore
            .collection('marketplace_access')
            .doc('${buyerId}_$itemId');
        transaction.set(accessDoc, {
          'buyerId': buyerId,
          'itemId': itemId,
          'itemType': itemType.name,
          'status': 'temporary', // temporary, confirmed, revoked
          'grantedAt': FieldValue.serverTimestamp(),
          'confirmedAt': null,
          'escrowId': escrowId,
        });
      });

      // Schedule auto-release after review period
      await _scheduleEscrowRelease(escrowId);

      Logger.info('Escrow transaction created: $escrowId');
      return escrowId;
    } catch (e) {
      Logger.error('Error in escrow purchase: $e');
      rethrow;
    }
  }

  /// Confirm purchase (releases escrow early)
  Future<void> confirmPurchase(String escrowId, String buyerId) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final escrowDoc = await transaction
            .get(_firestore.collection('escrow_transactions').doc(escrowId));

        if (!escrowDoc.exists) {
          throw Exception('Escrow transaction not found');
        }

        final data = escrowDoc.data() as Map<String, dynamic>;

        if (data['buyerId'] != buyerId) {
          throw Exception('Not authorized to confirm this purchase');
        }

        if (data['status'] != 'held') {
          throw Exception('Escrow already ${data['status']}');
        }

        // Release escrow to seller
        await _releaseEscrow(escrowId, transaction);
      });

      Logger.info('Purchase confirmed: $escrowId');
    } catch (e) {
      Logger.error('Error confirming purchase: $e');
      rethrow;
    }
  }

  /// Internal method to release escrow funds to seller
  Future<void> _releaseEscrow(String escrowId, Transaction transaction) async {
    final escrowDoc = await transaction
        .get(_firestore.collection('escrow_transactions').doc(escrowId));

    final escrowData = escrowDoc.data() as Map<String, dynamic>;
    final itemId = escrowData['itemId'] as String;
    final amount = escrowData['amount'] as int;
    final buyerId = escrowData['buyerId'] as String;

    // Get item to find seller
    final itemDoc = await transaction
        .get(_firestore.collection('marketplace_items').doc(itemId));
    final itemData = itemDoc.data() as Map<String, dynamic>;
    final sellerId = itemData['creatorId'] as String;

    // Update escrow status
    transaction.update(escrowDoc.reference, {
      'status': 'released',
      'releasedAt': FieldValue.serverTimestamp(),
    });

    // Release LP from escrow and pay seller
    final buyerDoc = _firestore.collection('users').doc(buyerId);
    transaction.update(buyerDoc, {
      'lpHeldInEscrow': FieldValue.increment(-amount),
    });

    final sellerDoc = _firestore.collection('users').doc(sellerId);
    transaction.update(sellerDoc, {
      'learningPoints': FieldValue.increment(amount),
    });

    // Confirm access
    final accessDoc =
        _firestore.collection('marketplace_access').doc('${buyerId}_$itemId');
    transaction.update(accessDoc, {
      'status': 'confirmed',
      'confirmedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Schedule automatic escrow release after review period
  Future<void> _scheduleEscrowRelease(String escrowId) async {
    // This would typically use Cloud Functions with scheduled triggers
    // For now, we document that a Cloud Function should handle this
    // Example Cloud Function would check escrow_transactions where:
    // - status == 'held'
    // - reviewPeriodEnds < now()
    // Then call _releaseEscrow()

    Logger.info('Escrow auto-release scheduled for $escrowId');
  }

  /// Request refund within refund window
  Future<String> requestRefund({
    required String escrowId,
    required String buyerId,
    required String reason,
    String? evidence,
  }) async {
    try {
      Logger.info('Refund requested for escrow: $escrowId');

      final refundId = 'refund_${DateTime.now().millisecondsSinceEpoch}';

      await _firestore.runTransaction((transaction) async {
        final escrowDoc = await transaction
            .get(_firestore.collection('escrow_transactions').doc(escrowId));

        if (!escrowDoc.exists) {
          throw Exception('Escrow transaction not found');
        }

        final escrowData = escrowDoc.data() as Map<String, dynamic>;

        if (escrowData['buyerId'] != buyerId) {
          throw Exception('Not authorized to request refund');
        }

        if (escrowData['status'] == 'released') {
          throw Exception('Escrow already released to seller');
        }

        if (escrowData['status'] == 'refunded') {
          throw Exception('Already refunded');
        }

        // Check if within refund window
        final createdAt = (escrowData['createdAt'] as Timestamp).toDate();
        final daysSince = DateTime.now().difference(createdAt).inDays;

        if (daysSince > refundWindow.inDays) {
          throw Exception(
              'Refund window expired (${refundWindow.inDays} days)');
        }

        // Create refund request
        final refundDoc =
            _firestore.collection('refund_requests').doc(refundId);
        transaction.set(refundDoc, {
          'escrowId': escrowId,
          'buyerId': buyerId,
          'reason': reason,
          'evidence': evidence,
          'status': 'pending', // pending, approved, denied
          'createdAt': FieldValue.serverTimestamp(),
        });

        // Update escrow status
        transaction.update(escrowDoc.reference, {
          'refundRequested': true,
          'refundRequestId': refundId,
        });
      });

      Logger.info('Refund request created: $refundId');
      return refundId;
    } catch (e) {
      Logger.error('Error requesting refund: $e');
      rethrow;
    }
  }

  /// Process refund (admin or automated)
  Future<void> processRefund({
    required String refundId,
    required bool approved,
    String? adminNote,
  }) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final refundDoc = await transaction
            .get(_firestore.collection('refund_requests').doc(refundId));

        if (!refundDoc.exists) {
          throw Exception('Refund request not found');
        }

        final refundData = refundDoc.data() as Map<String, dynamic>;
        final escrowId = refundData['escrowId'] as String;

        if (refundData['status'] != 'pending') {
          throw Exception('Refund already processed');
        }

        // Update refund request
        transaction.update(refundDoc.reference, {
          'status': approved ? 'approved' : 'denied',
          'processedAt': FieldValue.serverTimestamp(),
          'adminNote': adminNote,
        });

        if (approved) {
          // Process the refund
          final escrowDoc = await transaction
              .get(_firestore.collection('escrow_transactions').doc(escrowId));
          final escrowData = escrowDoc.data() as Map<String, dynamic>;

          final buyerId = escrowData['buyerId'] as String;
          final amount = escrowData['amount'] as int;
          final itemId = escrowData['itemId'] as String;

          // Return LP to buyer
          final buyerDoc = _firestore.collection('users').doc(buyerId);
          transaction.update(buyerDoc, {
            'learningPoints': FieldValue.increment(amount),
            'lpHeldInEscrow': FieldValue.increment(-amount),
          });

          // Update escrow status
          transaction.update(escrowDoc.reference, {
            'status': 'refunded',
            'refundedAt': FieldValue.serverTimestamp(),
          });

          // Revoke access
          final accessDoc = _firestore
              .collection('marketplace_access')
              .doc('${buyerId}_$itemId');
          transaction.update(accessDoc, {
            'status': 'revoked',
            'revokedAt': FieldValue.serverTimestamp(),
          });
        }
      });

      Logger.info('Refund ${approved ? 'approved' : 'denied'}: $refundId');
    } catch (e) {
      Logger.error('Error processing refund: $e');
      rethrow;
    }
  }

  // ============================================================================
  // 🆕 BUNDLE DISCOUNT INTEGRATION
  // ============================================================================

  /// Purchase multiple items with automatic bundle discount detection
  /// Returns escrow IDs for each purchased item
  Future<Map<String, dynamic>> purchaseItemsWithBundleDiscount({
    required String buyerId,
    required List<String> itemIds,
    String? bundleId,
  }) async {
    try {
      Logger.info(
          'Purchasing ${itemIds.length} items for $buyerId with bundle detection');

      // Fetch item details
      final itemDocs = await Future.wait(
        itemIds.map(
            (id) => _firestore.collection('marketplace_items').doc(id).get()),
      );

      final items = itemDocs
          .where((doc) => doc.exists)
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();

      if (items.length != itemIds.length) {
        throw Exception('Some items not found');
      }

      // Calculate item prices
      final Map<String, int> itemPrices = {};
      for (final item in items) {
        itemPrices[item.id] = item.priceLP;
      }

      // Check for bundle discount
      BundleDiscount? appliedBundle;
      int bundleDiscount = 0;
      int originalTotal = itemPrices.values.reduce((a, b) => a + b);
      int finalTotal = originalTotal;

      if (bundleId != null) {
        // User explicitly selected a bundle
        appliedBundle = await _bundleService.getBundleById(bundleId);
        if (appliedBundle != null && appliedBundle.isActive) {
          final canPurchase = await _bundleService.canUserPurchaseBundle(
            bundleId: bundleId,
            userId: buyerId,
          );

          if (!canPurchase) {
            throw Exception('Bundle purchase limit reached or not eligible');
          }

          bundleDiscount = appliedBundle.calculateDiscount(itemIds, itemPrices);
          finalTotal = originalTotal - bundleDiscount;
        }
      } else {
        // Auto-detect best bundle
        final bestBundleData = await _bundleService.findBestBundle(itemIds);
        if (bestBundleData != null) {
          appliedBundle = bestBundleData['bundle'] as BundleDiscount;
          bundleDiscount = bestBundleData['discount'] as int;
          finalTotal = originalTotal - bundleDiscount;

          Logger.info(
              'Auto-detected bundle: ${appliedBundle.title} saving $bundleDiscount LP');
        }
      }

      // Execute purchase transaction
      final escrowIds = <String>[];
      String? bundlePurchaseId;

      await _firestore.runTransaction((transaction) async {
        // Verify buyer has enough LP
        final buyerDoc = await transaction.get(
          _firestore.collection('users').doc(buyerId),
        );
        final buyerData = buyerDoc.data() as Map<String, dynamic>;
        final currentLP = buyerData['learningPoints'] as int? ?? 0;

        if (currentLP < finalTotal) {
          throw Exception(
              'Insufficient LP balance. Need $finalTotal LP, have $currentLP LP');
        }

        // Deduct total from buyer
        transaction.update(buyerDoc.reference, {
          'learningPoints': FieldValue.increment(-finalTotal),
          'lpHeldInEscrow': FieldValue.increment(finalTotal),
        });

        // Create escrow for each item
        for (final item in items) {
          final escrowId =
              'escrow_${DateTime.now().millisecondsSinceEpoch}_${item.id}';
          escrowIds.add(escrowId);

          // Calculate individual item price after bundle discount
          final itemOriginalPrice = itemPrices[item.id]!;
          final itemFinalPrice = appliedBundle != null
              ? (itemOriginalPrice * (finalTotal / originalTotal)).round()
              : itemOriginalPrice;

          final escrowDoc =
              _firestore.collection('escrow_transactions').doc(escrowId);
          transaction.set(escrowDoc, {
            'buyerId': buyerId,
            'itemId': item.id,
            'itemType': item.type.name,
            'amount': itemFinalPrice,
            'originalAmount': itemOriginalPrice,
            'bundleId': appliedBundle?.id,
            'bundleDiscount': appliedBundle != null
                ? (itemOriginalPrice - itemFinalPrice)
                : 0,
            'status': 'held',
            'createdAt': FieldValue.serverTimestamp(),
            'reviewPeriodEnds': Timestamp.fromDate(
              DateTime.now().add(escrowReviewPeriod),
            ),
          });

          // Grant temporary access
          final accessDoc = _firestore
              .collection('marketplace_access')
              .doc('${buyerId}_${item.id}');
          transaction.set(accessDoc, {
            'buyerId': buyerId,
            'itemId': item.id,
            'itemType': item.type.name,
            'status': 'temporary',
            'grantedAt': FieldValue.serverTimestamp(),
            'confirmedAt': null,
            'escrowId': escrowId,
            'bundleId': appliedBundle?.id,
          });
        }

        // Record bundle purchase if bundle was applied
        if (appliedBundle != null) {
          bundlePurchaseId =
              'bundle_purchase_${DateTime.now().millisecondsSinceEpoch}';
          final bundlePurchaseDoc =
              _firestore.collection('bundle_purchases').doc(bundlePurchaseId);

          transaction.set(
              bundlePurchaseDoc,
              BundlePurchase(
                id: bundlePurchaseId!,
                bundleId: appliedBundle.id,
                buyerId: buyerId,
                itemIds: itemIds,
                originalPrice: originalTotal,
                discountAmount: bundleDiscount,
                finalPrice: finalTotal,
                purchasedAt: DateTime.now(),
              ).toFirestore());

          // Update bundle stats (increment purchase count, revenue)
          final bundleDoc = _firestore
              .collection('marketplace_bundles')
              .doc(appliedBundle.id);
          transaction.update(bundleDoc, {
            'purchaseCount': FieldValue.increment(1),
            'totalRevenue': FieldValue.increment(finalTotal),
            'totalSavingsProvided': FieldValue.increment(bundleDiscount),
          });
        }
      });

      // Schedule auto-release for each escrow
      for (final escrowId in escrowIds) {
        await _scheduleEscrowRelease(escrowId);
      }

      Logger.info(
          'Bundle purchase complete: ${escrowIds.length} items, saved $bundleDiscount LP');

      return {
        'success': true,
        'escrowIds': escrowIds,
        'bundlePurchaseId': bundlePurchaseId,
        'bundleApplied': appliedBundle != null,
        'bundleId': appliedBundle?.id,
        'bundleTitle': appliedBundle?.title,
        'originalTotal': originalTotal,
        'bundleDiscount': bundleDiscount,
        'finalTotal': finalTotal,
        'savings': bundleDiscount,
        'itemCount': items.length,
      };
    } catch (e) {
      Logger.error('Error in bundle purchase: $e');
      rethrow;
    }
  }

  /// Check for eligible bundles for given items
  /// Returns available bundles with savings information
  Future<List<Map<String, dynamic>>> getEligibleBundles(
      List<String> itemIds) async {
    try {
      if (itemIds.isEmpty) return [];

      // Get bundles containing these items
      final bundles = await _bundleService.getBundlesForItems(itemIds);

      // Fetch item prices
      final itemDocs = await Future.wait(
        itemIds.map(
            (id) => _firestore.collection('marketplace_items').doc(id).get()),
      );

      final Map<String, int> itemPrices = {};
      for (final doc in itemDocs.where((d) => d.exists)) {
        final item = MarketplaceItem.fromFirestore(doc);
        itemPrices[item.id] = item.priceLP;
      }

      final originalTotal = itemPrices.values.isEmpty
          ? 0
          : itemPrices.values.reduce((a, b) => a + b);

      // Calculate savings for each bundle
      final eligibleBundles = <Map<String, dynamic>>[];

      for (final bundle in bundles) {
        if (!bundle.isActive) continue;

        final discount = bundle.calculateDiscount(itemIds, itemPrices);
        final finalTotal = originalTotal - discount;
        final savingsPercent =
            originalTotal > 0 ? (discount / originalTotal * 100).round() : 0;

        eligibleBundles.add({
          'bundle': bundle,
          'bundleId': bundle.id,
          'bundleTitle': bundle.title,
          'bundleDescription': bundle.description,
          'originalTotal': originalTotal,
          'discount': discount,
          'finalTotal': finalTotal,
          'savingsPercent': savingsPercent,
          'isEndingSoon': bundle.isEndingSoon,
          'isNew': bundle.isNew,
          'itemsIncluded': itemIds.length,
          'totalItemsInBundle': bundle.itemIds.length,
        });
      }

      // Sort by discount amount (highest savings first)
      eligibleBundles.sort(
          (a, b) => (b['discount'] as int).compareTo(a['discount'] as int));

      return eligibleBundles;
    } catch (e) {
      Logger.error('Error getting eligible bundles: $e');
      return [];
    }
  }

  /// Get bundle discount preview for cart items
  /// Shows what user would save if they applied the best bundle
  Future<Map<String, dynamic>> getBundlePreview(
      List<String> cartItemIds) async {
    try {
      if (cartItemIds.isEmpty) {
        return {
          'hasBundles': false,
          'message': 'Add items to cart to see bundle discounts',
        };
      }

      final bestBundleData = await _bundleService.findBestBundle(cartItemIds);

      if (bestBundleData == null) {
        return {
          'hasBundles': false,
          'message': 'No bundles available for these items',
        };
      }

      final bundle = bestBundleData['bundle'] as BundleDiscount;
      final discount = bestBundleData['discount'] as int;
      final originalTotal = bestBundleData['originalTotal'] as int;
      final finalTotal = bestBundleData['finalTotal'] as int;

      return {
        'hasBundles': true,
        'bundleId': bundle.id,
        'bundleTitle': bundle.title,
        'bundleDescription': bundle.description,
        'originalTotal': originalTotal,
        'discount': discount,
        'finalTotal': finalTotal,
        'savingsPercent': ((discount / originalTotal) * 100).round(),
        'isEndingSoon': bundle.isEndingSoon,
        'endsAt': bundle.scheduledEnd?.toIso8601String(),
        'message': 'Save $discount LP with ${bundle.title}!',
      };
    } catch (e) {
      Logger.error('Error getting bundle preview: $e');
      return {
        'hasBundles': false,
        'error': e.toString(),
      };
    }
  }

  // ============================================================================
  // 🆕 PRICE VALIDATION SYSTEM
  // ============================================================================

  /// Validate if price is reasonable based on market data
  Future<Map<String, dynamic>> validatePrice({
    required int proposedPrice,
    required int pageCount,
    required double qualityScore,
    required String subject,
    required MarketplaceItemType itemType,
  }) async {
    try {
      // Get similar items for price comparison
      final similarItems = await _findSimilarItems(
        subject: subject,
        itemType: itemType,
        pageCount: pageCount,
        limit: 20,
      );

      if (similarItems.isEmpty) {
        // No market data, accept price if within absolute limits
        return {
          'isReasonable': proposedPrice >= 10 && proposedPrice <= 10000,
          'suggestedPrice': _calculateBasePriceFromQuality(
            pageCount: pageCount,
            qualityScore: qualityScore,
          ),
          'averagePrice': null,
          'reason': 'No market data available',
        };
      }

      // Calculate average market price
      final prices =
          similarItems.map((item) => item['priceLP'] as int).toList();
      final avgPrice = prices.reduce((a, b) => a + b) / prices.length;
      final maxReasonablePrice =
          (avgPrice * maxReasonablePriceMultiplier).round();

      final isReasonable = proposedPrice <= maxReasonablePrice;

      return {
        'isReasonable': isReasonable,
        'suggestedPrice': avgPrice.round(),
        'averagePrice': avgPrice.round(),
        'maxReasonablePrice': maxReasonablePrice,
        'proposedPrice': proposedPrice,
        'reason': isReasonable
            ? 'Price within market range'
            : 'Price ${(proposedPrice / avgPrice * 100 - 100).round()}% above market average',
        'marketSampleSize': similarItems.length,
      };
    } catch (e) {
      Logger.error('Error validating price: $e');
      return {
        'isReasonable': true, // Default to accepting on error
        'error': e.toString(),
      };
    }
  }

  /// Find similar items for price comparison
  Future<List<Map<String, dynamic>>> _findSimilarItems({
    required String subject,
    required MarketplaceItemType itemType,
    int? pageCount,
    int limit = 20,
  }) async {
    try {
      Query query = _firestore
          .collection('marketplace_items')
          .where('type', isEqualTo: itemType.name)
          .where('subject', isEqualTo: subject)
          .where('status', isEqualTo: 'approved')
          .limit(limit);

      // Add page count filter for notes (±20 pages)
      if (pageCount != null && itemType == MarketplaceItemType.note) {
        query = query
            .where('pageCount', isGreaterThanOrEqualTo: pageCount - 20)
            .where('pageCount', isLessThanOrEqualTo: pageCount + 20);
      }

      final snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'priceLP': data['priceLP'] as int,
          'pageCount': data['pageCount'] as int?,
          'qualityScore': data['qualityScore'] as double?,
        };
      }).toList();
    } catch (e) {
      Logger.warning('Error finding similar items: $e');
      return [];
    }
  }

  /// Calculate base price from quality metrics
  int _calculateBasePriceFromQuality({
    required int pageCount,
    required double qualityScore,
  }) {
    // Base formula: 10 LP per page * quality multiplier
    const basePerPage = 10;
    final qualityMultiplier = 0.5 + (qualityScore * 1.5); // 0.5x to 2.0x

    final basePrice = (pageCount * basePerPage * qualityMultiplier).round();

    // Clamp to reasonable range
    return basePrice.clamp(50, 5000);
  }

  // ============================================================================
  // 🆕 CONTINUOUS PLAGIARISM MONITORING
  // ============================================================================

  /// Monitor new uploads against existing marketplace content
  Future<void> monitorNewUpload(String itemId) async {
    try {
      Logger.info('Starting plagiarism monitoring for item: $itemId');

      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();

      if (!itemDoc.exists) {
        throw Exception('Item not found');
      }

      final itemData = itemDoc.data() as Map<String, dynamic>;
      final contentHash = itemData['contentHash'] as String?;
      final subject = itemData['subject'] as String;
      final itemType = MarketplaceItemType.values.firstWhere(
        (e) => e.name == itemData['type'],
      );

      if (contentHash == null) {
        Logger.warning('No content hash for item $itemId');
        return;
      }

      // Check against existing items (uploaded before this one)
      final existingItems = await _firestore
          .collection('marketplace_items')
          .where('subject', isEqualTo: subject)
          .where('type', isEqualTo: itemType.name)
          .where('status', whereIn: ['approved', 'pending']).get();

      final createdAt = (itemData['createdAt'] as Timestamp).toDate();

      for (final existingDoc in existingItems.docs) {
        if (existingDoc.id == itemId) continue; // Skip self

        final existingData = existingDoc.data();
        final existingCreatedAt =
            (existingData['createdAt'] as Timestamp).toDate();

        // Only check items uploaded BEFORE this one
        if (existingCreatedAt.isAfter(createdAt)) continue;

        final existingHash = existingData['contentHash'] as String?;
        if (existingHash == null) continue;

        // Calculate similarity
        final similarity = _calculateHashSimilarity(contentHash, existingHash);

        if (similarity > 0.80) {
          // High similarity detected - flag for review
          await _flagPlagiarismSuspicion(
            suspectedItemId: itemId,
            originalItemId: existingDoc.id,
            similarityScore: similarity,
            detectionMethod: 'continuous_monitoring',
          );

          Logger.warning(
            'High similarity detected: $itemId vs ${existingDoc.id} ($similarity)',
          );
        }
      }

      // Record monitoring completion
      await _firestore.collection('marketplace_items').doc(itemId).update({
        'lastPlagiarismCheck': FieldValue.serverTimestamp(),
        'plagiarismMonitored': true,
      });

      Logger.info('Plagiarism monitoring complete for $itemId');
    } catch (e) {
      Logger.error('Error in plagiarism monitoring: $e');
    }
  }

  /// Flag potential plagiarism for admin review
  Future<void> _flagPlagiarismSuspicion({
    required String suspectedItemId,
    required String originalItemId,
    required double similarityScore,
    required String detectionMethod,
  }) async {
    try {
      final flagId = 'flag_${DateTime.now().millisecondsSinceEpoch}';

      await _firestore.collection('plagiarism_flags').doc(flagId).set({
        'suspectedItemId': suspectedItemId,
        'originalItemId': originalItemId,
        'similarityScore': similarityScore,
        'detectionMethod': detectionMethod,
        'status': 'pending', // pending, reviewed, resolved
        'createdAt': FieldValue.serverTimestamp(),
        'reviewedAt': null,
        'reviewerNote': null,
        'action': null, // remove_suspected, remove_original, no_action
      });

      // Temporarily suspend suspected item
      await _firestore
          .collection('marketplace_items')
          .doc(suspectedItemId)
          .update({
        'status': 'flagged',
        'flaggedReason':
            'High similarity to existing content ($similarityScore)',
        'flaggedAt': FieldValue.serverTimestamp(),
        'plagiarismFlagId': flagId,
      });

      Logger.info('Plagiarism flag created: $flagId');
    } catch (e) {
      Logger.error('Error flagging plagiarism: $e');
    }
  }

  /// Calculate similarity between two content hashes
  double _calculateHashSimilarity(String hash1, String hash2) {
    if (hash1 == hash2) return 1.0;

    // Simple character-based similarity
    // In production, use proper perceptual hashing libraries
    int matches = 0;
    final minLength = hash1.length < hash2.length ? hash1.length : hash2.length;

    for (int i = 0; i < minLength; i++) {
      if (hash1[i] == hash2[i]) matches++;
    }

    return matches / minLength;
  }

  /// Review plagiarism flag (admin function)
  Future<void> reviewPlagiarismFlag({
    required String flagId,
    required String
        action, // 'remove_suspected', 'remove_original', 'no_action'
    String? note,
    required String reviewerId,
  }) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final flagDoc = await transaction
            .get(_firestore.collection('plagiarism_flags').doc(flagId));

        if (!flagDoc.exists) {
          throw Exception('Flag not found');
        }

        final flagData = flagDoc.data() as Map<String, dynamic>;
        final suspectedItemId = flagData['suspectedItemId'] as String;
        final originalItemId = flagData['originalItemId'] as String;

        // Update flag
        transaction.update(flagDoc.reference, {
          'status': 'reviewed',
          'reviewedAt': FieldValue.serverTimestamp(),
          'reviewerId': reviewerId,
          'action': action,
          'reviewerNote': note,
        });

        // Take action based on decision
        if (action == 'remove_suspected') {
          // Remove suspected item
          final suspectedDoc =
              _firestore.collection('marketplace_items').doc(suspectedItemId);
          transaction.update(suspectedDoc, {
            'status': 'removed',
            'removedReason': 'Plagiarism confirmed',
            'removedAt': FieldValue.serverTimestamp(),
          });
        } else if (action == 'remove_original') {
          // Remove original item (if suspected was actually original)
          final originalDoc =
              _firestore.collection('marketplace_items').doc(originalItemId);
          transaction.update(originalDoc, {
            'status': 'removed',
            'removedReason': 'Plagiarism confirmed',
            'removedAt': FieldValue.serverTimestamp(),
          });

          // Restore suspected item
          final suspectedDoc =
              _firestore.collection('marketplace_items').doc(suspectedItemId);
          transaction.update(suspectedDoc, {
            'status': 'approved',
          });
        } else {
          // No action - restore suspected item
          final suspectedDoc =
              _firestore.collection('marketplace_items').doc(suspectedItemId);
          transaction.update(suspectedDoc, {
            'status': 'approved',
          });
        }
      });

      Logger.info('Plagiarism flag reviewed: $flagId (action: $action)');
    } catch (e) {
      Logger.error('Error reviewing plagiarism flag: $e');
      rethrow;
    }
  }

  /// Get all pending plagiarism flags (admin function)
  Future<List<Map<String, dynamic>>> getPendingPlagiarismFlags({
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('plagiarism_flags')
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error fetching plagiarism flags: $e');
      return [];
    }
  }

  // ============================================================================
  // 🆕 PURCHASE HISTORY & ANALYTICS
  // ============================================================================

  /// Get buyer's purchase history with escrow details
  Future<List<Map<String, dynamic>>> getPurchaseHistory({
    required String buyerId,
    int limit = 50,
    String? startAfter,
  }) async {
    try {
      Query query = _firestore
          .collection('marketplace_access')
          .where('buyerId', isEqualTo: buyerId)
          .orderBy('grantedAt', descending: true)
          .limit(limit);

      if (startAfter != null) {
        final lastDoc = await _firestore
            .collection('marketplace_access')
            .doc(startAfter)
            .get();
        if (lastDoc.exists) {
          query = query.startAfterDocument(lastDoc);
        }
      }

      final snapshot = await query.get();

      final purchases = <Map<String, dynamic>>[];

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final itemId = data['itemId'] as String;
        final escrowId = data['escrowId'] as String?;

        // Get item details
        final itemDoc =
            await _firestore.collection('marketplace_items').doc(itemId).get();

        Map<String, dynamic>? escrowData;
        if (escrowId != null) {
          final escrowDoc = await _firestore
              .collection('escrow_transactions')
              .doc(escrowId)
              .get();
          if (escrowDoc.exists) {
            escrowData = escrowDoc.data() as Map<String, dynamic>;
          }
        }

        purchases.add({
          'id': doc.id,
          'itemId': itemId,
          'itemType': data['itemType'],
          'status': data['status'],
          'grantedAt': data['grantedAt'],
          'confirmedAt': data['confirmedAt'],
          'escrowId': escrowId,
          'escrowStatus': escrowData?['status'],
          'canRefund': _canRequestRefund(data, escrowData),
          'item': itemDoc.exists ? itemDoc.data() : null,
        });
      }

      return purchases;
    } catch (e) {
      Logger.error('Error fetching purchase history: $e');
      return [];
    }
  }

  /// Check if buyer can request refund
  bool _canRequestRefund(
    Map<String, dynamic> accessData,
    Map<String, dynamic>? escrowData,
  ) {
    if (escrowData == null) return false;
    if (escrowData['status'] == 'released') return false;
    if (escrowData['status'] == 'refunded') return false;
    if (escrowData['refundRequested'] == true) return false;

    final createdAt = (escrowData['createdAt'] as Timestamp).toDate();
    final daysSince = DateTime.now().difference(createdAt).inDays;

    return daysSince <= refundWindow.inDays;
  }

  /// Get seller's sales analytics
  Future<Map<String, dynamic>> getSellerAnalytics({
    required String sellerId,
    String timeRange = '30days',
  }) async {
    try {
      // Calculate date range
      DateTime? startDate;
      final now = DateTime.now();
      switch (timeRange) {
        case '7days':
          startDate = now.subtract(const Duration(days: 7));
          break;
        case '30days':
          startDate = now.subtract(const Duration(days: 30));
          break;
        case '90days':
          startDate = now.subtract(const Duration(days: 90));
          break;
        case 'all':
          startDate = null; // No filter
          break;
      }

      // Get all seller's items
      final itemsSnapshot = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: sellerId)
          .get();

      if (itemsSnapshot.docs.isEmpty) {
        return {};
      }

      int totalSales = 0;
      int totalEarned = 0;
      int activeListings = 0;
      final salesByType = <String, int>{};
      final topItems = <Map<String, dynamic>>[];
      final items = <Map<String, dynamic>>[];
      double totalRating = 0;
      int totalReviews = 0;
      final salesByDay = <Map<String, dynamic>>[];
      final recentTransactions = <Map<String, dynamic>>[];

      // Get purchases/transactions
      Query purchaseQuery = _firestore
          .collection('marketplace_purchases')
          .where('sellerId', isEqualTo: sellerId);

      if (startDate != null) {
        purchaseQuery =
            purchaseQuery.where('purchaseDate', isGreaterThan: startDate);
      }

      final purchasesSnapshot = await purchaseQuery.get();

      // Build sales by day map
      final salesByDayMap = <String, int>{};
      for (final purchaseDoc in purchasesSnapshot.docs) {
        final purchaseData = purchaseDoc.data() as Map<String, dynamic>;
        final purchaseDate =
            (purchaseData['purchaseDate'] as Timestamp).toDate();
        final dayKey = DateFormat('yyyy-MM-dd').format(purchaseDate);
        salesByDayMap[dayKey] = (salesByDayMap[dayKey] ?? 0) + 1;
        totalSales++;

        // Add to recent transactions
        recentTransactions.add({
          'itemTitle': purchaseData['itemTitle'] ?? 'Unknown',
          'buyerName': purchaseData['buyerName'] ?? 'Anonymous',
          'amount': purchaseData['price'] ?? 0,
          'date': purchaseDate.toIso8601String(),
        });
      }

      // Convert sales by day to list format for chart
      final sortedDays = salesByDayMap.keys.toList()..sort();
      for (final day in sortedDays) {
        salesByDay.add({
          'date': day,
          'sales': salesByDayMap[day],
        });
      }

      // Sort recent transactions by date (newest first)
      recentTransactions.sort((a, b) {
        final dateA = DateTime.parse(a['date'] as String);
        final dateB = DateTime.parse(b['date'] as String);
        return dateB.compareTo(dateA);
      });

      // Process items
      for (final itemDoc in itemsSnapshot.docs) {
        final itemData = itemDoc.data();
        final itemId = itemDoc.id;
        final title = itemData['title'] as String? ?? 'Unknown';
        final price = itemData['price'] as int? ?? 0;
        final status = itemData['status'] as String? ?? 'pending';
        final type = itemData['type'] as String? ?? 'other';
        final rating = itemData['averageRating'] as double? ?? 0.0;
        final ratingCount = itemData['ratingCount'] as int? ?? 0;

        // Count sales for this item in time range
        final itemPurchasesSnapshot = await _firestore
            .collection('marketplace_purchases')
            .where('itemId', isEqualTo: itemId)
            .where('purchaseDate', isGreaterThan: startDate ?? DateTime(2000))
            .get();

        final itemSalesInRange = itemPurchasesSnapshot.docs.length;
        final itemEarned = itemSalesInRange * price;

        salesByType[type] = (salesByType[type] ?? 0) + itemSalesInRange;
        totalEarned += itemEarned;

        if (status == 'approved') {
          activeListings++;
        }

        if (rating > 0) {
          totalRating += rating;
          totalReviews += ratingCount;
        }

        // Add to items list
        items.add({
          'id': itemId,
          'title': title,
          'price': price,
          'sales': itemSalesInRange,
          'rating': rating,
          'status': status,
        });

        // Add to top items if has sales
        if (itemSalesInRange > 0) {
          topItems.add({
            'title': title,
            'sales': itemSalesInRange,
            'earned': itemEarned,
            'rating': rating,
          });
        }
      }

      // Sort top items by sales
      topItems.sort((a, b) => (b['sales'] as int).compareTo(a['sales'] as int));

      // Get recent reviews
      final reviewsSnapshot = await _firestore
          .collection('marketplace_reviews')
          .where('sellerId', isEqualTo: sellerId)
          .orderBy('createdAt', descending: true)
          .limit(5)
          .get();

      final recentReviews = <Map<String, dynamic>>[];
      for (final reviewDoc in reviewsSnapshot.docs) {
        final reviewData = reviewDoc.data();
        recentReviews.add({
          'username': reviewData['buyerName'] ?? 'Anonymous',
          'rating': reviewData['rating'] ?? 5,
          'comment': reviewData['comment'] ?? '',
          'itemTitle': reviewData['itemTitle'] ?? 'Unknown',
        });
      }

      return {
        'totalSales': totalSales,
        'totalEarned': totalEarned,
        'totalItems': activeListings,
        'averageRating':
            totalReviews > 0 ? totalRating / itemsSnapshot.docs.length : 0.0,
        'totalReviews': totalReviews,
        'salesByDay': salesByDay,
        'salesByItem': salesByType,
        'topItems': topItems,
        'items': items,
        'recentReviews': recentReviews,
        'recentTransactions': recentTransactions.take(10).toList(),
      };
    } catch (e) {
      Logger.error('Error fetching seller analytics: $e');
      return {};
    }
  }

  /// Delete a marketplace item (soft delete - set status to 'deleted')
  Future<void> deleteItem(String itemId) async {
    try {
      await _firestore.collection('marketplace_items').doc(itemId).update({
        'status': 'deleted',
        'deletedAt': FieldValue.serverTimestamp(),
      });
      Logger.info('Item deleted: $itemId');
    } catch (e) {
      Logger.error('Error deleting item: $e');
      throw Exception('Failed to delete item');
    }
  }

  /// Check if a user has purchased a specific item
  Future<bool> hasUserPurchased({
    required String userId,
    required String itemId,
  }) async {
    try {
      final purchaseSnapshot = await _firestore
          .collection('marketplace_purchases')
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      return purchaseSnapshot.docs.isNotEmpty;
    } catch (e) {
      Logger.error('Error checking purchase status: $e');
      return false;
    }
  }

  /// Get all items created by a specific creator
  Future<List<MarketplaceItem>> getCreatorItems({
    required String creatorId,
    int limit = 20,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId)
          .where('status', isEqualTo: 'approved')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error fetching creator items: $e');
      return [];
    }
  }

  /// Get creator name from user ID
  Future<String> _getCreatorName(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        return data?['displayName'] as String? ??
            data?['name'] as String? ??
            data?['email']?.toString().split('@').first ??
            'User';
      }
      return 'User';
    } catch (e) {
      Logger.warning('Error getting creator name: $e');
      return 'User';
    }
  }

  /// Extract page count from PDF file
  Future<int> _extractPdfPageCount(File file) async {
    try {
      final bytes = await file.readAsBytes();
      final pdfString = String.fromCharCodes(bytes);

      // Method 1: Count /Page objects
      final pagePattern = RegExp(r'/Type\s*/Page[^s]');
      final pageMatches = pagePattern.allMatches(pdfString);
      if (pageMatches.isNotEmpty) {
        return pageMatches.length;
      }

      // Method 2: Look for /Count in Pages object
      final countPattern = RegExp(r'/Count\s+(\d+)');
      final countMatch = countPattern.firstMatch(pdfString);
      if (countMatch != null) {
        return int.tryParse(countMatch.group(1) ?? '1') ?? 1;
      }

      // Method 3: Count "endobj" markers as rough estimate
      final endobjCount = RegExp(r'endobj').allMatches(pdfString).length;
      if (endobjCount > 0) {
        // Rough heuristic: typically 3-5 objects per page
        return (endobjCount / 4).ceil().clamp(1, 1000);
      }

      // Default fallback
      return 1;
    } catch (e) {
      Logger.warning('Error extracting PDF page count: $e');
      return 1; // Safe default
    }
  }

  // ============================================================================
  // 🆕 UNIFIED MARKETPLACE METHODS (Notes + Decks)
  // ============================================================================

  /// Publish item to marketplace (UNIFIED: supports both notes and decks)
  Future<MarketplaceItem> publishItem({
    required MarketplaceItemType type,
    required String creatorId,
    required String title,
    required String description,
    required String subject,
    required int priceLp,
    List<String>? tags,

    // Note-specific (required if type == note)
    File? file,
    String? level,

    // Deck-specific (required if type == deck)
    List<Flashcard>? cards,
    bool isAIGenerated = false,
    String? sourceDocumentId,
  }) async {
    try {
      // SECURITY: Rate limiting for publishing
      final rateLimitResult = _rateLimiter.checkAndRecord(
        userId: creatorId,
        operationType: 'marketplace_publish',
      );
      if (!rateLimitResult.allowed) {
        throw RateLimitException(
          'Publishing rate limit exceeded. ${rateLimitResult.message}',
          retryAfter: rateLimitResult.retryAfter,
        );
      }

      Logger.info('Publishing ${type.name}: $title by $creatorId');

      // Validate type-specific inputs
      if (type == MarketplaceItemType.note && file == null) {
        throw ArgumentError('file is required for note type');
      }
      if (type == MarketplaceItemType.deck &&
          (cards == null || cards.isEmpty)) {
        throw ArgumentError('cards are required for deck type');
      }

      // SECURITY: Validate price bounds
      if (priceLp < minPriceLP) {
        throw ArgumentError(
            'Price must be at least $minPriceLP LP (received: $priceLp)');
      }
      if (priceLp > maxPriceLP) {
        throw ArgumentError(
            'Price cannot exceed $maxPriceLP LP (received: $priceLp)');
      }

      // SECURITY: Validate and sanitize text inputs
      if (title.isEmpty || title.length > maxTitleLength) {
        throw ArgumentError(
            'Title must be 1-$maxTitleLength characters (received: ${title.length})');
      }
      if (description.length > maxDescriptionLength) {
        throw ArgumentError(
            'Description cannot exceed $maxDescriptionLength characters (received: ${description.length})');
      }

      // Sanitize inputs to prevent XSS and injection attacks
      final sanitizedTitle = _sanitizer.sanitizeInput(title);
      final sanitizedDescription = _sanitizer.sanitizeInput(description);
      final sanitizedSubject = _sanitizer.sanitizeInput(subject);
      final sanitizedTags =
          tags?.map((t) => _sanitizer.sanitizeInput(t)).toList();

      // Check for malicious content patterns
      if (!_sanitizer.isSafeInput(title) ||
          !_sanitizer.isSafeInput(description)) {
        Logger.warning(
            'Potentially malicious content detected in marketplace listing from $creatorId');
        throw ArgumentError('Content contains invalid characters or patterns');
      }

      // Get creator name
      final creatorName = await _getCreatorName(creatorId);

      // Extract content for quality scoring
      String contentForScoring = '';
      if (type == MarketplaceItemType.deck && cards != null) {
        // Extract text from flashcard deck for AI quality analysis
        contentForScoring = _extractDeckContent(cards);
      }

      // Calculate quality score using AI (use sanitized values)
      final qualityMetrics = await _safetyService.calculateQualityScore(
        title: sanitizedTitle,
        description: sanitizedDescription,
        fileContent: contentForScoring,
      );

      // Check for safety issues (use original for accurate detection)
      final safetyCheck = await _safetyService.checkContentSafety(
        title: title,
        description: description,
      );

      // Check for plagiarism (use original for accurate detection)
      final plagiarismCheck = await _safetyService.checkPlagiarism(
        title: title,
        description: description,
        noteId: '', // Empty for new item
      );

      // Determine status
      MarketplaceItemStatus itemStatus;
      if (plagiarismCheck['isPlagiarized'] == true) {
        itemStatus = MarketplaceItemStatus.removed;
      } else if (!safetyCheck['isSafe'] ||
          plagiarismCheck['isSuspicious'] == true) {
        itemStatus = MarketplaceItemStatus.pending;
      } else {
        itemStatus = MarketplaceItemStatus.published;
      }

      MarketplaceItem item;

      if (type == MarketplaceItemType.note) {
        // PUBLISH NOTE
        final fileName =
            '${DateTime.now().millisecondsSinceEpoch}_${file!.path.split('/').last}';
        final storageRef = _storage
            .ref()
            .child('marketplace_items/$creatorId/notes/$fileName');
        final uploadTask = await storageRef.putFile(file);
        final fileUrl = await uploadTask.ref.getDownloadURL();
        final fileSizeBytes = await file.length();
        final pageCount = await _extractPdfPageCount(file);

        item = MarketplaceItem(
          id: '',
          type: MarketplaceItemType.note,
          creatorId: creatorId,
          creatorName: creatorName,
          title: sanitizedTitle,
          description: sanitizedDescription,
          subject: sanitizedSubject,
          tags: sanitizedTags ?? [],
          priceLP: priceLp,
          suggestedPriceLP: priceLp,
          qualityScore: qualityMetrics['overallScore'] ?? 0.5,
          status: itemStatus,
          publishedAt: DateTime.now(),

          // Note-specific
          fileUrl: fileUrl,
          fileSize: fileSizeBytes,
          pageCount: pageCount,

          // AI analysis
          aiAnalysis: {
            ...qualityMetrics,
            'plagiarismScore': plagiarismCheck['similarity'] ?? 0.0,
            'safetyCategories': safetyCheck['categories'] ?? {},
          },
          plagiarismScore: plagiarismCheck['similarity'] ?? 0.0,
        );
      } else {
        // PUBLISH DECK
        final deckRef = _firestore.collection('marketplace_decks').doc();

        // Save full deck to subcollection
        final batch = _firestore.batch();
        for (int i = 0; i < cards!.length; i++) {
          final cardRef = deckRef.collection('cards').doc();
          batch.set(cardRef, {
            ...cards[i].toFirestore(),
            'order': i,
          });
        }
        await batch.commit();

        // Generate preview cards (first 5)
        final previewCards = cards
            .take(5)
            .map((card) => FlashcardPreview(
                  front: card.front,
                  back: card.back,
                  hint: card.hint,
                  imageUrl: null, // Flashcard model doesn't have image URLs yet
                ))
            .toList();

        item = MarketplaceItem(
          id: '',
          type: MarketplaceItemType.deck,
          creatorId: creatorId,
          creatorName: creatorName,
          title: sanitizedTitle,
          description: sanitizedDescription,
          subject: sanitizedSubject,
          tags: sanitizedTags ?? [],
          priceLP: priceLp,
          suggestedPriceLP: priceLp,
          qualityScore: qualityMetrics['overallScore'] ?? 0.5,
          status: itemStatus,
          publishedAt: DateTime.now(),

          // Deck-specific
          cardCount: cards.length,
          previewCards: previewCards,
          fullDeckRef: deckRef.id,
          isAIGenerated: isAIGenerated,
          sourceDocumentId: sourceDocumentId,

          // AI analysis
          aiAnalysis: {
            ...qualityMetrics,
            'plagiarismScore': plagiarismCheck['similarity'] ?? 0.0,
            'safetyCategories': safetyCheck['categories'] ?? {},
          },
          plagiarismScore: plagiarismCheck['similarity'] ?? 0.0,
        );
      }

      // Save to unified collection
      final docRef = await _firestore
          .collection('marketplace_items')
          .add(item.toFirestore());
      final savedItem = item.copyWith(id: docRef.id);

      // Update with ID and embedding
      final updateData = {'id': docRef.id};
      if (plagiarismCheck['embedding'] != null) {
        updateData['embedding'] = plagiarismCheck['embedding'];
      }
      await docRef.update(updateData);

      // Award LP for publishing
      final transactionType = type == MarketplaceItemType.note
          ? LPTransactionType.notePublished
          : LPTransactionType.deckPublished;

      await _lpService.awardLP(
        userId: creatorId,
        amount: LPEconomyService
            .earningRates['note_published']!, // Same rate for both
        type: transactionType,
        source: 'Published: $title',
        relatedItemId: docRef.id,
      );

      _haptics.success();
      Logger.info(
          '${type.name.toUpperCase()} published successfully: ${docRef.id}');

      // 🔔 Send notification to creator
      if (itemStatus == MarketplaceItemStatus.published) {
        await NotificationIntegration.itemPublished(
          creatorId: creatorId,
          itemId: docRef.id,
          itemTitle: title,
          itemType: type.name,
        );
      }

      return savedItem;
    } catch (e) {
      Logger.error('Error publishing ${type.name}: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Search marketplace items (UNIFIED: searches both notes and decks)
  Future<List<MarketplaceItem>> searchItems({
    String? query,
    MarketplaceItemType?
        typeFilter, // null=all, note=notes only, deck=decks only
    String? subject,
    int? maxPrice,
    double? minQuality,
    int limit = 20,
  }) async {
    try {
      // Build base query with only equality filters for Firestore
      Query itemsQuery = _firestore.collection('marketplace_items').where(
            'status',
            isEqualTo:
                MarketplaceItemStatus.published.toString().split('.').last,
          );

      // Type filter (equality - safe to combine)
      if (typeFilter != null) {
        itemsQuery = itemsQuery.where('type',
            isEqualTo: typeFilter.toString().split('.').last);
      }

      // Subject filter (equality - safe to combine)
      if (subject != null) {
        itemsQuery = itemsQuery.where('subject', isEqualTo: subject);
      }

      // OrderBy publishedAt (works with equality filters above)
      itemsQuery =
          itemsQuery.orderBy('publishedAt', descending: true).limit(limit * 2);

      final snapshot = await itemsQuery.get();
      var items = snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();

      // Apply remaining filters client-side to avoid composite index issues
      if (maxPrice != null) {
        items = items.where((item) => item.priceLP <= maxPrice).toList();
      }

      if (minQuality != null) {
        items = items.where((item) => item.qualityScore >= minQuality).toList();
      }

      // Client-side text search
      if (query != null && query.isNotEmpty) {
        final lowerQuery = query.toLowerCase();
        items = items.where((item) {
          return item.title.toLowerCase().contains(lowerQuery) ||
              item.description.toLowerCase().contains(lowerQuery) ||
              item.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
        }).toList();
      }

      return items.take(limit).toList();
    } on FirebaseException {
      // Rethrow Firebase errors so UI can handle them
      rethrow;
    } catch (e) {
      Logger.error('Error searching items: $e');
      return [];
    }
  }

  /// Get trending items (UNIFIED: most unlocked in last 7 days)
  Future<List<MarketplaceItem>> getTrendingItems({
    MarketplaceItemType? typeFilter,
    int limit = 10,
  }) async {
    try {
      // Simplified query - get published items and sort client-side for trending
      Query query = _firestore.collection('marketplace_items').where('status',
          isEqualTo:
              MarketplaceItemStatus.published.toString().split('.').last);

      if (typeFilter != null) {
        query = query.where('type',
            isEqualTo: typeFilter.toString().split('.').last);
      }

      // Simple orderBy to avoid composite index issues
      final snapshot = await query
          .orderBy('unlockCount', descending: true)
          .limit(limit * 2) // Get more and filter client-side
          .get();

      // Filter for recent items (last 7 days) client-side
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));
      var items = snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .where((item) => item.publishedAt.isAfter(weekAgo))
          .take(limit)
          .toList();

      // If not enough recent items, return all items
      if (items.length < limit ~/ 2) {
        items = snapshot.docs
            .map((doc) => MarketplaceItem.fromFirestore(doc))
            .take(limit)
            .toList();
      }

      return items;
    } on FirebaseException {
      // Rethrow Firebase errors so UI can handle them
      rethrow;
    } catch (e) {
      Logger.error('Error getting trending items: $e');
      return [];
    }
  }

  /// Unlock item (UNIFIED: purchase with LP)
  Future<void> unlockItem({
    required String buyerId,
    required String itemId,
  }) async {
    try {
      Logger.info('User $buyerId unlocking item $itemId');

      // Get item details
      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();
      if (!itemDoc.exists) {
        throw Exception('Item not found');
      }

      final item = MarketplaceItem.fromFirestore(itemDoc);

      // Check if already unlocked
      final existingUnlock = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: buyerId)
          .where('itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      if (existingUnlock.docs.isNotEmpty) {
        throw Exception('Item already unlocked');
      }

      // Check if buying own item
      if (item.creatorId == buyerId) {
        throw Exception('Cannot purchase your own item');
      }

      // Process payment atomically
      await _firestore.runTransaction((txn) async {
        // Deduct LP from buyer
        final transactionType = item.type == MarketplaceItemType.note
            ? LPTransactionType.notePurchased
            : LPTransactionType.deckPurchased;

        await _lpService.spendLP(
          userId: buyerId,
          amount: item.priceLP,
          type: transactionType,
          source: 'Unlocked: ${item.title}',
          relatedItemId: itemId,
          metadata: {
            'itemTitle': item.title,
            'itemType': item.type.name,
            'creatorId': item.creatorId,
          },
        );

        // Calculate creator earnings (70%)
        int creatorEarnings = (item.priceLP * 0.70).round();

        // Award LP to creator
        final soldType = item.type == MarketplaceItemType.note
            ? LPTransactionType.noteSold
            : LPTransactionType.deckSold;

        await _lpService.awardLP(
          userId: item.creatorId,
          amount: creatorEarnings,
          type: soldType,
          source: '${item.type.name.toUpperCase()} sold: ${item.title}',
          relatedItemId: itemId,
          metadata: {
            'itemTitle': item.title,
            'itemType': item.type.name,
            'buyerId': buyerId,
            'totalPrice': item.priceLP,
          },
          showNotification: true,
        );

        // Create unlock record
        txn.set(_firestore.collection('marketplace_unlocks').doc(), {
          'userId': buyerId,
          'itemId': itemId,
          'itemType': item.type.toString().split('.').last,
          'creatorId': item.creatorId,
          'pricePaid': item.priceLP,
          'unlockedAt': FieldValue.serverTimestamp(),
        });

        // Update item stats
        txn.update(_firestore.collection('marketplace_items').doc(itemId), {
          'unlockCount': FieldValue.increment(1),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      });

      // If deck, import to user's flashcard collection
      if (item.type == MarketplaceItemType.deck && item.fullDeckRef != null) {
        await _importDeckToUserCollection(buyerId, item);
      }

      _haptics.heavyImpact();
      Logger.info('Item unlocked successfully');

      // � Play purchase sound
      await AppSoundNotificationService.instance.onPurchaseComplete(
        itemName: item.title,
        userId: buyerId,
        lpSpent: item.priceLP,
      );

      // �🔔 Notify buyer of successful unlock
      await NotificationIntegration.itemUnlocked(
        buyerId: buyerId,
        itemTitle: item.title,
        itemId: itemId,
        lpSpent: item.priceLP,
      );

      // 🔔 Notify creator of purchase + sound
      final buyerName = await _getCreatorName(buyerId);
      int creatorEarnings = (item.priceLP * 0.70).round();
      await AppSoundNotificationService.instance.onSaleReceived(
        creatorId: item.creatorId,
        itemName: item.title,
        buyerName: buyerName,
        lpEarned: creatorEarnings,
      );
      await NotificationIntegration.itemPurchased(
        creatorId: item.creatorId,
        buyerName: buyerName,
        itemTitle: item.title,
        lpEarned: creatorEarnings,
        itemId: itemId,
      );

      // 🔔 Check for revenue milestones
      await _checkRevenueMilestones(item.creatorId, creatorEarnings);
    } catch (e) {
      Logger.error('Error unlocking item: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Check if a user has unlocked an item
  /// Returns true if the item has been purchased/unlocked
  Future<bool> isItemUnlocked(String userId, String itemId) async {
    try {
      final unlockQuery = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      return unlockQuery.docs.isNotEmpty;
    } catch (e) {
      Logger.error('Error checking unlock status: $e');
      return false;
    }
  }

  /// Import purchased deck to user's flashcard collection
  Future<void> _importDeckToUserCollection(
      String userId, MarketplaceItem deck) async {
    try {
      if (deck.fullDeckRef == null) return;

      // Get full deck cards
      final cardsSnapshot = await _firestore
          .collection('marketplace_decks')
          .doc(deck.fullDeckRef)
          .collection('cards')
          .orderBy('order')
          .get();

      if (cardsSnapshot.docs.isEmpty) return;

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
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Import cards
      final batch = _firestore.batch();
      for (final cardDoc in cardsSnapshot.docs) {
        final cardRef = userDeckRef.collection('cards').doc();
        batch.set(cardRef, cardDoc.data());
      }
      await batch.commit();

      Logger.info('Deck imported to user collection: ${userDeckRef.id}');

      // 🔔 Emit event for cross-feature integration (Timetable, Study tracking)
      AppEventBus.instance.emit(DeckImportedEvent(
        userId: userId,
        deckId: deck.id,
        importedDeckId: userDeckRef.id,
        cardCount: deck.cardCount ?? cardsSnapshot.docs.length,
        metadata: {
          'title': deck.title,
          'subject': deck.subject,
          'isPurchased': true,
          'sellerId': deck.creatorId,
        },
      ));
    } catch (e) {
      Logger.error('Error importing deck: $e');
    }
  }

  /// Get user's unlocked items
  Future<List<MarketplaceItem>> getUnlockedItems(String userId,
      {MarketplaceItemType? typeFilter}) async {
    try {
      Query query = _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId);

      if (typeFilter != null) {
        query = query.where('itemType',
            isEqualTo: typeFilter.toString().split('.').last);
      }

      final unlocks = await query.orderBy('unlockedAt', descending: true).get();

      if (unlocks.docs.isEmpty) return [];

      final itemIds =
          unlocks.docs.map((doc) => doc['itemId'] as String).toList();

      // Fetch items in batches
      final List<MarketplaceItem> items = [];
      for (int i = 0; i < itemIds.length; i += 10) {
        final batch = itemIds.skip(i).take(10).toList();
        final itemDocs = await _firestore
            .collection('marketplace_items')
            .where(FieldPath.documentId, whereIn: batch)
            .get();
        items.addAll(
            itemDocs.docs.map((doc) => MarketplaceItem.fromFirestore(doc)));
      }

      return items;
    } catch (e) {
      Logger.error('Error getting unlocked items: $e');
      return [];
    }
  }

  /// Get user's published items
  Future<List<MarketplaceItem>> getMyItems(String creatorId,
      {MarketplaceItemType? typeFilter}) async {
    try {
      Query query = _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId);

      if (typeFilter != null) {
        query = query.where('type',
            isEqualTo: typeFilter.toString().split('.').last);
      }

      final snapshot =
          await query.orderBy('publishedAt', descending: true).get();

      return snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting my items: $e');
      return [];
    }
  }

  /// Unlock note (purchase with LP)
  Future<void> unlockNote({
    required String buyerId,
    required String noteId,
  }) async {
    try {
      Logger.info('User $buyerId unlocking note $noteId');

      // Get note details
      final noteDoc =
          await _firestore.collection('marketplace_items').doc(noteId).get();
      if (!noteDoc.exists) {
        throw Exception('Note not found');
      }

      final note = MarketplaceItem.fromFirestore(noteDoc);

      // Check if already unlocked
      final existingUnlock = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: buyerId)
          .where('noteId', isEqualTo: noteId)
          .limit(1)
          .get();

      if (existingUnlock.docs.isNotEmpty) {
        throw Exception('Note already unlocked');
      }

      // Check if buying own note
      if (note.creatorId == buyerId) {
        throw Exception('Cannot purchase your own note');
      }

      // Process payment atomically
      await _firestore.runTransaction((txn) async {
        // Deduct LP from buyer
        await _lpService.spendLP(
          userId: buyerId,
          amount: note.priceLP,
          type: LPTransactionType.notePurchased,
          source: 'Unlocked: ${note.title}',
          relatedItemId: noteId,
          metadata: {
            'noteTitle': note.title,
            'creatorId': note.creatorId,
          },
        );

        // Calculate creator earnings (70%)
        int creatorEarnings = (note.priceLP * 0.70).round();

        // Award LP to creator (70%)
        await _lpService.awardLP(
          userId: note.creatorId,
          amount: creatorEarnings,
          type: LPTransactionType.noteSold,
          source: 'Note sold: ${note.title}',
          relatedItemId: noteId,
          metadata: {
            'noteTitle': note.title,
            'buyerId': buyerId,
            'totalPrice': note.priceLP,
          },
          showNotification: true,
        );

        // Platform fee (30%) - tracked but not added to any user
        // This would go to app operations/maintenance

        // Create unlock record
        final unlockData = {
          'userId': buyerId,
          'noteId': noteId,
          'creatorId': note.creatorId,
          'pricePaid': note.priceLP,
          'unlockedAt': FieldValue.serverTimestamp(),
        };
        txn.set(_firestore.collection('marketplace_unlocks').doc(), unlockData);

        // Update note stats
        txn.update(_firestore.collection('marketplace_notes').doc(noteId), {
          'unlockCount': FieldValue.increment(1),
          'lastUpdated': FieldValue.serverTimestamp(),
        });
      });

      // Haptic feedback
      _haptics.heavyImpact();

      Logger.info('Note unlocked successfully');
    } catch (e) {
      Logger.error('Error unlocking note: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Search marketplace notes
  Future<List<MarketplaceItem>> searchNotes({
    String? query,
    String? subject,
    String? level,
    int? maxPrice,
    double? minQuality,
    int limit = 20,
  }) async {
    try {
      Query notesQuery = _firestore
          .collection('marketplace_items')
          .where('type', isEqualTo: 'note')
          .where('status',
              isEqualTo:
                  MarketplaceItemStatus.published.toString().split('.').last);

      if (subject != null) {
        notesQuery = notesQuery.where('subject', isEqualTo: subject);
      }

      if (level != null) {
        notesQuery = notesQuery.where('level', isEqualTo: level);
      }

      if (maxPrice != null) {
        notesQuery = notesQuery.where('priceLP', isLessThanOrEqualTo: maxPrice);
      }

      if (minQuality != null) {
        notesQuery = notesQuery.where('qualityScore',
            isGreaterThanOrEqualTo: minQuality);
      }

      notesQuery =
          notesQuery.orderBy('publishedAt', descending: true).limit(limit);

      final snapshot = await notesQuery.get();
      var notes = snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();

      // Client-side text search if query provided
      if (query != null && query.isNotEmpty) {
        final lowerQuery = query.toLowerCase();
        notes = notes.where((note) {
          return note.title.toLowerCase().contains(lowerQuery) ||
              note.description.toLowerCase().contains(lowerQuery) ||
              note.tags.any((tag) => tag.toLowerCase().contains(lowerQuery));
        }).toList();
      }

      return notes;
    } catch (e) {
      Logger.error('Error searching notes: $e');
      return [];
    }
  }

  /// Get user's unlocked notes
  Future<List<MarketplaceItem>> getUnlockedNotes(String userId) async {
    try {
      // Get unlock records
      final unlocks = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId)
          .orderBy('unlockedAt', descending: true)
          .get();

      if (unlocks.docs.isEmpty) return [];

      // Get note IDs
      final noteIds =
          unlocks.docs.map((doc) => doc['noteId'] as String).toList();

      // Fetch notes (Firestore 'in' query limit is 10, so batch if needed)
      final List<MarketplaceItem> notes = [];
      for (int i = 0; i < noteIds.length; i += 10) {
        final batch = noteIds.skip(i).take(10).toList();
        final noteDocs = await _firestore
            .collection('marketplace_items')
            .where(FieldPath.documentId, whereIn: batch)
            .where('type', isEqualTo: 'note')
            .get();
        notes.addAll(
            noteDocs.docs.map((doc) => MarketplaceItem.fromFirestore(doc)));
      }

      return notes;
    } catch (e) {
      Logger.error('Error getting unlocked notes: $e');
      return [];
    }
  }

  /// Get user's published notes
  Future<List<MarketplaceItem>> getMyNotes(String creatorId) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId)
          .where('type', isEqualTo: 'note')
          .orderBy('publishedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting my notes: $e');
      return [];
    }
  }

  /// Rate a note
  Future<void> rateNote({
    required String userId,
    required String noteId,
    required double rating, // 0.0 to 5.0
    String? review,
  }) async {
    try {
      if (rating < 0 || rating > 5) {
        throw Exception('Rating must be between 0 and 5');
      }

      // Check if already rated
      final existingRating = await _firestore
          .collection('marketplace_ratings')
          .where('userId', isEqualTo: userId)
          .where('noteId', isEqualTo: noteId)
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
        await _firestore.collection('marketplace_ratings').add({
          'userId': userId,
          'noteId': noteId,
          'rating': rating,
          'review': review,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Recalculate note's average rating
      await _recalculateNoteRating(noteId);

      // Haptic feedback
      _haptics.lightImpact();

      Logger.info('Note rated: $noteId - $rating stars');

      // 🔔 Notify creator of new rating (only for new ratings, not updates)
      if (existingRating.docs.isEmpty) {
        final noteDoc =
            await _firestore.collection('marketplace_items').doc(noteId).get();
        if (noteDoc.exists) {
          final note = MarketplaceItem.fromFirestore(noteDoc);
          final reviewerName = await _getCreatorName(userId);
          await NotificationIntegration.itemRating(
            creatorId: note.creatorId,
            reviewerName: reviewerName,
            itemTitle: note.title,
            rating: rating,
            itemId: noteId,
          );
        }
      }
    } catch (e) {
      Logger.error('Error rating note: $e');
      rethrow;
    }
  }

  /// Recalculate note's average rating
  Future<void> _recalculateNoteRating(String noteId) async {
    try {
      final ratings = await _firestore
          .collection('marketplace_ratings')
          .where('noteId', isEqualTo: noteId)
          .get();

      if (ratings.docs.isEmpty) return;

      double sum = 0;
      for (final doc in ratings.docs) {
        sum += (doc['rating'] as num).toDouble();
      }

      final averageRating = sum / ratings.docs.length;

      await _firestore.collection('marketplace_notes').doc(noteId).update({
        'averageRating': averageRating,
        'totalRatings': ratings.docs.length,
      });
    } catch (e) {
      Logger.error('Error recalculating rating: $e');
    }
  }

  /// Report note
  Future<void> reportNote({
    required String reporterId,
    required String noteId,
    required String reason,
    String? details,
  }) async {
    try {
      await _firestore.collection('marketplace_reports').add({
        'reporterId': reporterId,
        'noteId': noteId,
        'reason': reason,
        'details': details,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Flag note for review if multiple reports
      final reportCount = await _firestore
          .collection('marketplace_reports')
          .where('noteId', isEqualTo: noteId)
          .where('status', isEqualTo: 'pending')
          .count()
          .get();

      if ((reportCount.count ?? 0) >= 3) {
        await _firestore.collection('marketplace_items').doc(noteId).update({
          'status': MarketplaceItemStatus.pending.toString().split('.').last,
        });
      }

      // Haptic feedback
      _haptics.mediumImpact();

      Logger.info('Note reported: $noteId');
    } catch (e) {
      Logger.error('Error reporting note: $e');
      rethrow;
    }
  }

  /// Check if user has unlocked a note
  Future<bool> hasUnlockedNote(String userId, String noteId) async {
    try {
      final unlock = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId)
          .where('noteId', isEqualTo: noteId)
          .limit(1)
          .get();

      return unlock.docs.isNotEmpty;
    } catch (e) {
      Logger.error('Error checking unlock status: $e');
      return false;
    }
  }

  /// Get trending notes (most unlocked in last 7 days)
  Future<List<MarketplaceItem>> getTrendingNotes({int limit = 10}) async {
    try {
      final weekAgo = DateTime.now().subtract(const Duration(days: 7));

      final snapshot = await _firestore
          .collection('marketplace_items')
          .where('type', isEqualTo: 'note')
          .where('status',
              isEqualTo:
                  MarketplaceItemStatus.published.toString().split('.').last)
          .where('publishedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekAgo))
          .orderBy('unlockCount', descending: true)
          .orderBy('publishedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting trending notes: $e');
      return [];
    }
  }

  /// Get creator earnings summary
  Future<Map<String, dynamic>> getCreatorEarnings(String creatorId) async {
    try {
      // Get all published notes
      final notes = await getMyNotes(creatorId);

      int totalEarnings = 0;
      int totalUnlocks = 0;
      int totalNotes = notes.length;
      int publishedNotes = 0;

      for (final note in notes) {
        if (note.status == MarketplaceItemStatus.published) {
          publishedNotes++;
        }
        totalUnlocks += note.unlockCount;
        // Calculate earnings: creator gets 70% of price per unlock
        int creatorShare = (note.priceLP * 0.70).round();
        totalEarnings += creatorShare * note.unlockCount;
      }

      return {
        'totalEarnings': totalEarnings,
        'totalUnlocks': totalUnlocks,
        'totalNotes': totalNotes,
        'publishedNotes': publishedNotes,
        'averageEarningsPerNote':
            totalNotes > 0 ? totalEarnings / totalNotes : 0,
        'averageUnlocksPerNote': totalNotes > 0 ? totalUnlocks / totalNotes : 0,
      };
    } catch (e) {
      Logger.error('Error getting creator earnings: $e');
      return {};
    }
  }

  /// Get ratings for a specific note
  Future<List<ItemRating>> getNoteRatings(String noteId) async {
    try {
      Logger.info('Loading ratings for note: $noteId');

      final snapshot = await _firestore
          .collection('item_ratings')
          .where('itemId', isEqualTo: noteId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) => ItemRating.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error loading note ratings: $e');
      return [];
    }
  }

  /// Extract text content from flashcard deck for AI quality analysis
  /// Concatenates front and back text from all cards
  String _extractDeckContent(List<Flashcard> cards) {
    final buffer = StringBuffer();

    for (int i = 0; i < cards.length; i++) {
      final card = cards[i];
      buffer.writeln('Card ${i + 1}:');
      buffer.writeln('Front: ${card.front}');
      buffer.writeln('Back: ${card.back}');
      if (card.hint != null && card.hint!.isNotEmpty) {
        buffer.writeln('Hint: ${card.hint}');
      }
      buffer.writeln(); // Add blank line between cards
    }

    final content = buffer.toString();
    Logger.info(
        'Extracted deck content: ${content.length} characters from ${cards.length} cards');
    return content;
  }

  // ============================================================================
  // ENTERPRISE FEATURES - VERSION CONTROL
  // ============================================================================

  /// Publish update to existing item
  Future<void> publishUpdate({
    required String itemId,
    required String changelog,
    File? updatedFile, // For notes
    List<Flashcard>? updatedCards, // For decks
  }) async {
    try {
      Logger.info('Publishing update for item: $itemId');

      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();
      if (!itemDoc.exists) {
        throw Exception('Item not found');
      }

      final item = MarketplaceItem.fromFirestore(itemDoc);
      final currentVersion = item.currentVersion;
      final newVersion = currentVersion + 1;

      String? newFileUrl;
      if (updatedFile != null && item.isNote) {
        // Upload new file version
        final fileName =
            '${DateTime.now().millisecondsSinceEpoch}_v${newVersion}_${updatedFile.path.split('/').last}';
        final storageRef = _storage
            .ref()
            .child('marketplace_notes/${item.creatorId}/$fileName');
        final uploadTask = await storageRef.putFile(updatedFile);
        newFileUrl = await uploadTask.ref.getDownloadURL();
      }

      List<FlashcardPreview>? newPreviewCards;
      if (updatedCards != null && item.isDeck) {
        newPreviewCards = updatedCards
            .take(5)
            .map((card) => FlashcardPreview(
                  front: card.front,
                  back: card.back,
                  hint: card.hint,
                ))
            .toList();
      }

      // Store version history
      await _firestore
          .collection('marketplace_items')
          .doc(itemId)
          .collection('versions')
          .add(ItemVersion(
            id: '',
            itemId: itemId,
            version: newVersion,
            changelog: changelog,
            publishedAt: DateTime.now(),
            fileUrl: newFileUrl ?? item.fileUrl,
            updatedCards: newPreviewCards,
          ).toFirestore());

      // Update main item
      final updates = <String, dynamic>{
        'currentVersion': newVersion,
        'lastUpdated': FieldValue.serverTimestamp(),
        'changelog': changelog,
        'hasUpdates': true,
      };

      if (newFileUrl != null) {
        updates['fileUrl'] = newFileUrl;
      }
      if (newPreviewCards != null) {
        updates['previewCards'] =
            newPreviewCards.map((c) => c.toMap()).toList();
      }

      await _firestore
          .collection('marketplace_items')
          .doc(itemId)
          .update(updates);

      // Notify all buyers
      await _notifyBuyersOfUpdate(itemId, newVersion, changelog);

      _haptics.success();
      Logger.info('Update published: v$newVersion');
    } catch (e) {
      Logger.error('Error publishing update: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Notify buyers of update
  Future<void> _notifyBuyersOfUpdate(
      String itemId, int version, String changelog) async {
    try {
      // Get item details
      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();
      if (!itemDoc.exists) return;

      final item = MarketplaceItem.fromFirestore(itemDoc);

      // Get all buyers
      final unlocks = await _firestore
          .collection('marketplace_unlocks')
          .where('itemId', isEqualTo: itemId)
          .get();

      // 🔔 Send update notification to each buyer
      for (final unlock in unlocks.docs) {
        final buyerId = unlock.data()['userId'] as String;

        await NotificationIntegration.itemVersionUpdate(
          userId: buyerId,
          itemTitle: item.title,
          newVersion: version,
          changelog: changelog.length > 100
              ? '${changelog.substring(0, 100)}...'
              : changelog,
          itemId: itemId,
        );
      }
    } catch (e) {
      Logger.error('Error notifying buyers: $e');
    }
  }

  /// Get version history
  Future<List<ItemVersion>> getVersionHistory(String itemId) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_items')
          .doc(itemId)
          .collection('versions')
          .orderBy('version', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ItemVersion.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error loading version history: $e');
      return [];
    }
  }

  // ============================================================================
  // ENTERPRISE FEATURES - WISHLIST & CART
  // ============================================================================

  /// Add item to wishlist
  Future<void> addToWishlist(String userId, String itemId) async {
    try {
      Logger.info('Adding item $itemId to wishlist for user $userId');

      // Get item name for sound notification
      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();
      final itemName = itemDoc.exists
          ? (itemDoc.data()?['title'] as String? ?? 'Item')
          : 'Item';

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .doc(itemId)
          .set(WishlistEntry(
            id: itemId,
            userId: userId,
            itemId: itemId,
            addedAt: DateTime.now(),
          ).toFirestore());

      // Increment wishlist count on item
      await _firestore.collection('marketplace_items').doc(itemId).update({
        'wishlistCount': FieldValue.increment(1),
      });

      _haptics.success();

      // 🔊 Play wishlist sound
      await AppSoundNotificationService.instance
          .onAddToWishlist(itemName: itemName);
    } catch (e) {
      Logger.error('Error adding to wishlist: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Remove item from wishlist
  Future<void> removeFromWishlist(String userId, String itemId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .doc(itemId)
          .delete();

      // Decrement wishlist count
      await _firestore.collection('marketplace_items').doc(itemId).update({
        'wishlistCount': FieldValue.increment(-1),
      });

      _haptics.lightImpact();

      // 🔊 Play remove sound
      await AppSoundNotificationService.instance
          .onRemoveFromWishlist(itemName: 'Item');
    } catch (e) {
      Logger.error('Error removing from wishlist: $e');
      rethrow;
    }
  }

  /// Get user's wishlist
  Future<List<MarketplaceItem>> getWishlist(String userId) async {
    try {
      final wishlistDocs = await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .orderBy('addedAt', descending: true)
          .get();

      final itemIds = wishlistDocs.docs.map((doc) => doc.id).toList();
      if (itemIds.isEmpty) return [];

      final itemDocs = await Future.wait(itemIds.map(
          (id) => _firestore.collection('marketplace_items').doc(id).get()));

      return itemDocs
          .where((doc) => doc.exists)
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error loading wishlist: $e');
      return [];
    }
  }

  /// Check if item is in wishlist
  Future<bool> isInWishlist(String userId, String itemId) async {
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .doc(itemId)
          .get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  /// Toggle wishlist
  Future<void> toggleWishlist(String userId, String itemId) async {
    final inWishlist = await isInWishlist(userId, itemId);
    if (inWishlist) {
      await removeFromWishlist(userId, itemId);
    } else {
      await addToWishlist(userId, itemId);
    }
  }

  // ============================================================================
  // ENTERPRISE FEATURES - SOCIAL (COMMENTS, FOLLOWS, RATINGS)
  // ============================================================================

  /// Add comment to item
  Future<void> addComment({
    required String itemId,
    required String userId,
    required String userName,
    required String comment,
    String? userAvatarUrl,
    bool isQuestion = false,
    String? replyToId,
  }) async {
    try {
      Logger.info('Adding comment to item $itemId');

      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();
      final item = MarketplaceItem.fromFirestore(itemDoc);

      if (!item.allowComments) {
        throw Exception('Comments are disabled for this item');
      }

      final commentData = ItemComment(
        id: '',
        itemId: itemId,
        userId: userId,
        userName: userName,
        userAvatarUrl: userAvatarUrl,
        comment: comment,
        createdAt: DateTime.now(),
        isCreatorResponse: userId == item.creatorId,
        isQuestion: isQuestion,
        replyToId: replyToId,
      );

      await _firestore
          .collection('item_comments')
          .add(commentData.toFirestore());

      // Increment comment count
      await _firestore.collection('marketplace_items').doc(itemId).update({
        'commentCount': FieldValue.increment(1),
      });

      _haptics.success();

      // 🔔 Notify creator of new comment (unless commenting on own item)
      if (userId != item.creatorId) {
        await NotificationIntegration.itemComment(
          creatorId: item.creatorId,
          commenterName: userName,
          itemTitle: item.title,
          commentText: comment,
          itemId: itemId,
        );
      }
    } catch (e) {
      Logger.error('Error adding comment: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Get comments for item
  Future<List<ItemComment>> getComments(String itemId, {int limit = 50}) async {
    try {
      final snapshot = await _firestore
          .collection('item_comments')
          .where('itemId', isEqualTo: itemId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => ItemComment.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error loading comments: $e');
      return [];
    }
  }

  /// Like/unlike comment
  Future<void> toggleCommentLike(String commentId, String userId) async {
    try {
      final likeDoc = await _firestore
          .collection('comment_likes')
          .where('commentId', isEqualTo: commentId)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (likeDoc.docs.isEmpty) {
        // Add like
        await _firestore.collection('comment_likes').add({
          'commentId': commentId,
          'userId': userId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        await _firestore.collection('item_comments').doc(commentId).update({
          'likesCount': FieldValue.increment(1),
        });
      } else {
        // Remove like
        await _firestore
            .collection('comment_likes')
            .doc(likeDoc.docs.first.id)
            .delete();
        await _firestore.collection('item_comments').doc(commentId).update({
          'likesCount': FieldValue.increment(-1),
        });
      }

      _haptics.lightImpact();
    } catch (e) {
      Logger.error('Error toggling comment like: $e');
    }
  }

  /// Follow creator
  Future<void> followCreator(String followerId, String creatorId) async {
    try {
      Logger.info('User $followerId following creator $creatorId');

      await _firestore.collection('creator_follows').add(CreatorFollow(
            id: '',
            followerId: followerId,
            creatorId: creatorId,
            followedAt: DateTime.now(),
          ).toFirestore());

      // Increment follower count
      await _firestore.collection('creator_profiles').doc(creatorId).update({
        'followerCount': FieldValue.increment(1),
      });

      _haptics.success();
    } catch (e) {
      Logger.error('Error following creator: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Unfollow creator
  Future<void> unfollowCreator(String followerId, String creatorId) async {
    try {
      final followDocs = await _firestore
          .collection('creator_follows')
          .where('followerId', isEqualTo: followerId)
          .where('creatorId', isEqualTo: creatorId)
          .limit(1)
          .get();

      if (followDocs.docs.isNotEmpty) {
        await _firestore
            .collection('creator_follows')
            .doc(followDocs.docs.first.id)
            .delete();

        await _firestore.collection('creator_profiles').doc(creatorId).update({
          'followerCount': FieldValue.increment(-1),
        });
      }

      _haptics.lightImpact();
    } catch (e) {
      Logger.error('Error unfollowing creator: $e');
      rethrow;
    }
  }

  /// Check if following creator
  Future<bool> isFollowingCreator(String followerId, String creatorId) async {
    try {
      final doc = await _firestore
          .collection('creator_follows')
          .where('followerId', isEqualTo: followerId)
          .where('creatorId', isEqualTo: creatorId)
          .limit(1)
          .get();
      return doc.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Get creator profile
  Future<CreatorProfile?> getCreatorProfile(String creatorId) async {
    try {
      // First try creator_profiles collection
      final profileDoc =
          await _firestore.collection('creator_profiles').doc(creatorId).get();

      if (profileDoc.exists) {
        return CreatorProfile.fromFirestore(profileDoc);
      }

      // Fallback: construct from user data
      final userDoc = await _firestore.collection('users').doc(creatorId).get();

      if (!userDoc.exists) return null;

      final userData = userDoc.data()!;

      // Get creator stats
      final itemsQuery = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId)
          .where('status', isEqualTo: 'published')
          .get();

      final totalSales = itemsQuery.docs.fold<int>(
          0,
          (total, doc) =>
              total + ((doc.data()['unlockCount'] as num?)?.toInt() ?? 0));
      final totalRevenue = itemsQuery.docs.fold<int>(
          0,
          (total, doc) =>
              total + ((doc.data()['totalRevenue'] as num?)?.toInt() ?? 0));
      final avgRating = itemsQuery.docs.isNotEmpty
          ? itemsQuery.docs.fold<double>(
                  0,
                  (total, doc) =>
                      total +
                      ((doc.data()['avgRating'] as num?)?.toDouble() ?? 0)) /
              itemsQuery.docs.length
          : 0.0;

      return CreatorProfile(
        userId: creatorId,
        displayName: userData['displayName'] ?? 'Unknown Creator',
        bio: userData['bio'] ?? '',
        avatarUrl: userData['profilePhoto'] ?? '',
        bannerUrl: null,
        followerCount: 0,
        tier: CreatorTier.rookie,
        badges: [],
        stats: CreatorStats(
          totalItems: itemsQuery.docs.length,
          totalSales: totalSales,
          totalRevenue: totalRevenue,
          avgRating: avgRating,
          totalReviews: 0,
          responseRate: 0.0,
          avgResponseTime: Duration.zero,
        ),
        memberSince:
            (userData['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error getting creator profile: $e');
      return null;
    }
  }

  /// Get creator stats
  Future<CreatorStats> getCreatorStats(String creatorId) async {
    try {
      final itemsQuery = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId)
          .where('status', isEqualTo: 'published')
          .get();

      final totalItems = itemsQuery.docs.length;
      var totalSales = 0;
      var totalRevenue = 0;
      var totalRating = 0.0;
      var totalReviews = 0;

      for (final doc in itemsQuery.docs) {
        final data = doc.data();
        totalSales += (data['unlockCount'] as num?)?.toInt() ?? 0;
        totalRevenue += (data['totalRevenue'] as num?)?.toInt() ?? 0;
        totalRating += (data['avgRating'] as num?)?.toDouble() ?? 0.0;
        totalReviews += (data['ratingCount'] as num?)?.toInt() ?? 0;
      }

      return CreatorStats(
        totalItems: totalItems,
        totalSales: totalSales,
        totalRevenue: totalRevenue,
        avgRating: totalItems > 0 ? totalRating / totalItems : 0.0,
        totalReviews: totalReviews,
        responseRate: 0.0,
        avgResponseTime: Duration.zero,
      );
    } catch (e) {
      Logger.error('Error getting creator stats: $e');
      return CreatorStats(
        totalItems: 0,
        totalSales: 0,
        totalRevenue: 0,
        avgRating: 0.0,
        totalReviews: 0,
        responseRate: 0.0,
        avgResponseTime: Duration.zero,
      );
    }
  }

  /// Get creator items
  Future<List<MarketplaceItem>> getCreatorPublishedItems(
      String creatorId) async {
    try {
      final query = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId)
          .where('status', isEqualTo: 'published')
          .orderBy('publishedAt', descending: true)
          .limit(100)
          .get();

      return query.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error getting creator items: $e');
      return [];
    }
  }

  /// Get creator category stats
  Future<Map<String, int>> getCreatorCategoryStats(String creatorId) async {
    try {
      final itemsQuery = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId)
          .where('status', isEqualTo: 'published')
          .get();

      final stats = <String, int>{};
      for (final doc in itemsQuery.docs) {
        final subject = doc.data()['subject'] as String? ?? 'Other';
        stats[subject] = (stats[subject] ?? 0) + 1;
      }

      return stats;
    } catch (e) {
      Logger.error('Error getting creator category stats: $e');
      return {};
    }
  }

  /// Get reviews for a creator's items
  Future<List<ItemRating>> getCreatorReviews(String creatorId) async {
    try {
      // First get all item IDs for this creator
      final itemsQuery = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId)
          .get();

      final itemIds = itemsQuery.docs.map((doc) => doc.id).toList();

      if (itemIds.isEmpty) return [];

      // Get reviews for these items (batch if needed)
      final reviews = <ItemRating>[];

      // Firestore whereIn limit is 10, so batch
      for (var i = 0; i < itemIds.length; i += 10) {
        final batch = itemIds.skip(i).take(10).toList();
        final reviewsQuery = await _firestore
            .collection('item_ratings')
            .where('itemId', whereIn: batch)
            .orderBy('createdAt', descending: true)
            .limit(50)
            .get();

        reviews.addAll(
          reviewsQuery.docs.map((doc) => ItemRating.fromFirestore(doc)),
        );
      }

      // Sort by date and limit
      reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return reviews.take(100).toList();
    } catch (e) {
      Logger.error('Error getting creator reviews: $e');
      return [];
    }
  }

  /// Get followed creators' latest items
  Future<List<MarketplaceItem>> getFollowedCreatorsActivity(
      String userId) async {
    try {
      final followDocs = await _firestore
          .collection('creator_follows')
          .where('followerId', isEqualTo: userId)
          .get();

      final creatorIds = followDocs.docs
          .map((doc) => doc.data()['creatorId'] as String)
          .toList();

      if (creatorIds.isEmpty) return [];

      final items = await _firestore
          .collection('marketplace_items')
          .where('creatorId', whereIn: creatorIds)
          .where('status', isEqualTo: 'published')
          .orderBy('publishedAt', descending: true)
          .limit(20)
          .get();

      return items.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();
    } on FirebaseException {
      // Rethrow Firebase errors so UI can handle them
      rethrow;
    } catch (e) {
      Logger.error('Error loading followed creators activity: $e');
      return [];
    }
  }

  // ============================================================================
  // ENTERPRISE FEATURES - RECOMMENDATIONS
  // ============================================================================

  /// Get personalized recommendations
  Future<List<MarketplaceItem>> getRecommendations(String userId) async {
    try {
      Logger.info('Generating recommendations for user $userId');

      // Get user's purchase history
      final purchases = await _firestore
          .collection('marketplace_unlocks')
          .where('buyerId', isEqualTo: userId)
          .get();

      if (purchases.docs.isEmpty) {
        // New user - return popular items
        return getTrendingItems(limit: 10);
      }

      final purchasedItemIds =
          purchases.docs.map((doc) => doc.data()['itemId'] as String).toList();

      // Get subjects user is interested in
      final purchasedItems = await Future.wait(purchasedItemIds.map(
          (id) => _firestore.collection('marketplace_items').doc(id).get()));

      final subjects = purchasedItems
          .where((doc) => doc.exists)
          .map((doc) => MarketplaceItem.fromFirestore(doc).subject)
          .toSet()
          .toList();

      // Find similar items in same subjects
      if (subjects.isEmpty) {
        return getTrendingItems(limit: 10);
      }

      final recommendations = await _firestore
          .collection('marketplace_items')
          .where('status', isEqualTo: 'published')
          .where('subject', whereIn: subjects.take(10).toList())
          .orderBy('qualityScore', descending: true)
          .limit(20)
          .get();

      // Filter out already purchased items
      final items = recommendations.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .where((item) => !purchasedItemIds.contains(item.id))
          .toList();

      // Sort by a combination of quality and popularity
      items.sort((a, b) {
        final scoreA = a.qualityScore * 0.6 + (a.unlockCount / 100) * 0.4;
        final scoreB = b.qualityScore * 0.6 + (b.unlockCount / 100) * 0.4;
        return scoreB.compareTo(scoreA);
      });

      return items.take(10).toList();
    } on FirebaseException {
      // Rethrow Firebase errors so UI can handle them
      rethrow;
    } catch (e) {
      Logger.error('Error generating recommendations: $e');
      return getTrendingItems(limit: 10);
    }
  }

  /// Get similar items
  Future<List<MarketplaceItem>> getSimilarItems(String itemId,
      {int limit = 10}) async {
    try {
      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();
      if (!itemDoc.exists) return [];

      final item = MarketplaceItem.fromFirestore(itemDoc);

      // Find items with same subject, similar price, and high quality
      final similar = await _firestore
          .collection('marketplace_items')
          .where('status', isEqualTo: 'published')
          .where('subject', isEqualTo: item.subject)
          .where('type', isEqualTo: item.type.toString().split('.').last)
          .orderBy('qualityScore', descending: true)
          .limit(limit + 1)
          .get();

      return similar.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .where((i) => i.id != itemId) // Exclude the original item
          .take(limit)
          .toList();
    } catch (e) {
      Logger.error('Error finding similar items: $e');
      return [];
    }
  }

  // ============================================================================
  // ENTERPRISE FEATURES - COLLECTIONS
  // ============================================================================

  /// Create collection
  Future<String> createCollection({
    required String title,
    required String description,
    String? curatorId,
    String? curatorName,
    List<String> itemIds = const [],
    CollectionType type = CollectionType.userGenerated,
  }) async {
    try {
      Logger.info('Creating collection: $title');

      final collectionRef =
          await _firestore.collection('marketplace_collections').add(
                MarketplaceCollection(
                  id: '',
                  title: title,
                  description: description,
                  curatorId: curatorId,
                  curatorName: curatorName,
                  itemIds: itemIds,
                  type: type,
                  createdAt: DateTime.now(),
                ).toFirestore(),
              );

      _haptics.success();
      return collectionRef.id;
    } catch (e) {
      Logger.error('Error creating collection: $e');
      _haptics.error();
      rethrow;
    }
  }

  /// Get collection
  Future<MarketplaceCollection?> getCollection(String collectionId) async {
    try {
      final doc = await _firestore
          .collection('marketplace_collections')
          .doc(collectionId)
          .get();
      return doc.exists ? MarketplaceCollection.fromFirestore(doc) : null;
    } catch (e) {
      Logger.error('Error loading collection: $e');
      return null;
    }
  }

  /// Get all collections
  Future<List<MarketplaceCollection>> getCollections(
      {CollectionType? type}) async {
    try {
      var query = _firestore
          .collection('marketplace_collections')
          .where('isActive', isEqualTo: true);

      if (type != null) {
        query = query.where('type', isEqualTo: type.toString().split('.').last);
      }

      final snapshot = await query.orderBy('createdAt', descending: true).get();
      return snapshot.docs
          .map((doc) => MarketplaceCollection.fromFirestore(doc))
          .toList();
    } on FirebaseException {
      // Rethrow Firebase errors so UI can handle them
      rethrow;
    } catch (e) {
      Logger.error('Error loading collections: $e');
      return [];
    }
  }

  // ============================================================================
  // ENTERPRISE FEATURES - ADVANCED ANALYTICS
  // ============================================================================

  /// Get detailed creator analytics
  Future<Map<String, dynamic>> getCreatorAnalytics(String creatorId) async {
    try {
      Logger.info('Loading analytics for creator: $creatorId');

      // Get all creator items
      final itemsSnapshot = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: creatorId)
          .get();

      final items = itemsSnapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();

      // Calculate metrics
      final totalViews =
          items.fold<int>(0, (acc, item) => acc + item.viewCount);
      final totalUnlocks =
          items.fold<int>(0, (acc, item) => acc + item.unlockCount);
      final totalRevenue =
          items.fold<int>(0, (acc, item) => acc + item.totalRevenue);
      final avgRating = items.isNotEmpty
          ? items.fold<double>(0, (acc, item) => acc + item.avgRating) /
              items.length
          : 0.0;
      final totalWishlists =
          items.fold<int>(0, (acc, item) => acc + item.wishlistCount);
      final totalComments =
          items.fold<int>(0, (acc, item) => acc + item.commentCount);
      final conversionRate =
          totalViews > 0 ? (totalUnlocks / totalViews) * 100 : 0.0;

      // Get performance by item
      final itemPerformance = items
          .map((item) => {
                'id': item.id,
                'title': item.title,
                'views': item.viewCount,
                'unlocks': item.unlockCount,
                'revenue': item.totalRevenue,
                'rating': item.avgRating,
                'conversionRate': item.conversionRate,
              })
          .toList();

      // Sort by revenue
      itemPerformance
          .sort((a, b) => (b['revenue'] as int).compareTo(a['revenue'] as int));

      return {
        'totalItems': items.length,
        'publishedItems': items.where((i) => i.isPublished).length,
        'totalViews': totalViews,
        'totalUnlocks': totalUnlocks,
        'totalRevenue': totalRevenue,
        'creatorEarnings': (totalRevenue * 0.7).round(),
        'avgRating': avgRating,
        'totalWishlists': totalWishlists,
        'totalComments': totalComments,
        'conversionRate': conversionRate,
        'topItems': itemPerformance.take(5).toList(),
        'allItems': itemPerformance,
      };
    } catch (e) {
      Logger.error('Error loading creator analytics: $e');
      return {};
    }
  }

  /// Track item view (for analytics)
  Future<void> trackItemView(String itemId, {String? source}) async {
    try {
      await _firestore.collection('marketplace_items').doc(itemId).update({
        'viewCount': FieldValue.increment(1),
        if (source != null) 'clicksBySource.$source': FieldValue.increment(1),
      });

      // Update conversion rate
      final itemDoc =
          await _firestore.collection('marketplace_items').doc(itemId).get();
      if (itemDoc.exists) {
        final item = MarketplaceItem.fromFirestore(itemDoc);
        final newRate =
            item.viewCount > 0 ? (item.unlockCount / item.viewCount) : 0.0;
        await _firestore.collection('marketplace_items').doc(itemId).update({
          'conversionRate': newRate,
        });
      }
    } catch (e) {
      Logger.error('Error tracking view: $e');
    }
  }

  /// Check and notify revenue milestones
  /// Called after item purchase to see if creator reached a milestone
  Future<void> _checkRevenueMilestones(
      String creatorId, int newEarnings) async {
    try {
      // Get current total earnings
      final earnings = await getCreatorEarnings(creatorId);
      final totalEarnings = earnings['creatorEarnings'] as int? ?? 0;

      // Revenue milestones to check
      const milestones = [100, 500, 1000, 5000, 10000, 50000, 100000];

      // Check if we just crossed a milestone
      final previousEarnings = totalEarnings - newEarnings;

      for (final milestone in milestones) {
        if (previousEarnings < milestone && totalEarnings >= milestone) {
          // 🔔 Milestone reached!
          await NotificationIntegration.revenueMilestone(
            creatorId: creatorId,
            milestone: milestone,
          );
          Logger.info('Creator $creatorId reached $milestone LP milestone');
        }
      }
    } catch (e) {
      Logger.error('Error checking revenue milestones: $e');
    }
  }

  // ============================================================================
  // ⭐ A+ DECK SALES & REVIEWS SYSTEM
  // ============================================================================

  /// Submit a detailed review for a marketplace item
  Future<Map<String, dynamic>> submitReview({
    required String userId,
    required String itemId,
    required String itemType, // 'note' or 'deck'
    required int rating, // 1-5 stars
    required String title,
    required String reviewText,
    List<String>? pros,
    List<String>? cons,
    bool wouldRecommend = true,
  }) async {
    try {
      // Validate user has unlocked this item
      final hasAccess = await _verifyUserHasAccess(userId, itemId, itemType);
      if (!hasAccess) {
        return {
          'success': false,
          'error': 'You must purchase this item before reviewing',
        };
      }

      // Check if user already reviewed
      final existingReview = await _firestore
          .collection('marketplace_reviews')
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      final reviewerName = await _getCreatorName(userId);

      final reviewData = {
        'userId': userId,
        'reviewerName': reviewerName,
        'itemId': itemId,
        'itemType': itemType,
        'rating': rating.clamp(1, 5),
        'title': title,
        'reviewText': reviewText,
        'pros': pros ?? [],
        'cons': cons ?? [],
        'wouldRecommend': wouldRecommend,
        'helpfulCount': 0,
        'reportCount': 0,
        'isVerifiedPurchase': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (existingReview.docs.isNotEmpty) {
        // Update existing review
        await existingReview.docs.first.reference.update({
          ...reviewData,
          'isEdited': true,
        });
      } else {
        // Create new review
        await _firestore.collection('marketplace_reviews').add(reviewData);

        // Award LP for first review
        await _lpService.awardLP(
          userId: userId,
          amount: 10, // Small reward for reviewing
          type: LPTransactionType.reviewSubmitted,
          source: 'Submitted review',
          relatedItemId: itemId,
        );
      }

      // Recalculate item's average rating
      await _recalculateItemRating(itemId, itemType);

      // Notify creator
      final itemDoc = await _firestore
          .collection(
              itemType == 'deck' ? 'marketplace_decks' : 'marketplace_notes')
          .doc(itemId)
          .get();

      if (itemDoc.exists) {
        final data = itemDoc.data()!;
        await NotificationIntegration.itemRating(
          creatorId: data['creatorId'] as String,
          reviewerName: reviewerName,
          itemTitle: data['title'] as String,
          rating: rating.toDouble(),
          itemId: itemId,
        );
      }

      _haptics.success();
      Logger.info('Review submitted for $itemType: $itemId');

      return {'success': true, 'message': 'Review submitted successfully'};
    } catch (e) {
      Logger.error('Error submitting review: $e');
      return {'success': false, 'error': 'Failed to submit review: $e'};
    }
  }

  /// Get reviews for an item with pagination
  Future<List<Map<String, dynamic>>> getItemReviews({
    required String itemId,
    String sortBy = 'recent', // 'recent', 'helpful', 'highest', 'lowest'
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      Query query = _firestore
          .collection('marketplace_reviews')
          .where('itemId', isEqualTo: itemId);

      // Apply sorting
      switch (sortBy) {
        case 'helpful':
          query = query.orderBy('helpfulCount', descending: true);
          break;
        case 'highest':
          query = query.orderBy('rating', descending: true);
          break;
        case 'lowest':
          query = query.orderBy('rating', descending: false);
          break;
        case 'recent':
        default:
          query = query.orderBy('createdAt', descending: true);
      }

      query = query.limit(limit);
      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'userId': data['userId'],
          'reviewerName': data['reviewerName'],
          'rating': data['rating'],
          'title': data['title'],
          'reviewText': data['reviewText'],
          'pros': List<String>.from(data['pros'] ?? []),
          'cons': List<String>.from(data['cons'] ?? []),
          'wouldRecommend': data['wouldRecommend'] ?? true,
          'helpfulCount': data['helpfulCount'] ?? 0,
          'isVerifiedPurchase': data['isVerifiedPurchase'] ?? false,
          'createdAt': (data['createdAt'] as Timestamp?)?.toDate(),
          'isEdited': data['isEdited'] ?? false,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting reviews: $e');
      return [];
    }
  }

  /// Mark a review as helpful
  Future<void> markReviewHelpful({
    required String reviewId,
    required String userId,
  }) async {
    try {
      // Check if user already marked as helpful
      final existingVote = await _firestore
          .collection('review_votes')
          .where('reviewId', isEqualTo: reviewId)
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (existingVote.docs.isNotEmpty) {
        // Remove vote (toggle)
        await existingVote.docs.first.reference.delete();
        await _firestore
            .collection('marketplace_reviews')
            .doc(reviewId)
            .update({
          'helpfulCount': FieldValue.increment(-1),
        });
      } else {
        // Add vote
        await _firestore.collection('review_votes').add({
          'reviewId': reviewId,
          'userId': userId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        await _firestore
            .collection('marketplace_reviews')
            .doc(reviewId)
            .update({
          'helpfulCount': FieldValue.increment(1),
        });
      }
    } catch (e) {
      Logger.error('Error marking review helpful: $e');
    }
  }

  /// Get review statistics for an item
  Future<Map<String, dynamic>> getReviewStats(String itemId) async {
    try {
      final reviews = await _firestore
          .collection('marketplace_reviews')
          .where('itemId', isEqualTo: itemId)
          .get();

      if (reviews.docs.isEmpty) {
        return {
          'totalReviews': 0,
          'averageRating': 0.0,
          'ratingDistribution': {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
          'recommendationRate': 0.0,
        };
      }

      final ratingDistribution = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
      double totalRating = 0;
      int recommendCount = 0;

      for (final doc in reviews.docs) {
        final data = doc.data();
        final rating = (data['rating'] as num).toInt();
        ratingDistribution[rating] = (ratingDistribution[rating] ?? 0) + 1;
        totalRating += rating;
        if (data['wouldRecommend'] == true) recommendCount++;
      }

      return {
        'totalReviews': reviews.docs.length,
        'averageRating': totalRating / reviews.docs.length,
        'ratingDistribution': ratingDistribution,
        'recommendationRate': (recommendCount / reviews.docs.length) * 100,
      };
    } catch (e) {
      Logger.error('Error getting review stats: $e');
      return {};
    }
  }

  /// Get deck preview cards (before purchase)
  Future<List<Map<String, dynamic>>> getDeckPreviewCards(String deckId) async {
    try {
      final snapshot = await _firestore
          .collection('marketplace_decks')
          .doc(deckId)
          .collection('preview_cards')
          .limit(5)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'front': data['front'],
          'back': '••• Purchase to see answer •••', // Masked answer
          'type': data['type'] ?? 'basic',
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting deck preview: $e');
      return [];
    }
  }

  /// Get full deck cards (after purchase)
  Future<List<Flashcard>> getUnlockedDeckCards({
    required String userId,
    required String deckId,
  }) async {
    try {
      // Verify user has unlocked this deck
      final hasAccess = await _verifyUserHasAccess(userId, deckId, 'deck');
      if (!hasAccess) {
        Logger.warning('User $userId does not have access to deck $deckId');
        return [];
      }

      final snapshot = await _firestore
          .collection('marketplace_decks')
          .doc(deckId)
          .collection('cards')
          .get();

      return snapshot.docs.map((doc) {
        return Flashcard.fromMap({
          'id': doc.id,
          ...doc.data(),
        });
      }).toList();
    } catch (e) {
      Logger.error('Error getting unlocked deck cards: $e');
      return [];
    }
  }

  /// Verify user has access to an item
  Future<bool> _verifyUserHasAccess(
      String userId, String itemId, String itemType) async {
    try {
      final unlockDoc = await _firestore
          .collection('marketplace_unlocks')
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .limit(1)
          .get();

      return unlockDoc.docs.isNotEmpty;
    } catch (e) {
      Logger.error('Error verifying access: $e');
      return false;
    }
  }

  /// Recalculate item's rating from all reviews
  Future<void> _recalculateItemRating(String itemId, String itemType) async {
    try {
      final reviews = await _firestore
          .collection('marketplace_reviews')
          .where('itemId', isEqualTo: itemId)
          .get();

      if (reviews.docs.isEmpty) return;

      double totalRating = 0;
      for (final doc in reviews.docs) {
        totalRating += (doc.data()['rating'] as num).toDouble();
      }

      final averageRating = totalRating / reviews.docs.length;
      final collection =
          itemType == 'deck' ? 'marketplace_decks' : 'marketplace_notes';

      await _firestore.collection(collection).doc(itemId).update({
        'averageRating': averageRating,
        'totalRatings': reviews.docs.length,
      });
    } catch (e) {
      Logger.error('Error recalculating item rating: $e');
    }
  }

  /// Get bestselling decks
  Future<List<Map<String, dynamic>>> getBestsellingDecks({
    int limit = 20,
    String? subject,
  }) async {
    try {
      Query query = _firestore
          .collection('marketplace_decks')
          .where('status', isEqualTo: 'published')
          .orderBy('unlockCount', descending: true)
          .limit(limit);

      if (subject != null) {
        query = query.where('subject', isEqualTo: subject);
      }

      final snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'title': data['title'],
          'description': data['description'],
          'subject': data['subject'],
          'creatorName': data['creatorName'],
          'priceLP': data['priceLP'],
          'cardCount': data['cardCount'],
          'averageRating': data['averageRating'] ?? 0.0,
          'totalRatings': data['totalRatings'] ?? 0,
          'unlockCount': data['unlockCount'] ?? 0,
          'previewCards': data['previewCards'] ?? [],
        };
      }).toList();
    } catch (e) {
      Logger.error('Error getting bestselling decks: $e');
      return [];
    }
  }

  /// Search decks by query
  Future<List<Map<String, dynamic>>> searchDecks({
    required String query,
    String? subject,
    int? minCards,
    int? maxPrice,
    double? minRating,
    int limit = 20,
  }) async {
    try {
      Query baseQuery = _firestore
          .collection('marketplace_decks')
          .where('status', isEqualTo: 'published');

      // Apply filters
      if (subject != null) {
        baseQuery = baseQuery.where('subject', isEqualTo: subject);
      }
      if (minCards != null) {
        baseQuery =
            baseQuery.where('cardCount', isGreaterThanOrEqualTo: minCards);
      }
      if (maxPrice != null) {
        baseQuery = baseQuery.where('priceLP', isLessThanOrEqualTo: maxPrice);
      }
      if (minRating != null) {
        baseQuery =
            baseQuery.where('averageRating', isGreaterThanOrEqualTo: minRating);
      }

      final snapshot = await baseQuery.limit(limit).get();

      // Filter by query text in memory (Firestore doesn't support full-text search)
      final queryLower = query.toLowerCase();
      final results = snapshot.docs.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final title = (data['title'] as String? ?? '').toLowerCase();
        final description =
            (data['description'] as String? ?? '').toLowerCase();
        final tags = List<String>.from(data['tags'] ?? []);

        return title.contains(queryLower) ||
            description.contains(queryLower) ||
            tags.any((tag) => tag.toLowerCase().contains(queryLower));
      });

      return results.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      Logger.error('Error searching decks: $e');
      return [];
    }
  }

  // ============================================================================
  // END A+ DECK SALES & REVIEWS
  // ============================================================================
}
