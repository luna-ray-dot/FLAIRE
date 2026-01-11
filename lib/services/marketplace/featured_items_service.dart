import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';

/// Featured Items Service
///
/// Manages featured/promoted items in the marketplace with:
/// - Automatic rotation based on performance
/// - Manual curation by admins
/// - Paid promotion slots
/// - Category-specific featured sections
/// - Time-based featuring schedules
class FeaturedItemsService {
  factory FeaturedItemsService() => _instance;
  FeaturedItemsService._internal();
  static final FeaturedItemsService _instance =
      FeaturedItemsService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference get _featuredRef =>
      _firestore.collection('featured_items');
  CollectionReference get _itemsRef =>
      _firestore.collection('marketplace_items');
  CollectionReference get _promotionsRef =>
      _firestore.collection('paid_promotions');

  // Configuration
  static const int maxFeaturedItems = 10;
  static const int rotationIntervalHours = 24;
  static const int minItemAgeHours = 24; // Must be at least 24h old to feature
  static const double minRatingForAuto = 4.0;
  static const int minUnlocksForAuto = 5;

  // ============================================================================
  // FEATURED ITEMS MANAGEMENT
  // ============================================================================

  /// Get currently featured items
  Future<List<FeaturedItem>> getFeaturedItems({
    String? category,
    int limit = maxFeaturedItems,
  }) async {
    try {
      Query query = _featuredRef
          .where('isActive', isEqualTo: true)
          .where('expiresAt', isGreaterThan: Timestamp.now())
          .orderBy('expiresAt')
          .orderBy('priority', descending: true);

      if (category != null) {
        query = query.where('category', isEqualTo: category);
      }

      final snapshot = await query.limit(limit).get();

      final featuredItems = <FeaturedItem>[];
      for (final doc in snapshot.docs) {
        final featured = FeaturedItem.fromFirestore(doc);

        // Get full item details
        final itemDoc = await _itemsRef.doc(featured.itemId).get();
        if (itemDoc.exists) {
          final item = MarketplaceItem.fromFirestore(itemDoc);
          featuredItems.add(featured.copyWith(item: item));
        }
      }

      return featuredItems;
    } on FirebaseException {
      // Rethrow Firebase errors so UI can handle them
      rethrow;
    } catch (e) {
      Logger.error('Error getting featured items: $e');
      return [];
    }
  }

  /// Get featured items for homepage carousel
  Future<List<MarketplaceItem>> getHomepageFeatured({int limit = 5}) async {
    try {
      final featured = await getFeaturedItems(limit: limit);
      return featured.map((f) => f.item).whereType<MarketplaceItem>().toList();
    } on FirebaseException {
      // Rethrow Firebase errors so UI can handle them
      rethrow;
    } catch (e) {
      Logger.error('Error getting homepage featured: $e');
      return [];
    }
  }

  /// Manually feature an item (admin/curator)
  Future<bool> featureItem({
    required String itemId,
    required String curatorId,
    required FeaturedType type,
    int durationHours = 24,
    int priority = 1,
    String? reason,
  }) async {
    try {
      // Check if item exists
      final itemDoc = await _itemsRef.doc(itemId).get();
      if (!itemDoc.exists) {
        Logger.error('Item not found: $itemId');
        return false;
      }

      final itemData = itemDoc.data() as Map<String, dynamic>;

      // Remove any existing featuring for this item
      final existing =
          await _featuredRef.where('itemId', isEqualTo: itemId).get();
      for (final doc in existing.docs) {
        await doc.reference.delete();
      }

      // Create new featured entry
      await _featuredRef.add({
        'itemId': itemId,
        'type': type.name,
        'priority': priority,
        'curatorId': curatorId,
        'reason': reason,
        'category': itemData['subject'],
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(Duration(hours: durationHours)),
        ),
        'impressions': 0,
        'clicks': 0,
      });

      // Update item's featured status
      await _itemsRef.doc(itemId).update({
        'isFeatured': true,
        'featuredAt': FieldValue.serverTimestamp(),
        'featuredUntil': Timestamp.fromDate(
          DateTime.now().add(Duration(hours: durationHours)),
        ),
      });

      Logger.info('Featured item: $itemId by $curatorId');
      return true;
    } catch (e) {
      Logger.error('Error featuring item: $e');
      return false;
    }
  }

  /// Remove item from featured
  Future<bool> unfeatureItem(String itemId) async {
    try {
      final snapshot =
          await _featuredRef.where('itemId', isEqualTo: itemId).get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }

      await _itemsRef.doc(itemId).update({
        'isFeatured': false,
        'featuredAt': FieldValue.delete(),
        'featuredUntil': FieldValue.delete(),
      });

      Logger.info('Unfeatured item: $itemId');
      return true;
    } catch (e) {
      Logger.error('Error unfeaturing item: $e');
      return false;
    }
  }

  // ============================================================================
  // AUTOMATIC ROTATION
  // ============================================================================

  /// Run automatic featured items rotation
  /// Call this periodically (e.g., daily via cloud function)
  Future<RotationResult> runAutoRotation() async {
    try {
      // 1. Clean up expired featured items
      final expiredCount = await _cleanupExpired();

      // 2. Get current featured count
      final currentFeatured = await _featuredRef
          .where('isActive', isEqualTo: true)
          .where('expiresAt', isGreaterThan: Timestamp.now())
          .get();

      final spotsAvailable = maxFeaturedItems - currentFeatured.docs.length;

      if (spotsAvailable <= 0) {
        return RotationResult(
          expired: expiredCount,
          newlyFeatured: 0,
          message: 'No spots available for auto-featuring',
        );
      }

      // 3. Find candidates for auto-featuring
      final candidates = await _findAutoFeatureCandidates(spotsAvailable);

      // 4. Feature candidates
      int featuredCount = 0;
      for (final candidate in candidates) {
        final success = await featureItem(
          itemId: candidate.id,
          curatorId: 'system',
          type: FeaturedType.autoPromoted,
          durationHours: rotationIntervalHours,
          priority: _calculatePriority(candidate),
          reason: 'Auto-featured based on performance',
        );
        if (success) featuredCount++;
      }

      Logger.info(
          'Auto-rotation complete: expired=$expiredCount, new=$featuredCount');

      return RotationResult(
        expired: expiredCount,
        newlyFeatured: featuredCount,
        message: 'Successfully rotated featured items',
      );
    } catch (e) {
      Logger.error('Error in auto-rotation: $e');
      return RotationResult(
        expired: 0,
        newlyFeatured: 0,
        message: 'Error: $e',
      );
    }
  }

  /// Clean up expired featured items
  Future<int> _cleanupExpired() async {
    try {
      final expired = await _featuredRef
          .where('expiresAt', isLessThan: Timestamp.now())
          .get();

      for (final doc in expired.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        final itemId = data?['itemId'] as String?;
        await doc.reference.delete();

        if (itemId != null) {
          await _itemsRef.doc(itemId).update({
            'isFeatured': false,
          });
        }
      }

      return expired.docs.length;
    } catch (e) {
      Logger.error('Error cleaning up expired: $e');
      return 0;
    }
  }

  /// Find items eligible for auto-featuring based on performance
  Future<List<MarketplaceItem>> _findAutoFeatureCandidates(int count) async {
    try {
      final minAge = Timestamp.fromDate(
        DateTime.now().subtract(Duration(hours: minItemAgeHours)),
      );

      // Get high-performing items
      final snapshot = await _itemsRef
          .where('status', isEqualTo: 'approved')
          .where('isFeatured', isEqualTo: false)
          .where('avgRating', isGreaterThanOrEqualTo: minRatingForAuto)
          .where('unlockCount', isGreaterThanOrEqualTo: minUnlocksForAuto)
          .where('createdAt', isLessThan: minAge)
          .orderBy('createdAt')
          .orderBy('unlockCount', descending: true)
          .limit(count * 2) // Get more than needed for diversity
          .get();

      final items = snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();

      // Shuffle and take required count for variety
      items.shuffle(Random());
      return items.take(count).toList();
    } catch (e) {
      Logger.error('Error finding candidates: $e');
      return [];
    }
  }

  /// Calculate priority score for an item
  int _calculatePriority(MarketplaceItem item) {
    double score = 0;

    // Rating component (max 40 points)
    score += item.avgRating * 8;

    // Unlock count component (max 30 points)
    score += min(item.unlockCount.toDouble(), 30);

    // Recent activity bonus (max 20 points)
    final daysSinceCreation =
        DateTime.now().difference(item.publishedAt).inDays;
    if (daysSinceCreation < 7) {
      score += 20;
    } else if (daysSinceCreation < 14) {
      score += 10;
    }

    // Creator reputation bonus (would need creator stats)
    // For now, add a small random factor for variety
    score += Random().nextDouble() * 10;

    return score.round().clamp(1, 100);
  }

  // ============================================================================
  // PAID PROMOTIONS
  // ============================================================================

  /// Request a paid promotion slot
  Future<PromotionRequest?> requestPaidPromotion({
    required String itemId,
    required String creatorId,
    required int durationDays,
    required int lpBid, // LP amount willing to pay
  }) async {
    try {
      // Check if item exists and belongs to creator
      final itemDoc = await _itemsRef.doc(itemId).get();
      if (!itemDoc.exists) return null;

      final itemData = itemDoc.data() as Map<String, dynamic>;
      if (itemData['creatorId'] != creatorId) return null;

      // Create promotion request
      final request = PromotionRequest(
        id: '',
        itemId: itemId,
        creatorId: creatorId,
        durationDays: durationDays,
        lpBid: lpBid,
        status: PromotionStatus.pending,
        createdAt: DateTime.now(),
      );

      final docRef = await _promotionsRef.add(request.toFirestore());

      Logger.info('Paid promotion requested: $itemId');
      return request.copyWith(id: docRef.id);
    } catch (e) {
      Logger.error('Error requesting promotion: $e');
      return null;
    }
  }

  /// Approve a paid promotion (admin)
  Future<bool> approvePaidPromotion(String requestId) async {
    try {
      final requestDoc = await _promotionsRef.doc(requestId).get();
      if (!requestDoc.exists) return false;

      final data = requestDoc.data() as Map<String, dynamic>;
      final itemId = data['itemId'] as String;
      final durationDays = data['durationDays'] as int;
      // creatorId and lpBid will be used when LP economy service is integrated
      // final creatorId = data['creatorId'] as String;
      // final lpBid = data['lpBid'] as int;
      // await _lpService.debitLP(creatorId, lpBid, 'Paid promotion');

      // Feature the item
      await featureItem(
        itemId: itemId,
        curatorId: 'system',
        type: FeaturedType.paidPromotion,
        durationHours: durationDays * 24,
        priority: 10, // High priority for paid
        reason: 'Paid promotion',
      );

      // Update request status
      await _promotionsRef.doc(requestId).update({
        'status': 'approved',
        'approvedAt': FieldValue.serverTimestamp(),
        'startedAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(Duration(days: durationDays)),
        ),
      });

      Logger.info('Approved paid promotion: $requestId');
      return true;
    } catch (e) {
      Logger.error('Error approving promotion: $e');
      return false;
    }
  }

  // ============================================================================
  // ANALYTICS
  // ============================================================================

  /// Track impression when featured item is shown
  Future<void> trackImpression(String itemId) async {
    try {
      final snapshot = await _featuredRef
          .where('itemId', isEqualTo: itemId)
          .where('isActive', isEqualTo: true)
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.update({
          'impressions': FieldValue.increment(1),
        });
      }
    } catch (e) {
      Logger.error('Error tracking impression: $e');
    }
  }

  /// Track click when featured item is tapped
  Future<void> trackClick(String itemId) async {
    try {
      final snapshot = await _featuredRef
          .where('itemId', isEqualTo: itemId)
          .where('isActive', isEqualTo: true)
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.update({
          'clicks': FieldValue.increment(1),
        });
      }
    } catch (e) {
      Logger.error('Error tracking click: $e');
    }
  }

  /// Get featured item analytics
  Future<FeaturedAnalytics> getAnalytics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      Query query = _featuredRef;

      if (startDate != null) {
        query = query.where('createdAt',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
      }
      if (endDate != null) {
        query = query.where('createdAt',
            isLessThanOrEqualTo: Timestamp.fromDate(endDate));
      }

      final snapshot = await query.get();

      int totalImpressions = 0;
      int totalClicks = 0;
      final typeBreakdown = <FeaturedType, int>{};

      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalImpressions += (data['impressions'] as int?) ?? 0;
        totalClicks += (data['clicks'] as int?) ?? 0;

        final type = FeaturedType.values.firstWhere(
          (t) => t.name == data['type'],
          orElse: () => FeaturedType.curatorPick,
        );
        typeBreakdown[type] = (typeBreakdown[type] ?? 0) + 1;
      }

      return FeaturedAnalytics(
        totalFeatured: snapshot.docs.length,
        totalImpressions: totalImpressions,
        totalClicks: totalClicks,
        ctr: totalImpressions > 0 ? totalClicks / totalImpressions : 0,
        typeBreakdown: typeBreakdown,
      );
    } catch (e) {
      Logger.error('Error getting analytics: $e');
      return FeaturedAnalytics(
        totalFeatured: 0,
        totalImpressions: 0,
        totalClicks: 0,
        ctr: 0,
        typeBreakdown: {},
      );
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Types of featuring
enum FeaturedType {
  curatorPick, // Manually selected by admin
  autoPromoted, // Auto-selected based on performance
  paidPromotion, // Creator paid for featuring
  newRelease, // New high-quality release
  trending, // Currently trending
}

/// Promotion status
enum PromotionStatus {
  pending,
  approved,
  rejected,
  expired,
}

/// Featured item entry
class FeaturedItem {
  final String id;
  final String itemId;
  final FeaturedType type;
  final int priority;
  final String? curatorId;
  final String? reason;
  final String? category;
  final bool isActive;
  final DateTime createdAt;
  final DateTime expiresAt;
  final int impressions;
  final int clicks;
  final MarketplaceItem? item;

  FeaturedItem({
    required this.id,
    required this.itemId,
    required this.type,
    required this.priority,
    this.curatorId,
    this.reason,
    this.category,
    required this.isActive,
    required this.createdAt,
    required this.expiresAt,
    required this.impressions,
    required this.clicks,
    this.item,
  });

  FeaturedItem copyWith({MarketplaceItem? item}) {
    return FeaturedItem(
      id: id,
      itemId: itemId,
      type: type,
      priority: priority,
      curatorId: curatorId,
      reason: reason,
      category: category,
      isActive: isActive,
      createdAt: createdAt,
      expiresAt: expiresAt,
      impressions: impressions,
      clicks: clicks,
      item: item ?? this.item,
    );
  }

  factory FeaturedItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FeaturedItem(
      id: doc.id,
      itemId: data['itemId'] ?? '',
      type: FeaturedType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => FeaturedType.curatorPick,
      ),
      priority: data['priority'] ?? 1,
      curatorId: data['curatorId'],
      reason: data['reason'],
      category: data['category'],
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      expiresAt: (data['expiresAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      impressions: data['impressions'] ?? 0,
      clicks: data['clicks'] ?? 0,
    );
  }

  double get ctr => impressions > 0 ? clicks / impressions : 0;
}

/// Paid promotion request
class PromotionRequest {
  final String id;
  final String itemId;
  final String creatorId;
  final int durationDays;
  final int lpBid;
  final PromotionStatus status;
  final DateTime createdAt;
  final DateTime? approvedAt;
  final DateTime? expiresAt;

  PromotionRequest({
    required this.id,
    required this.itemId,
    required this.creatorId,
    required this.durationDays,
    required this.lpBid,
    required this.status,
    required this.createdAt,
    this.approvedAt,
    this.expiresAt,
  });

  PromotionRequest copyWith({String? id}) {
    return PromotionRequest(
      id: id ?? this.id,
      itemId: itemId,
      creatorId: creatorId,
      durationDays: durationDays,
      lpBid: lpBid,
      status: status,
      createdAt: createdAt,
      approvedAt: approvedAt,
      expiresAt: expiresAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'itemId': itemId,
      'creatorId': creatorId,
      'durationDays': durationDays,
      'lpBid': lpBid,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt!) : null,
    };
  }
}

/// Auto-rotation result
class RotationResult {
  final int expired;
  final int newlyFeatured;
  final String message;

  RotationResult({
    required this.expired,
    required this.newlyFeatured,
    required this.message,
  });
}

/// Featured items analytics
class FeaturedAnalytics {
  final int totalFeatured;
  final int totalImpressions;
  final int totalClicks;
  final double ctr;
  final Map<FeaturedType, int> typeBreakdown;

  FeaturedAnalytics({
    required this.totalFeatured,
    required this.totalImpressions,
    required this.totalClicks,
    required this.ctr,
    required this.typeBreakdown,
  });
}
