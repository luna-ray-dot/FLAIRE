import 'package:cloud_firestore/cloud_firestore.dart';

/// Bundle Discount Type
/// Different strategies for bundle pricing
enum BundleType {
  fixedDiscount, // Flat % off (e.g., 20% off)
  tieredDiscount, // Progressive discounts (2 items=10%, 3+=20%)
  buyXGetY, // Buy X items, get Y items free
  fixedPrice, // Bundle costs fixed LP regardless of items
  flashSale, // Time-limited discount
  seasonalBundle, // Back-to-school, finals, etc.
  creatorBundle, // All items from one creator
  subjectBundle, // All items for one subject
}

/// Bundle Status
enum BundleStatus {
  draft, // Being created
  active, // Live and purchasable
  scheduled, // Will activate at scheduledStart
  paused, // Temporarily disabled
  expired, // Past end date
  archived, // Permanently disabled
}

/// Bundle Rule
/// Defines conditions and discounts for a bundle
class BundleRule {
  final int minItems; // Minimum items required
  final int? maxItems; // Maximum items allowed (null = unlimited)
  final double discountPercent; // Discount percentage (0-100)
  final int? fixedPriceLP; // Fixed price in LP (for fixedPrice bundles)
  final List<String>? requiredItemIds; // Specific items that must be included
  final List<String>? optionalItemIds; // Items that can be added
  final List<String>? excludedItemIds; // Items that cannot be included
  final String? requireSubject; // Must all be same subject
  final String? requireCreatorId; // Must all be from same creator
  final bool allowDuplicates; // Allow same item multiple times

  BundleRule({
    this.minItems = 2,
    this.maxItems,
    this.discountPercent = 0.0,
    this.fixedPriceLP,
    this.requiredItemIds,
    this.optionalItemIds,
    this.excludedItemIds,
    this.requireSubject,
    this.requireCreatorId,
    this.allowDuplicates = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'minItems': minItems,
      'maxItems': maxItems,
      'discountPercent': discountPercent,
      'fixedPriceLP': fixedPriceLP,
      'requiredItemIds': requiredItemIds,
      'optionalItemIds': optionalItemIds,
      'excludedItemIds': excludedItemIds,
      'requireSubject': requireSubject,
      'requireCreatorId': requireCreatorId,
      'allowDuplicates': allowDuplicates,
    };
  }

  factory BundleRule.fromMap(Map<String, dynamic> map) {
    return BundleRule(
      minItems: map['minItems'] ?? 2,
      maxItems: map['maxItems'],
      discountPercent: (map['discountPercent'] ?? 0.0).toDouble(),
      fixedPriceLP: map['fixedPriceLP'],
      requiredItemIds: map['requiredItemIds'] != null
          ? List<String>.from(map['requiredItemIds'])
          : null,
      optionalItemIds: map['optionalItemIds'] != null
          ? List<String>.from(map['optionalItemIds'])
          : null,
      excludedItemIds: map['excludedItemIds'] != null
          ? List<String>.from(map['excludedItemIds'])
          : null,
      requireSubject: map['requireSubject'],
      requireCreatorId: map['requireCreatorId'],
      allowDuplicates: map['allowDuplicates'] ?? false,
    );
  }
}

/// Bundle Discount Model
/// Represents a bundle deal in the marketplace
class BundleDiscount {
  final String id;
  final String creatorId;
  final String creatorName;
  final String? creatorAvatarUrl;

  // Bundle Info
  final String title;
  final String description;
  final String? imageUrl;
  final BundleType type;
  final BundleStatus status;

  // Pricing
  final List<BundleRule> rules; // Can have multiple tiers
  final int originalTotalLP; // Sum of all item prices
  final int bundlePriceLP; // Final bundle price
  final double savingsPercent; // % saved

  // Items
  final List<String> itemIds; // Items in this bundle
  final int minItemCount; // Minimum items to purchase
  final int? maxItemCount; // Maximum items allowed

  // Time Constraints
  final DateTime createdAt;
  final DateTime? scheduledStart; // When bundle becomes active
  final DateTime? scheduledEnd; // When bundle expires
  final bool isTimeLimited;

  // Limits
  final int? maxPurchases; // Total purchases allowed (null = unlimited)
  final int currentPurchases; // How many times purchased
  final int? maxPerUser; // Max purchases per user (null = unlimited)

  // Analytics
  final int viewCount;
  final int cartAddCount;
  final int purchaseCount;
  final int totalRevenue; // Total LP earned
  final double conversionRate; // Views to purchases
  final Map<String, int> itemPurchaseCount; // Individual item sales from bundle

  // Discovery
  final List<String> tags;
  final String? subject;
  final bool isFeatured;
  final bool isTrending;
  final int priority; // Display order (higher = show first)

  // Social
  final double avgRating;
  final int ratingCount;
  final int shareCount;
  final bool allowReviews;

  BundleDiscount({
    required this.id,
    required this.creatorId,
    required this.creatorName,
    this.creatorAvatarUrl,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.type,
    this.status = BundleStatus.draft,
    required this.rules,
    required this.originalTotalLP,
    required this.bundlePriceLP,
    required this.savingsPercent,
    required this.itemIds,
    this.minItemCount = 2,
    this.maxItemCount,
    required this.createdAt,
    this.scheduledStart,
    this.scheduledEnd,
    this.isTimeLimited = false,
    this.maxPurchases,
    this.currentPurchases = 0,
    this.maxPerUser,
    this.viewCount = 0,
    this.cartAddCount = 0,
    this.purchaseCount = 0,
    this.totalRevenue = 0,
    this.conversionRate = 0.0,
    this.itemPurchaseCount = const {},
    this.tags = const [],
    this.subject,
    this.isFeatured = false,
    this.isTrending = false,
    this.priority = 0,
    this.avgRating = 0.0,
    this.ratingCount = 0,
    this.shareCount = 0,
    this.allowReviews = true,
  });

  /// Check if bundle is currently active
  bool get isActive {
    if (status != BundleStatus.active) return false;

    final now = DateTime.now();

    // Check scheduled start
    if (scheduledStart != null && now.isBefore(scheduledStart!)) {
      return false;
    }

    // Check scheduled end
    if (scheduledEnd != null && now.isAfter(scheduledEnd!)) {
      return false;
    }

    // Check purchase limit
    if (maxPurchases != null && currentPurchases >= maxPurchases!) {
      return false;
    }

    return true;
  }

  /// Check if bundle is ending soon (within 24 hours)
  bool get isEndingSoon {
    if (scheduledEnd == null) return false;
    final hoursLeft = scheduledEnd!.difference(DateTime.now()).inHours;
    return hoursLeft > 0 && hoursLeft <= 24;
  }

  /// Check if bundle just launched (within 7 days)
  bool get isNew {
    final daysSinceCreation = DateTime.now().difference(createdAt).inDays;
    return daysSinceCreation <= 7;
  }

  /// Calculate discount for specific items
  int calculateDiscount(
      List<String> selectedItemIds, Map<String, int> itemPrices) {
    if (selectedItemIds.isEmpty) return 0;

    // Find applicable rule based on item count
    BundleRule? applicableRule;
    for (var rule in rules.reversed) {
      // Check from highest tier down
      if (selectedItemIds.length >= rule.minItems &&
          (rule.maxItems == null || selectedItemIds.length <= rule.maxItems!)) {
        applicableRule = rule;
        break;
      }
    }

    if (applicableRule == null) return 0;

    // Calculate original price
    int originalPrice = 0;
    for (var itemId in selectedItemIds) {
      originalPrice += itemPrices[itemId] ?? 0;
    }

    // Apply discount based on type
    if (applicableRule.fixedPriceLP != null) {
      // Fixed price bundle
      return originalPrice - applicableRule.fixedPriceLP!;
    } else {
      // Percentage discount
      return (originalPrice * applicableRule.discountPercent / 100).round();
    }
  }

  /// Validate if items are eligible for this bundle
  bool validateItems(
      List<String> selectedItemIds, Map<String, dynamic> itemData) {
    if (selectedItemIds.length < minItemCount) return false;
    if (maxItemCount != null && selectedItemIds.length > maxItemCount!) {
      return false;
    }

    for (var rule in rules) {
      // Check required items
      if (rule.requiredItemIds != null) {
        for (var requiredId in rule.requiredItemIds!) {
          if (!selectedItemIds.contains(requiredId)) return false;
        }
      }

      // Check excluded items
      if (rule.excludedItemIds != null) {
        for (var excludedId in rule.excludedItemIds!) {
          if (selectedItemIds.contains(excludedId)) return false;
        }
      }

      // Check subject requirement
      if (rule.requireSubject != null) {
        for (var itemId in selectedItemIds) {
          final item = itemData[itemId];
          if (item == null || item['subject'] != rule.requireSubject) {
            return false;
          }
        }
      }

      // Check creator requirement
      if (rule.requireCreatorId != null) {
        for (var itemId in selectedItemIds) {
          final item = itemData[itemId];
          if (item == null || item['creatorId'] != rule.requireCreatorId) {
            return false;
          }
        }
      }
    }

    return true;
  }

  Map<String, dynamic> toFirestore() {
    return {
      'creatorId': creatorId,
      'creatorName': creatorName,
      'creatorAvatarUrl': creatorAvatarUrl,
      'title': title,
      'description': description,
      'imageUrl': imageUrl,
      'type': type.toString().split('.').last,
      'status': status.toString().split('.').last,
      'rules': rules.map((r) => r.toMap()).toList(),
      'originalTotalLP': originalTotalLP,
      'bundlePriceLP': bundlePriceLP,
      'savingsPercent': savingsPercent,
      'itemIds': itemIds,
      'minItemCount': minItemCount,
      'maxItemCount': maxItemCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'scheduledStart':
          scheduledStart != null ? Timestamp.fromDate(scheduledStart!) : null,
      'scheduledEnd':
          scheduledEnd != null ? Timestamp.fromDate(scheduledEnd!) : null,
      'isTimeLimited': isTimeLimited,
      'maxPurchases': maxPurchases,
      'currentPurchases': currentPurchases,
      'maxPerUser': maxPerUser,
      'viewCount': viewCount,
      'cartAddCount': cartAddCount,
      'purchaseCount': purchaseCount,
      'totalRevenue': totalRevenue,
      'conversionRate': conversionRate,
      'itemPurchaseCount': itemPurchaseCount,
      'tags': tags,
      'subject': subject,
      'isFeatured': isFeatured,
      'isTrending': isTrending,
      'priority': priority,
      'avgRating': avgRating,
      'ratingCount': ratingCount,
      'shareCount': shareCount,
      'allowReviews': allowReviews,
    };
  }

  factory BundleDiscount.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BundleDiscount(
      id: doc.id,
      creatorId: data['creatorId'] ?? '',
      creatorName: data['creatorName'] ?? '',
      creatorAvatarUrl: data['creatorAvatarUrl'],
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'],
      type: BundleType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => BundleType.fixedDiscount,
      ),
      status: BundleStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => BundleStatus.draft,
      ),
      rules: (data['rules'] as List?)
              ?.map((r) => BundleRule.fromMap(r as Map<String, dynamic>))
              .toList() ??
          [],
      originalTotalLP: data['originalTotalLP'] ?? 0,
      bundlePriceLP: data['bundlePriceLP'] ?? 0,
      savingsPercent: (data['savingsPercent'] ?? 0.0).toDouble(),
      itemIds: List<String>.from(data['itemIds'] ?? []),
      minItemCount: data['minItemCount'] ?? 2,
      maxItemCount: data['maxItemCount'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      scheduledStart: (data['scheduledStart'] as Timestamp?)?.toDate(),
      scheduledEnd: (data['scheduledEnd'] as Timestamp?)?.toDate(),
      isTimeLimited: data['isTimeLimited'] ?? false,
      maxPurchases: data['maxPurchases'],
      currentPurchases: data['currentPurchases'] ?? 0,
      maxPerUser: data['maxPerUser'],
      viewCount: data['viewCount'] ?? 0,
      cartAddCount: data['cartAddCount'] ?? 0,
      purchaseCount: data['purchaseCount'] ?? 0,
      totalRevenue: data['totalRevenue'] ?? 0,
      conversionRate: (data['conversionRate'] ?? 0.0).toDouble(),
      itemPurchaseCount: Map<String, int>.from(data['itemPurchaseCount'] ?? {}),
      tags: List<String>.from(data['tags'] ?? []),
      subject: data['subject'],
      isFeatured: data['isFeatured'] ?? false,
      isTrending: data['isTrending'] ?? false,
      priority: data['priority'] ?? 0,
      avgRating: (data['avgRating'] ?? 0.0).toDouble(),
      ratingCount: data['ratingCount'] ?? 0,
      shareCount: data['shareCount'] ?? 0,
      allowReviews: data['allowReviews'] ?? true,
    );
  }

  BundleDiscount copyWith({
    String? title,
    String? description,
    String? imageUrl,
    BundleStatus? status,
    List<BundleRule>? rules,
    int? originalTotalLP,
    int? bundlePriceLP,
    double? savingsPercent,
    List<String>? itemIds,
    DateTime? scheduledStart,
    DateTime? scheduledEnd,
    bool? isFeatured,
    int? priority,
  }) {
    return BundleDiscount(
      id: id,
      creatorId: creatorId,
      creatorName: creatorName,
      creatorAvatarUrl: creatorAvatarUrl,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      type: type,
      status: status ?? this.status,
      rules: rules ?? this.rules,
      originalTotalLP: originalTotalLP ?? this.originalTotalLP,
      bundlePriceLP: bundlePriceLP ?? this.bundlePriceLP,
      savingsPercent: savingsPercent ?? this.savingsPercent,
      itemIds: itemIds ?? this.itemIds,
      minItemCount: minItemCount,
      maxItemCount: maxItemCount,
      createdAt: createdAt,
      scheduledStart: scheduledStart ?? this.scheduledStart,
      scheduledEnd: scheduledEnd ?? this.scheduledEnd,
      isTimeLimited: isTimeLimited,
      maxPurchases: maxPurchases,
      currentPurchases: currentPurchases,
      maxPerUser: maxPerUser,
      viewCount: viewCount,
      cartAddCount: cartAddCount,
      purchaseCount: purchaseCount,
      totalRevenue: totalRevenue,
      conversionRate: conversionRate,
      itemPurchaseCount: itemPurchaseCount,
      tags: tags,
      subject: subject,
      isFeatured: isFeatured ?? this.isFeatured,
      isTrending: isTrending,
      priority: priority ?? this.priority,
      avgRating: avgRating,
      ratingCount: ratingCount,
      shareCount: shareCount,
      allowReviews: allowReviews,
    );
  }
}

/// Bundle Purchase Record
/// Tracks individual bundle purchases
class BundlePurchase {
  final String id;
  final String bundleId;
  final String buyerId;
  final List<String> itemIds;
  final int originalPrice;
  final int discountAmount;
  final int finalPrice;
  final DateTime purchasedAt;
  final String? reviewId;

  BundlePurchase({
    required this.id,
    required this.bundleId,
    required this.buyerId,
    required this.itemIds,
    required this.originalPrice,
    required this.discountAmount,
    required this.finalPrice,
    required this.purchasedAt,
    this.reviewId,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'bundleId': bundleId,
      'buyerId': buyerId,
      'itemIds': itemIds,
      'originalPrice': originalPrice,
      'discountAmount': discountAmount,
      'finalPrice': finalPrice,
      'purchasedAt': Timestamp.fromDate(purchasedAt),
      'reviewId': reviewId,
    };
  }

  factory BundlePurchase.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BundlePurchase(
      id: doc.id,
      bundleId: data['bundleId'] ?? '',
      buyerId: data['buyerId'] ?? '',
      itemIds: List<String>.from(data['itemIds'] ?? []),
      originalPrice: data['originalPrice'] ?? 0,
      discountAmount: data['discountAmount'] ?? 0,
      finalPrice: data['finalPrice'] ?? 0,
      purchasedAt:
          (data['purchasedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      reviewId: data['reviewId'],
    );
  }
}
