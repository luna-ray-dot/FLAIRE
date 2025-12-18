/// Pagination utility for Firestore queries
/// Provides cursor-based pagination with configurable page sizes
class PaginationConfig {
  final int pageSize;
  final dynamic lastDocument;
  final String? orderByField;
  final bool descending;

  const PaginationConfig({
    this.pageSize = 20,
    this.lastDocument,
    this.orderByField,
    this.descending = false,
  });

  PaginationConfig copyWith({
    int? pageSize,
    dynamic lastDocument,
    String? orderByField,
    bool? descending,
  }) {
    return PaginationConfig(
      pageSize: pageSize ?? this.pageSize,
      lastDocument: lastDocument ?? this.lastDocument,
      orderByField: orderByField ?? this.orderByField,
      descending: descending ?? this.descending,
    );
  }
}

/// Paginated result wrapper
class PaginatedResult<T> {
  final List<T> items;
  final dynamic lastDocument;
  final bool hasMore;
  final int totalFetched;

  const PaginatedResult({
    required this.items,
    this.lastDocument,
    required this.hasMore,
    required this.totalFetched,
  });

  PaginatedResult<T> copyWith({
    List<T>? items,
    dynamic lastDocument,
    bool? hasMore,
    int? totalFetched,
  }) {
    return PaginatedResult<T>(
      items: items ?? this.items,
      lastDocument: lastDocument ?? this.lastDocument,
      hasMore: hasMore ?? this.hasMore,
      totalFetched: totalFetched ?? this.totalFetched,
    );
  }

  /// Merge with next page of results
  PaginatedResult<T> merge(PaginatedResult<T> nextPage) {
    return PaginatedResult<T>(
      items: [...items, ...nextPage.items],
      lastDocument: nextPage.lastDocument,
      hasMore: nextPage.hasMore,
      totalFetched: totalFetched + nextPage.items.length,
    );
  }
}

/// Pagination helper methods
class PaginationHelper {
  PaginationHelper._();

  /// Default page sizes for different content types
  static const int defaultPageSize = 20;
  static const int smallPageSize = 10;
  static const int largePageSize = 50;

  /// Maximum page size to prevent performance issues
  static const int maxPageSize = 100;

  /// Validate and clamp page size
  static int validatePageSize(int? pageSize) {
    if (pageSize == null) return defaultPageSize;
    if (pageSize < 1) return defaultPageSize;
    if (pageSize > maxPageSize) return maxPageSize;
    return pageSize;
  }

  /// Create empty paginated result
  static PaginatedResult<T> empty<T>() {
    return PaginatedResult<T>(
      items: const [],
      hasMore: false,
      totalFetched: 0,
    );
  }

  /// Create single-page result (no pagination)
  static PaginatedResult<T> singlePage<T>(List<T> items) {
    return PaginatedResult<T>(
      items: items,
      hasMore: false,
      totalFetched: items.length,
    );
  }
}
