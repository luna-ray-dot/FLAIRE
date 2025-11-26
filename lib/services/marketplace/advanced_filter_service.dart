import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flaire/models/marketplace/marketplace_item.dart';
import 'package:flaire/utils/logger.dart';
import 'dart:async';

/// Advanced filter options for marketplace search
class MarketplaceFilters {
  // Price filters
  final int? minPrice;
  final int? maxPrice;
  final bool? isFree;

  // Date filters
  final DateTime? publishedAfter;
  final DateTime? publishedBefore;
  final DateRange? publishedRange; // Enum for quick date ranges

  // Quality filters
  final double? minRating;
  final double? minQualityScore;
  final int? minReviews;

  // Type filters
  final MarketplaceItemType? itemType;
  final bool? isVerifiedCreator;
  final bool? hasUpdates;

  // Sort options
  final SortOption sortBy;
  final bool sortDescending;

  // Pagination
  final int limit;
  final DocumentSnapshot? startAfter;

  // Subject/tag filters
  final String? subject;
  final List<String>? tags;
  final List<String>? excludeTags;

  MarketplaceFilters({
    this.minPrice,
    this.maxPrice,
    this.isFree,
    this.publishedAfter,
    this.publishedBefore,
    this.publishedRange,
    this.minRating,
    this.minQualityScore,
    this.minReviews,
    this.itemType,
    this.isVerifiedCreator,
    this.hasUpdates,
    this.sortBy = SortOption.newest,
    this.sortDescending = true,
    this.limit = 20,
    this.startAfter,
    this.subject,
    this.tags,
    this.excludeTags,
  });

  /// Create a copy with modified fields
  MarketplaceFilters copyWith({
    int? minPrice,
    int? maxPrice,
    bool? isFree,
    DateTime? publishedAfter,
    DateTime? publishedBefore,
    DateRange? publishedRange,
    double? minRating,
    double? minQualityScore,
    int? minReviews,
    MarketplaceItemType? itemType,
    bool? isVerifiedCreator,
    bool? hasUpdates,
    SortOption? sortBy,
    bool? sortDescending,
    int? limit,
    DocumentSnapshot? startAfter,
    String? subject,
    List<String>? tags,
    List<String>? excludeTags,
  }) {
    return MarketplaceFilters(
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      isFree: isFree ?? this.isFree,
      publishedAfter: publishedAfter ?? this.publishedAfter,
      publishedBefore: publishedBefore ?? this.publishedBefore,
      publishedRange: publishedRange ?? this.publishedRange,
      minRating: minRating ?? this.minRating,
      minQualityScore: minQualityScore ?? this.minQualityScore,
      minReviews: minReviews ?? this.minReviews,
      itemType: itemType ?? this.itemType,
      isVerifiedCreator: isVerifiedCreator ?? this.isVerifiedCreator,
      hasUpdates: hasUpdates ?? this.hasUpdates,
      sortBy: sortBy ?? this.sortBy,
      sortDescending: sortDescending ?? this.sortDescending,
      limit: limit ?? this.limit,
      startAfter: startAfter ?? this.startAfter,
      subject: subject ?? this.subject,
      tags: tags ?? this.tags,
      excludeTags: excludeTags ?? this.excludeTags,
    );
  }

  /// Reset all filters
  static MarketplaceFilters reset() => MarketplaceFilters();

  /// Check if any filters are active
  bool get hasActiveFilters =>
      minPrice != null ||
      maxPrice != null ||
      isFree == true ||
      publishedAfter != null ||
      publishedBefore != null ||
      publishedRange != null ||
      minRating != null ||
      minQualityScore != null ||
      minReviews != null ||
      itemType != null ||
      isVerifiedCreator == true ||
      hasUpdates == true ||
      subject != null ||
      (tags?.isNotEmpty ?? false) ||
      (excludeTags?.isNotEmpty ?? false);

  /// Get active filter count
  int get activeFilterCount {
    int count = 0;
    if (minPrice != null || maxPrice != null) {
      count++;
    }
    if (isFree == true) {
      count++;
    }
    if (publishedAfter != null ||
        publishedBefore != null ||
        publishedRange != null) {
      count++;
    }
    if (minRating != null) {
      count++;
    }
    if (minQualityScore != null) {
      count++;
    }
    if (minReviews != null) {
      count++;
    }
    if (itemType != null) {
      count++;
    }
    if (isVerifiedCreator == true) {
      count++;
    }
    if (hasUpdates == true) {
      count++;
    }
    if (subject != null) {
      count++;
    }
    if (tags?.isNotEmpty ?? false) {
      count++;
    }
    if (excludeTags?.isNotEmpty ?? false) {
      count++;
    }
    return count;
  }
}

/// Date range presets for quick filtering
enum DateRange {
  today,
  thisWeek,
  thisMonth,
  lastMonth,
  last3Months,
  thisYear,
  custom,
}

/// Sort options for marketplace
enum SortOption {
  newest,
  oldest,
  priceLowToHigh,
  priceHighToLow,
  mostPopular,
  highestRated,
  mostDownloaded,
  trending,
}

/// Result of filtered search
class FilteredSearchResult {
  final List<MarketplaceItem> items;
  final int totalCount;
  final bool hasMore;
  final DocumentSnapshot? lastDocument;
  final Map<String, int> facets; // For filter counts

  FilteredSearchResult({
    required this.items,
    required this.totalCount,
    required this.hasMore,
    this.lastDocument,
    this.facets = const {},
  });
}

/// Service extension for advanced marketplace filtering
class AdvancedMarketplaceFilterService {
  final FirebaseFirestore _firestore;

  CollectionReference get _itemsRef =>
      _firestore.collection('marketplace_items');
  CollectionReference get _verifiedCreatorsRef =>
      _firestore.collection('verified_creators');

  AdvancedMarketplaceFilterService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Search with advanced filters
  Future<FilteredSearchResult> searchWithFilters({
    String? query,
    required MarketplaceFilters filters,
  }) async {
    try {
      // Build base query
      Query itemsQuery = _itemsRef.where(
        'status',
        isEqualTo: MarketplaceItemStatus.published.toString().split('.').last,
      );

      // Apply type filter
      if (filters.itemType != null) {
        itemsQuery = itemsQuery.where(
          'type',
          isEqualTo: filters.itemType.toString().split('.').last,
        );
      }

      // Apply subject filter
      if (filters.subject != null) {
        itemsQuery = itemsQuery.where('subject', isEqualTo: filters.subject);
      }

      // Apply price filters
      if (filters.isFree == true) {
        itemsQuery = itemsQuery.where('priceLP', isEqualTo: 0);
      } else {
        if (filters.minPrice != null) {
          itemsQuery = itemsQuery.where('priceLP',
              isGreaterThanOrEqualTo: filters.minPrice);
        }
        if (filters.maxPrice != null) {
          itemsQuery = itemsQuery.where('priceLP',
              isLessThanOrEqualTo: filters.maxPrice);
        }
      }

      // Apply quality score filter
      if (filters.minQualityScore != null) {
        itemsQuery = itemsQuery.where(
          'qualityScore',
          isGreaterThanOrEqualTo: filters.minQualityScore,
        );
      }

      // Apply date filters
      DateTime? dateAfter = filters.publishedAfter;
      DateTime? dateBefore = filters.publishedBefore;

      if (filters.publishedRange != null) {
        final dateRange = _getDateRangeDates(filters.publishedRange!);
        dateAfter = dateRange['after'];
        dateBefore = dateRange['before'];
      }

      if (dateAfter != null) {
        itemsQuery = itemsQuery.where(
          'publishedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(dateAfter),
        );
      }
      if (dateBefore != null) {
        itemsQuery = itemsQuery.where(
          'publishedAt',
          isLessThanOrEqualTo: Timestamp.fromDate(dateBefore),
        );
      }

      // Apply sorting
      itemsQuery =
          _applySorting(itemsQuery, filters.sortBy, filters.sortDescending);

      // Apply pagination
      itemsQuery = itemsQuery.limit(filters.limit + 1); // +1 to check hasMore
      if (filters.startAfter != null) {
        itemsQuery = itemsQuery.startAfterDocument(filters.startAfter!);
      }

      // Execute query
      final snapshot = await itemsQuery.get();
      var items = snapshot.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();

      // Client-side filtering for complex filters
      items = await _applyClientSideFilters(items, filters, query);

      // Check if there are more results
      final hasMore = items.length > filters.limit;
      if (hasMore) {
        items = items.take(filters.limit).toList();
      }

      // Get last document for pagination
      final lastDoc = snapshot.docs.isNotEmpty && items.isNotEmpty
          ? snapshot.docs[items.length - 1]
          : null;

      // Get total count (approximate)
      final totalCount = await _getApproximateCount(filters);

      return FilteredSearchResult(
        items: items,
        totalCount: totalCount,
        hasMore: hasMore,
        lastDocument: lastDoc,
      );
    } catch (e) {
      Logger.error('Error searching with filters: $e');
      return FilteredSearchResult(
        items: [],
        totalCount: 0,
        hasMore: false,
      );
    }
  }

  /// Apply client-side filters for complex conditions
  Future<List<MarketplaceItem>> _applyClientSideFilters(
    List<MarketplaceItem> items,
    MarketplaceFilters filters,
    String? query,
  ) async {
    var filtered = items;

    // Text search
    if (query != null && query.isNotEmpty) {
      final lowerQuery = query.toLowerCase();
      filtered = filtered.where((item) {
        return item.title.toLowerCase().contains(lowerQuery) ||
            item.description.toLowerCase().contains(lowerQuery) ||
            item.tags.any((tag) => tag.toLowerCase().contains(lowerQuery)) ||
            item.creatorName.toLowerCase().contains(lowerQuery);
      }).toList();
    }

    // Tag filters
    if (filters.tags != null && filters.tags!.isNotEmpty) {
      filtered = filtered.where((item) {
        return filters.tags!.any((tag) =>
            item.tags.map((t) => t.toLowerCase()).contains(tag.toLowerCase()));
      }).toList();
    }

    // Exclude tags
    if (filters.excludeTags != null && filters.excludeTags!.isNotEmpty) {
      filtered = filtered.where((item) {
        return !filters.excludeTags!.any((tag) =>
            item.tags.map((t) => t.toLowerCase()).contains(tag.toLowerCase()));
      }).toList();
    }

    // Min rating filter
    if (filters.minRating != null) {
      filtered = filtered
          .where((item) => item.avgRating >= filters.minRating!)
          .toList();
    }

    // Min reviews filter
    if (filters.minReviews != null) {
      filtered = filtered
          .where((item) => item.ratingCount >= filters.minReviews!)
          .toList();
    }

    // Has updates filter
    if (filters.hasUpdates == true) {
      filtered = filtered.where((item) => item.currentVersion > 1).toList();
    }

    // Verified creator filter
    if (filters.isVerifiedCreator == true) {
      final verifiedCreatorIds = await _getVerifiedCreatorIds();
      filtered = filtered
          .where((item) => verifiedCreatorIds.contains(item.creatorId))
          .toList();
    }

    return filtered;
  }

  /// Get verified creator IDs
  Future<Set<String>> _getVerifiedCreatorIds() async {
    try {
      final snapshot =
          await _verifiedCreatorsRef.where('isActive', isEqualTo: true).get();
      return snapshot.docs.map((doc) => doc.id).toSet();
    } catch (e) {
      return {};
    }
  }

  /// Apply sorting to query
  Query _applySorting(Query query, SortOption sortBy, bool descending) {
    switch (sortBy) {
      case SortOption.newest:
        return query.orderBy('publishedAt', descending: true);
      case SortOption.oldest:
        return query.orderBy('publishedAt', descending: false);
      case SortOption.priceLowToHigh:
        return query.orderBy('priceLP', descending: false);
      case SortOption.priceHighToLow:
        return query.orderBy('priceLP', descending: true);
      case SortOption.mostPopular:
        return query.orderBy('unlockCount', descending: true);
      case SortOption.highestRated:
        return query.orderBy('avgRating', descending: true);
      case SortOption.mostDownloaded:
        return query.orderBy('unlockCount', descending: true);
      case SortOption.trending:
        // Trending is a combination - use unlockCount for now
        return query.orderBy('unlockCount', descending: true);
    }
  }

  /// Get date range dates from preset
  Map<String, DateTime?> _getDateRangeDates(DateRange range) {
    final now = DateTime.now();
    DateTime? after;
    DateTime? before;

    switch (range) {
      case DateRange.today:
        after = DateTime(now.year, now.month, now.day);
        break;
      case DateRange.thisWeek:
        after = now.subtract(Duration(days: now.weekday - 1));
        break;
      case DateRange.thisMonth:
        after = DateTime(now.year, now.month, 1);
        break;
      case DateRange.lastMonth:
        after = DateTime(now.year, now.month - 1, 1);
        before = DateTime(now.year, now.month, 1);
        break;
      case DateRange.last3Months:
        after = DateTime(now.year, now.month - 3, now.day);
        break;
      case DateRange.thisYear:
        after = DateTime(now.year, 1, 1);
        break;
      case DateRange.custom:
        // Custom range uses explicit dates
        break;
    }

    return {'after': after, 'before': before};
  }

  /// Get approximate count for filters
  Future<int> _getApproximateCount(MarketplaceFilters filters) async {
    try {
      // Build count query
      Query query = _itemsRef.where(
        'status',
        isEqualTo: MarketplaceItemStatus.published.toString().split('.').last,
      );

      if (filters.itemType != null) {
        query = query.where(
          'type',
          isEqualTo: filters.itemType.toString().split('.').last,
        );
      }

      if (filters.subject != null) {
        query = query.where('subject', isEqualTo: filters.subject);
      }

      final count = await query.count().get();
      return count.count ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // ========================================
  // Preset Filter Queries
  // ========================================

  /// Get free items
  Future<List<MarketplaceItem>> getFreeItems({int limit = 20}) async {
    final result = await searchWithFilters(
      filters: MarketplaceFilters(
        isFree: true,
        sortBy: SortOption.mostPopular,
        limit: limit,
      ),
    );
    return result.items;
  }

  /// Get items under a price
  Future<List<MarketplaceItem>> getItemsUnderPrice(int maxPrice,
      {int limit = 20}) async {
    final result = await searchWithFilters(
      filters: MarketplaceFilters(
        maxPrice: maxPrice,
        sortBy: SortOption.highestRated,
        limit: limit,
      ),
    );
    return result.items;
  }

  /// Get highly rated items
  Future<List<MarketplaceItem>> getHighlyRatedItems({
    double minRating = 4.0,
    int limit = 20,
  }) async {
    final result = await searchWithFilters(
      filters: MarketplaceFilters(
        minRating: minRating,
        sortBy: SortOption.highestRated,
        limit: limit,
      ),
    );
    return result.items;
  }

  /// Get items from verified creators
  Future<List<MarketplaceItem>> getVerifiedCreatorItems(
      {int limit = 20}) async {
    final result = await searchWithFilters(
      filters: MarketplaceFilters(
        isVerifiedCreator: true,
        sortBy: SortOption.newest,
        limit: limit,
      ),
    );
    return result.items;
  }

  /// Get recently updated items
  Future<List<MarketplaceItem>> getRecentlyUpdatedItems(
      {int limit = 20}) async {
    final result = await searchWithFilters(
      filters: MarketplaceFilters(
        hasUpdates: true,
        sortBy: SortOption.newest,
        limit: limit,
      ),
    );
    return result.items;
  }

  /// Get items published this week
  Future<List<MarketplaceItem>> getNewThisWeek({int limit = 20}) async {
    final result = await searchWithFilters(
      filters: MarketplaceFilters(
        publishedRange: DateRange.thisWeek,
        sortBy: SortOption.newest,
        limit: limit,
      ),
    );
    return result.items;
  }

  // ========================================
  // Faceted Search Helpers
  // ========================================

  /// Get available subjects with counts
  Future<Map<String, int>> getSubjectFacets() async {
    try {
      final snapshot =
          await _itemsRef.where('status', isEqualTo: 'published').get();

      final subjectCounts = <String, int>{};
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final subject = data['subject'] as String?;
        if (subject != null) {
          subjectCounts[subject] = (subjectCounts[subject] ?? 0) + 1;
        }
      }

      // Sort by count
      final sorted = Map.fromEntries(
        subjectCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)),
      );

      return sorted;
    } catch (e) {
      return {};
    }
  }

  /// Get price range info
  Future<Map<String, int>> getPriceRangeInfo() async {
    try {
      final snapshot =
          await _itemsRef.where('status', isEqualTo: 'published').get();

      int freeCount = 0;
      int under50 = 0;
      int under100 = 0;
      int under500 = 0;
      int over500 = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final price = data['priceLP'] as int? ?? 0;

        if (price == 0) {
          freeCount++;
        } else if (price < 50) {
          under50++;
        } else if (price < 100) {
          under100++;
        } else if (price < 500) {
          under500++;
        } else {
          over500++;
        }
      }

      return {
        'free': freeCount,
        'under50': under50,
        'under100': under100,
        'under500': under500,
        'over500': over500,
      };
    } catch (e) {
      return {};
    }
  }

  /// Get popular tags
  Future<List<String>> getPopularTags({int limit = 20}) async {
    try {
      final snapshot = await _itemsRef
          .where('status', isEqualTo: 'published')
          .limit(500) // Sample size
          .get();

      final tagCounts = <String, int>{};
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final tags = List<String>.from(data['tags'] ?? []);
        for (var tag in tags) {
          tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
        }
      }

      // Sort by count and return top tags
      final sorted = tagCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return sorted.take(limit).map((e) => e.key).toList();
    } catch (e) {
      return [];
    }
  }
}
