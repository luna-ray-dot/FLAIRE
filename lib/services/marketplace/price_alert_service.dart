import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/notification_integration.dart';
import 'dart:async';

/// Types of price alerts
enum PriceAlertType {
  priceDropAny, // Alert on any price drop
  priceDropPercent, // Alert when price drops by X%
  priceTarget, // Alert when price reaches target
}

/// Model for price alerts
class PriceAlert {
  final String id;
  final String userId;
  final String itemId;
  final String itemType; // 'item' or 'bundle'
  final String itemTitle;
  final String itemImageUrl;
  final String sellerId;
  final int originalPrice;
  final int? targetPrice;
  final double? dropPercentage;
  final PriceAlertType alertType;
  final bool isActive;
  final bool triggered;
  final DateTime createdAt;
  final DateTime? triggeredAt;
  final int? triggeredPrice;

  PriceAlert({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.itemType,
    required this.itemTitle,
    required this.itemImageUrl,
    required this.sellerId,
    required this.originalPrice,
    this.targetPrice,
    this.dropPercentage,
    required this.alertType,
    this.isActive = true,
    this.triggered = false,
    required this.createdAt,
    this.triggeredAt,
    this.triggeredPrice,
  });

  /// Check if current price triggers the alert
  bool shouldTrigger(int currentPrice) {
    if (!isActive || triggered) return false;

    switch (alertType) {
      case PriceAlertType.priceDropAny:
        return currentPrice < originalPrice;
      case PriceAlertType.priceDropPercent:
        if (dropPercentage == null) return false;
        final dropAmount = originalPrice - currentPrice;
        final actualDropPercent = (dropAmount / originalPrice) * 100;
        return actualDropPercent >= dropPercentage!;
      case PriceAlertType.priceTarget:
        if (targetPrice == null) return false;
        return currentPrice <= targetPrice!;
    }
  }

  /// Get price drop percentage from original
  double getPriceDropPercent(int currentPrice) {
    if (currentPrice >= originalPrice) return 0;
    return ((originalPrice - currentPrice) / originalPrice) * 100;
  }

  /// Create from Firestore document
  factory PriceAlert.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PriceAlert(
      id: doc.id,
      userId: data['userId'] ?? '',
      itemId: data['itemId'] ?? '',
      itemType: data['itemType'] ?? 'item',
      itemTitle: data['itemTitle'] ?? '',
      itemImageUrl: data['itemImageUrl'] ?? '',
      sellerId: data['sellerId'] ?? '',
      originalPrice: data['originalPrice'] ?? 0,
      targetPrice: data['targetPrice'],
      dropPercentage: data['dropPercentage']?.toDouble(),
      alertType: PriceAlertType.values.firstWhere(
        (t) => t.name == data['alertType'],
        orElse: () => PriceAlertType.priceDropAny,
      ),
      isActive: data['isActive'] ?? true,
      triggered: data['triggered'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      triggeredAt: data['triggeredAt'] != null
          ? (data['triggeredAt'] as Timestamp).toDate()
          : null,
      triggeredPrice: data['triggeredPrice'],
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'itemId': itemId,
      'itemType': itemType,
      'itemTitle': itemTitle,
      'itemImageUrl': itemImageUrl,
      'sellerId': sellerId,
      'originalPrice': originalPrice,
      'targetPrice': targetPrice,
      'dropPercentage': dropPercentage,
      'alertType': alertType.name,
      'isActive': isActive,
      'triggered': triggered,
      'createdAt': Timestamp.fromDate(createdAt),
      'triggeredAt':
          triggeredAt != null ? Timestamp.fromDate(triggeredAt!) : null,
      'triggeredPrice': triggeredPrice,
    };
  }

  /// Create a copy with modified fields
  PriceAlert copyWith({
    String? id,
    String? userId,
    String? itemId,
    String? itemType,
    String? itemTitle,
    String? itemImageUrl,
    String? sellerId,
    int? originalPrice,
    int? targetPrice,
    double? dropPercentage,
    PriceAlertType? alertType,
    bool? isActive,
    bool? triggered,
    DateTime? createdAt,
    DateTime? triggeredAt,
    int? triggeredPrice,
  }) {
    return PriceAlert(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      itemId: itemId ?? this.itemId,
      itemType: itemType ?? this.itemType,
      itemTitle: itemTitle ?? this.itemTitle,
      itemImageUrl: itemImageUrl ?? this.itemImageUrl,
      sellerId: sellerId ?? this.sellerId,
      originalPrice: originalPrice ?? this.originalPrice,
      targetPrice: targetPrice ?? this.targetPrice,
      dropPercentage: dropPercentage ?? this.dropPercentage,
      alertType: alertType ?? this.alertType,
      isActive: isActive ?? this.isActive,
      triggered: triggered ?? this.triggered,
      createdAt: createdAt ?? this.createdAt,
      triggeredAt: triggeredAt ?? this.triggeredAt,
      triggeredPrice: triggeredPrice ?? this.triggeredPrice,
    );
  }
}

/// Model for wishlist items
class WishlistItem {
  final String id;
  final String userId;
  final String itemId;
  final String itemType;
  final String itemTitle;
  final String itemDescription;
  final String itemImageUrl;
  final String sellerId;
  final String sellerName;
  final int priceAtAdd;
  final int currentPrice;
  final DateTime addedAt;
  final bool hasAlert;
  final String? alertId;

  WishlistItem({
    required this.id,
    required this.userId,
    required this.itemId,
    required this.itemType,
    required this.itemTitle,
    required this.itemDescription,
    required this.itemImageUrl,
    required this.sellerId,
    required this.sellerName,
    required this.priceAtAdd,
    required this.currentPrice,
    required this.addedAt,
    this.hasAlert = false,
    this.alertId,
  });

  /// Check if price has dropped since adding
  bool get hasPriceDropped => currentPrice < priceAtAdd;

  /// Get price drop percentage
  double get priceDropPercent {
    if (currentPrice >= priceAtAdd) return 0;
    return ((priceAtAdd - currentPrice) / priceAtAdd) * 100;
  }

  /// Get savings amount
  int get savings => priceAtAdd > currentPrice ? priceAtAdd - currentPrice : 0;

  /// Create from Firestore document
  factory WishlistItem.fromFirestore(DocumentSnapshot doc, {int? livePrice}) {
    final data = doc.data() as Map<String, dynamic>;
    return WishlistItem(
      id: doc.id,
      userId: data['userId'] ?? '',
      itemId: data['itemId'] ?? '',
      itemType: data['itemType'] ?? 'item',
      itemTitle: data['itemTitle'] ?? '',
      itemDescription: data['itemDescription'] ?? '',
      itemImageUrl: data['itemImageUrl'] ?? '',
      sellerId: data['sellerId'] ?? '',
      sellerName: data['sellerName'] ?? '',
      priceAtAdd: data['priceAtAdd'] ?? 0,
      currentPrice:
          livePrice ?? data['currentPrice'] ?? data['priceAtAdd'] ?? 0,
      addedAt: (data['addedAt'] as Timestamp).toDate(),
      hasAlert: data['hasAlert'] ?? false,
      alertId: data['alertId'],
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'itemId': itemId,
      'itemType': itemType,
      'itemTitle': itemTitle,
      'itemDescription': itemDescription,
      'itemImageUrl': itemImageUrl,
      'sellerId': sellerId,
      'sellerName': sellerName,
      'priceAtAdd': priceAtAdd,
      'currentPrice': currentPrice,
      'addedAt': Timestamp.fromDate(addedAt),
      'hasAlert': hasAlert,
      'alertId': alertId,
    };
  }

  /// Create a copy with modified fields
  WishlistItem copyWith({
    String? id,
    String? userId,
    String? itemId,
    String? itemType,
    String? itemTitle,
    String? itemDescription,
    String? itemImageUrl,
    String? sellerId,
    String? sellerName,
    int? priceAtAdd,
    int? currentPrice,
    DateTime? addedAt,
    bool? hasAlert,
    String? alertId,
  }) {
    return WishlistItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      itemId: itemId ?? this.itemId,
      itemType: itemType ?? this.itemType,
      itemTitle: itemTitle ?? this.itemTitle,
      itemDescription: itemDescription ?? this.itemDescription,
      itemImageUrl: itemImageUrl ?? this.itemImageUrl,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      priceAtAdd: priceAtAdd ?? this.priceAtAdd,
      currentPrice: currentPrice ?? this.currentPrice,
      addedAt: addedAt ?? this.addedAt,
      hasAlert: hasAlert ?? this.hasAlert,
      alertId: alertId ?? this.alertId,
    );
  }
}

/// Service for managing price alerts and wishlist
///
/// Features:
/// - Wishlist management
/// - Price drop alerts (any drop, percentage, target price)
/// - Real-time price monitoring
/// - Push notification integration
class PriceAlertService {
  final FirebaseFirestore _firestore;

  // Firestore collection references
  CollectionReference get _alertsRef => _firestore.collection('price_alerts');
  CollectionReference get _wishlistRef => _firestore.collection('wishlists');
  CollectionReference get _marketplaceItemsRef =>
      _firestore.collection('marketplace_items');
  CollectionReference get _bundlesRef =>
      _firestore.collection('marketplace_bundles');

  PriceAlertService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  // ========================================
  // Wishlist Management
  // ========================================

  /// Add item to wishlist
  Future<WishlistItem?> addToWishlist({
    required String userId,
    required String itemId,
    String itemType = 'item',
  }) async {
    try {
      // Check if already in wishlist
      final existingQuery = await _wishlistRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        return WishlistItem.fromFirestore(existingQuery.docs.first);
      }

      // Get item details
      String itemTitle;
      String itemDescription;
      String itemImageUrl;
      String sellerId;
      String sellerName;
      int price;

      if (itemType == 'bundle') {
        final bundleDoc = await _bundlesRef.doc(itemId).get();
        if (!bundleDoc.exists) return null;

        final bundleData = bundleDoc.data() as Map<String, dynamic>;
        itemTitle = bundleData['title'] ?? 'Unknown Bundle';
        itemDescription = bundleData['description'] ?? '';
        itemImageUrl = bundleData['coverImageUrl'] ?? '';
        sellerId = bundleData['curatorId'] ?? '';
        sellerName = bundleData['curatorName'] ?? 'Unknown';
        price = bundleData['bundlePrice'] ?? 0;
      } else {
        final itemDoc = await _marketplaceItemsRef.doc(itemId).get();
        if (!itemDoc.exists) return null;

        final itemData = itemDoc.data() as Map<String, dynamic>;
        itemTitle = itemData['title'] ?? 'Unknown Item';
        itemDescription = itemData['description'] ?? '';
        itemImageUrl = itemData['imageUrl'] ?? itemData['thumbnailUrl'] ?? '';
        sellerId = itemData['sellerId'] ?? '';
        sellerName = itemData['sellerName'] ?? 'Unknown';
        price = itemData['price'] ?? 0;
      }

      final wishlistRef = _wishlistRef.doc();
      final wishlistItem = WishlistItem(
        id: wishlistRef.id,
        userId: userId,
        itemId: itemId,
        itemType: itemType,
        itemTitle: itemTitle,
        itemDescription: itemDescription,
        itemImageUrl: itemImageUrl,
        sellerId: sellerId,
        sellerName: sellerName,
        priceAtAdd: price,
        currentPrice: price,
        addedAt: DateTime.now(),
      );

      await wishlistRef.set(wishlistItem.toFirestore());
      return wishlistItem;
    } catch (e) {
      return null;
    }
  }

  /// Remove item from wishlist
  Future<bool> removeFromWishlist({
    required String userId,
    required String itemId,
  }) async {
    try {
      final query = await _wishlistRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .get();

      for (var doc in query.docs) {
        // Also delete any associated alerts
        final wishlistData = doc.data() as Map<String, dynamic>;
        if (wishlistData['alertId'] != null) {
          await _alertsRef.doc(wishlistData['alertId']).delete();
        }
        await doc.reference.delete();
      }

      return true;
    } catch (e) {
      return false;
    }
  }

  /// Check if item is in wishlist
  Future<bool> isInWishlist({
    required String userId,
    required String itemId,
  }) async {
    try {
      final query = await _wishlistRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .get();

      return query.docs.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Get user's wishlist
  Future<List<WishlistItem>> getWishlist(String userId) async {
    try {
      final snapshot = await _wishlistRef
          .where('userId', isEqualTo: userId)
          .orderBy('addedAt', descending: true)
          .get();

      List<WishlistItem> items = [];

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final itemId = data['itemId'] as String;
        final itemType = data['itemType'] as String;

        // Get current price
        int? currentPrice;
        if (itemType == 'bundle') {
          final bundleDoc = await _bundlesRef.doc(itemId).get();
          if (bundleDoc.exists) {
            final bundleData = bundleDoc.data() as Map<String, dynamic>;
            currentPrice = bundleData['bundlePrice'] as int?;
          }
        } else {
          final itemDoc = await _marketplaceItemsRef.doc(itemId).get();
          if (itemDoc.exists) {
            final itemData = itemDoc.data() as Map<String, dynamic>;
            currentPrice = itemData['price'] as int?;
          }
        }

        items.add(WishlistItem.fromFirestore(doc, livePrice: currentPrice));
      }

      return items;
    } catch (e) {
      return [];
    }
  }

  /// Stream user's wishlist
  Stream<List<WishlistItem>> streamWishlist(String userId) {
    return _wishlistRef
        .where('userId', isEqualTo: userId)
        .orderBy('addedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WishlistItem.fromFirestore(doc))
            .toList());
  }

  /// Get wishlist count
  Future<int> getWishlistCount(String userId) async {
    try {
      final snapshot =
          await _wishlistRef.where('userId', isEqualTo: userId).count().get();

      return snapshot.count ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // ========================================
  // Price Alert Management
  // ========================================

  /// Create a price alert
  Future<PriceAlert?> createPriceAlert({
    required String userId,
    required String itemId,
    required PriceAlertType alertType,
    String itemType = 'item',
    int? targetPrice,
    double? dropPercentage,
  }) async {
    try {
      // Check if alert already exists
      final existingQuery = await _alertsRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .where('isActive', isEqualTo: true)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        // Update existing alert
        final existingAlert =
            PriceAlert.fromFirestore(existingQuery.docs.first);
        await _alertsRef.doc(existingAlert.id).update({
          'alertType': alertType.name,
          'targetPrice': targetPrice,
          'dropPercentage': dropPercentage,
        });
        return existingAlert.copyWith(
          alertType: alertType,
          targetPrice: targetPrice,
          dropPercentage: dropPercentage,
        );
      }

      // Get item details
      String itemTitle;
      String itemImageUrl;
      String sellerId;
      int originalPrice;

      if (itemType == 'bundle') {
        final bundleDoc = await _bundlesRef.doc(itemId).get();
        if (!bundleDoc.exists) return null;

        final bundleData = bundleDoc.data() as Map<String, dynamic>;
        itemTitle = bundleData['title'] ?? 'Unknown Bundle';
        itemImageUrl = bundleData['coverImageUrl'] ?? '';
        sellerId = bundleData['curatorId'] ?? '';
        originalPrice = bundleData['bundlePrice'] ?? 0;
      } else {
        final itemDoc = await _marketplaceItemsRef.doc(itemId).get();
        if (!itemDoc.exists) return null;

        final itemData = itemDoc.data() as Map<String, dynamic>;
        itemTitle = itemData['title'] ?? 'Unknown Item';
        itemImageUrl = itemData['imageUrl'] ?? itemData['thumbnailUrl'] ?? '';
        sellerId = itemData['sellerId'] ?? '';
        originalPrice = itemData['price'] ?? 0;
      }

      final alertRef = _alertsRef.doc();
      final alert = PriceAlert(
        id: alertRef.id,
        userId: userId,
        itemId: itemId,
        itemType: itemType,
        itemTitle: itemTitle,
        itemImageUrl: itemImageUrl,
        sellerId: sellerId,
        originalPrice: originalPrice,
        targetPrice: targetPrice,
        dropPercentage: dropPercentage,
        alertType: alertType,
        createdAt: DateTime.now(),
      );

      await alertRef.set(alert.toFirestore());

      // Update wishlist item if exists
      final wishlistQuery = await _wishlistRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .get();

      if (wishlistQuery.docs.isNotEmpty) {
        await wishlistQuery.docs.first.reference.update({
          'hasAlert': true,
          'alertId': alertRef.id,
        });
      }

      return alert;
    } catch (e) {
      return null;
    }
  }

  /// Delete a price alert
  Future<bool> deletePriceAlert(String alertId) async {
    try {
      final alertDoc = await _alertsRef.doc(alertId).get();
      if (!alertDoc.exists) return false;

      final alert = PriceAlert.fromFirestore(alertDoc);

      // Update wishlist item
      final wishlistQuery = await _wishlistRef
          .where('userId', isEqualTo: alert.userId)
          .where('itemId', isEqualTo: alert.itemId)
          .get();

      if (wishlistQuery.docs.isNotEmpty) {
        await wishlistQuery.docs.first.reference.update({
          'hasAlert': false,
          'alertId': null,
        });
      }

      await _alertsRef.doc(alertId).delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Deactivate a price alert
  Future<bool> deactivatePriceAlert(String alertId) async {
    try {
      await _alertsRef.doc(alertId).update({'isActive': false});
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get user's active price alerts
  Future<List<PriceAlert>> getUserAlerts(String userId) async {
    try {
      final snapshot = await _alertsRef
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => PriceAlert.fromFirestore(doc)).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get user's triggered alerts
  Future<List<PriceAlert>> getTriggeredAlerts(String userId) async {
    try {
      final snapshot = await _alertsRef
          .where('userId', isEqualTo: userId)
          .where('triggered', isEqualTo: true)
          .orderBy('triggeredAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => PriceAlert.fromFirestore(doc)).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get alert for specific item
  Future<PriceAlert?> getAlertForItem({
    required String userId,
    required String itemId,
  }) async {
    try {
      final snapshot = await _alertsRef
          .where('userId', isEqualTo: userId)
          .where('itemId', isEqualTo: itemId)
          .where('isActive', isEqualTo: true)
          .get();

      if (snapshot.docs.isEmpty) return null;
      return PriceAlert.fromFirestore(snapshot.docs.first);
    } catch (e) {
      return null;
    }
  }

  // ========================================
  // Price Change Detection & Notification
  // ========================================

  /// Check and process price changes for an item
  /// Called when item price is updated
  Future<void> checkPriceChangeAlerts({
    required String itemId,
    required int newPrice,
    String itemType = 'item',
  }) async {
    try {
      // Get all active alerts for this item
      final alertsSnapshot = await _alertsRef
          .where('itemId', isEqualTo: itemId)
          .where('isActive', isEqualTo: true)
          .where('triggered', isEqualTo: false)
          .get();

      for (var doc in alertsSnapshot.docs) {
        final alert = PriceAlert.fromFirestore(doc);

        if (alert.shouldTrigger(newPrice)) {
          // Trigger the alert
          await _triggerAlert(alert, newPrice);
        }
      }
    } catch (e) {
      // Silent fail - don't break price update flow
    }
  }

  /// Trigger a price alert
  Future<void> _triggerAlert(PriceAlert alert, int newPrice) async {
    try {
      // Update alert status
      await _alertsRef.doc(alert.id).update({
        'triggered': true,
        'triggeredAt': FieldValue.serverTimestamp(),
        'triggeredPrice': newPrice,
        'isActive': false,
      });

      // Calculate price drop
      final dropPercent = alert.getPriceDropPercent(newPrice);
      final savings = alert.originalPrice - newPrice;

      // Send notification using existing static method
      await NotificationIntegration.itemVersionUpdate(
        userId: alert.userId,
        itemTitle: alert.itemTitle,
        newVersion: newPrice, // Using version field to show new price
        changelog:
            '💰 Price dropped ${dropPercent.toStringAsFixed(0)}%! Save $savings LP!',
        itemId: alert.itemId,
      );
    } catch (e) {
      // Silent fail
    }
  }

  /// Batch check all alerts (for scheduled job)
  Future<void> batchCheckAllAlerts() async {
    try {
      // Get all active alerts
      final alertsSnapshot = await _alertsRef
          .where('isActive', isEqualTo: true)
          .where('triggered', isEqualTo: false)
          .get();

      for (var doc in alertsSnapshot.docs) {
        final alert = PriceAlert.fromFirestore(doc);

        // Get current price
        int? currentPrice;
        if (alert.itemType == 'bundle') {
          final bundleDoc = await _bundlesRef.doc(alert.itemId).get();
          if (bundleDoc.exists) {
            final data = bundleDoc.data() as Map<String, dynamic>;
            currentPrice = data['bundlePrice'] as int?;
          }
        } else {
          final itemDoc = await _marketplaceItemsRef.doc(alert.itemId).get();
          if (itemDoc.exists) {
            final data = itemDoc.data() as Map<String, dynamic>;
            currentPrice = data['price'] as int?;
          }
        }

        if (currentPrice != null && alert.shouldTrigger(currentPrice)) {
          await _triggerAlert(alert, currentPrice);
        }
      }
    } catch (e) {
      // Silent fail
    }
  }

  // ========================================
  // Wishlist with Price Drops
  // ========================================

  /// Get wishlist items with price drops
  Future<List<WishlistItem>> getWishlistWithPriceDrops(String userId) async {
    try {
      final wishlist = await getWishlist(userId);
      return wishlist.where((item) => item.hasPriceDropped).toList();
    } catch (e) {
      return [];
    }
  }

  /// Get total potential savings from wishlist price drops
  Future<int> getWishlistSavings(String userId) async {
    try {
      final droppedItems = await getWishlistWithPriceDrops(userId);
      return droppedItems.fold<int>(0, (total, item) => total + item.savings);
    } catch (e) {
      return 0;
    }
  }

  // ========================================
  // Statistics
  // ========================================

  /// Get user's alert statistics
  Future<Map<String, dynamic>> getAlertStats(String userId) async {
    try {
      final activeAlerts = await getUserAlerts(userId);
      final triggeredAlerts = await getTriggeredAlerts(userId);
      final wishlist = await getWishlist(userId);
      final priceDrops =
          wishlist.where((item) => item.hasPriceDropped).toList();

      int totalSavings = 0;
      for (var alert in triggeredAlerts) {
        if (alert.triggeredPrice != null) {
          totalSavings += alert.originalPrice - alert.triggeredPrice!;
        }
      }

      return {
        'activeAlerts': activeAlerts.length,
        'triggeredAlerts': triggeredAlerts.length,
        'wishlistCount': wishlist.length,
        'priceDropCount': priceDrops.length,
        'totalSavings': totalSavings,
      };
    } catch (e) {
      return {
        'activeAlerts': 0,
        'triggeredAlerts': 0,
        'wishlistCount': 0,
        'priceDropCount': 0,
        'totalSavings': 0,
      };
    }
  }

  /// Get item's watchlist count (how many users watching)
  Future<int> getItemWatchlistCount(String itemId) async {
    try {
      final snapshot =
          await _wishlistRef.where('itemId', isEqualTo: itemId).count().get();

      return snapshot.count ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // ========================================
  // Helper Methods
  // ========================================

  /// Get alert type description
  String getAlertTypeDescription(PriceAlertType type,
      {double? percent, int? target}) {
    switch (type) {
      case PriceAlertType.priceDropAny:
        return 'Alert on any price drop';
      case PriceAlertType.priceDropPercent:
        return 'Alert when price drops ${percent?.toStringAsFixed(0) ?? ''}% or more';
      case PriceAlertType.priceTarget:
        return 'Alert when price reaches ${target ?? 0} LP or less';
    }
  }
}
