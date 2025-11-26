import 'package:algolia/algolia.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';

/// Algolia Search Service
/// Enterprise-grade search for marketplace items with:
/// - Instant search results (<100ms)
/// - Typo tolerance
/// - Advanced filtering
/// - Faceted search
/// - Search analytics
class AlgoliaSearchService {
  factory AlgoliaSearchService() => _instance;
  AlgoliaSearchService._internal();
  static final AlgoliaSearchService _instance =
      AlgoliaSearchService._internal();

  // 🔐 Algolia Configuration
  // Environment variables for Algolia credentials
  // Set these in your .env file or Firebase Remote Config
  static const String _applicationId =
      String.fromEnvironment('ALGOLIA_APP_ID', defaultValue: 'NOT_CONFIGURED');
  static const String _searchApiKey =
      String.fromEnvironment('ALGOLIA_API_KEY', defaultValue: 'NOT_CONFIGURED');
  static const String _indexName = 'marketplace_items';

  late final Algolia _algolia;

  /// Initialize Algolia client
  void initialize() {
    try {
      _algolia = Algolia.init(
        applicationId: _applicationId,
        apiKey: _searchApiKey,
      );
      Logger.info('Algolia Search Service initialized');
    } catch (e) {
      Logger.error('Failed to initialize Algolia: $e');
    }
  }

  /// Search marketplace items with advanced filters
  ///
  /// Parameters:
  /// - [query]: Search text (supports typos, synonyms)
  /// - [filters]: Algolia filter string (e.g., "subject:Mathematics AND priceLP<=100")
  /// - [facetFilters]: Array of facet filters (e.g., ["subject:Mathematics", "level:University"])
  /// - [numericFilters]: Numeric filters (e.g., ["priceLP<=100", "qualityScore>=8.0"])
  /// - [page]: Page number (0-indexed)
  /// - [hitsPerPage]: Results per page (default: 20)
  ///
  /// Returns: List of marketplace items matching the search criteria
  Future<AlgoliaSearchResult> searchItems({
    String query = '',
    String? filters,
    List<String>? facetFilters,
    List<String>? numericFilters,
    int page = 0,
    int hitsPerPage = 20,
    List<String>? attributesToRetrieve,
    bool enableAnalytics = true,
  }) async {
    try {
      Logger.info('Algolia search: "$query" (page: $page)');

      // Build query
      AlgoliaQuery algoliaQuery =
          _algolia.instance.index(_indexName).query(query);

      // Pagination
      algoliaQuery = algoliaQuery.setPage(page).setHitsPerPage(hitsPerPage);

      // Filters
      if (filters != null && filters.isNotEmpty) {
        algoliaQuery = algoliaQuery.setFilters(filters);
      }

      // Facet filters
      if (facetFilters != null && facetFilters.isNotEmpty) {
        algoliaQuery = algoliaQuery.setFacetFilter(facetFilters.join(','));
      }

      // Numeric filters
      if (numericFilters != null && numericFilters.isNotEmpty) {
        for (final filter in numericFilters) {
          algoliaQuery = algoliaQuery.setNumericFilter(filter);
        }
      }

      // Attributes to retrieve (optimize payload size)
      if (attributesToRetrieve != null && attributesToRetrieve.isNotEmpty) {
        algoliaQuery =
            algoliaQuery.setAttributesToRetrieve(attributesToRetrieve);
      }

      // Analytics
      if (enableAnalytics) {
        algoliaQuery = algoliaQuery.setAnalytics();
      }

      // Execute search
      final snapshot = await algoliaQuery.getObjects();

      // Parse results
      final items = snapshot.hits
          .map((hit) => _parseMarketplaceItem(hit.data))
          .whereType<MarketplaceItem>()
          .toList();

      Logger.info('Algolia search completed: ${items.length} results');

      return AlgoliaSearchResult(
        items: items,
        nbHits: snapshot.nbHits,
        nbPages: snapshot.nbPages,
        page: snapshot.page,
        hitsPerPage: snapshot.hitsPerPage,
        processingTimeMS: snapshot.processingTimeMS,
        query: query,
        exhaustiveNbHits: snapshot.exhaustiveNbHits,
      );
    } catch (e, stackTrace) {
      Logger.error('Algolia search error: $e\nStackTrace: $stackTrace');

      // Return empty result on error
      return AlgoliaSearchResult(
        items: [],
        nbHits: 0,
        nbPages: 0,
        page: 0,
        hitsPerPage: hitsPerPage,
        processingTimeMS: 0,
        query: query,
        exhaustiveNbHits: true,
        error: e.toString(),
      );
    }
  }

  /// Search with facets (for filter UI)
  /// Returns facet counts for building filter dropdowns
  Future<Map<String, Map<String, int>>> searchWithFacets({
    String query = '',
    List<String> facets = const [
      'subject',
      'level',
      'contentType',
      'creatorName'
    ],
    String? filters,
  }) async {
    try {
      AlgoliaQuery algoliaQuery =
          _algolia.instance.index(_indexName).query(query);

      // Request facets (note: algolia package may not support this directly)
      // This is a placeholder - facets are typically handled server-side
      algoliaQuery = algoliaQuery.setFacets(facets);

      // Apply filters
      if (filters != null && filters.isNotEmpty) {
        algoliaQuery = algoliaQuery.setFilters(filters);
      }

      // Execute
      final snapshot = await algoliaQuery.getObjects();

      // Extract facet counts
      final Map<String, Map<String, int>> facetCounts = {};

      for (final facet in facets) {
        facetCounts[facet] = snapshot.facets[facet] ?? {};
      }

      return facetCounts;
    } catch (e) {
      Logger.error('Algolia facet search error: $e');
      return {};
    }
  }

  /// Get search suggestions (autocomplete)
  Future<List<String>> getSuggestions(String query,
      {int maxSuggestions = 5}) async {
    try {
      if (query.isEmpty) return [];

      AlgoliaQuery algoliaQuery =
          _algolia.instance.index(_indexName).query(query);
      algoliaQuery = algoliaQuery
          .setHitsPerPage(maxSuggestions)
          .setAttributesToRetrieve(['title']);

      final snapshot = await algoliaQuery.getObjects();

      return snapshot.hits
          .map((hit) => hit.data['title'] as String?)
          .whereType<String>()
          .toList();
    } catch (e) {
      Logger.error('Algolia suggestions error: $e');
      return [];
    }
  }

  /// Search by ID (for direct retrieval)
  Future<MarketplaceItem?> getItemById(String objectId) async {
    try {
      // Use query with objectID filter instead of getObject
      final query = _algolia.instance
          .index(_indexName)
          .query('')
          .setFilters('objectID:$objectId');

      final snapshot = await query.getObjects();

      if (snapshot.hits.isEmpty) return null;

      return _parseMarketplaceItem(snapshot.hits.first.data);
    } catch (e, stackTrace) {
      Logger.error('Algolia get by ID error: $e\nStackTrace: $stackTrace');
      return null;
    }
  }

  /// Parse Algolia hit data to MarketplaceItem
  MarketplaceItem? _parseMarketplaceItem(Map<String, dynamic> data) {
    try {
      return MarketplaceItem(
        id: data['objectID'] as String? ?? data['id'] as String? ?? '',
        type: _parseMarketplaceItemType(data['type'] as String?),
        creatorId: data['creatorId'] as String? ?? '',
        creatorName: data['creatorName'] as String? ?? 'Unknown',
        title: data['title'] as String? ?? '',
        description: data['description'] as String? ?? '',
        subject: data['subject'] as String? ?? '',
        tags: (data['tags'] as List<dynamic>?)?.cast<String>() ?? [],
        priceLP: data['priceLP'] as int? ?? 0,
        suggestedPriceLP: data['suggestedPriceLP'] as int? ?? 0,
        qualityScore: (data['qualityScore'] as num?)?.toDouble() ?? 0.0,
        avgRating: (data['avgRating'] as num?)?.toDouble() ?? 0.0,
        ratingCount: data['ratingCount'] as int? ?? 0,
        viewCount: data['viewCount'] as int? ?? 0,
        unlockCount: data['unlockCount'] as int? ?? 0,
        totalRevenue: data['totalRevenue'] as int? ?? 0,
        status: _parseStatus(data['status'] as String?),
        publishedAt: _parseDateTime(data['publishedAt']),
        aiAnalysis: data['aiAnalysis'] as Map<String, dynamic>? ?? {},
        similarItemIds:
            (data['similarItemIds'] as List<dynamic>?)?.cast<String>() ?? [],
        plagiarismScore: (data['plagiarismScore'] as num?)?.toDouble() ?? 0.0,
        isModerated: data['isModerated'] as bool? ?? false,
        isAIGenerated: data['isAIGenerated'] as bool? ?? false,
        currentVersion: data['currentVersion'] as int? ?? 1,
        hasUpdates: data['hasUpdates'] as bool? ?? false,
        followerCount: data['followerCount'] as int? ?? 0,
        commentCount: data['commentCount'] as int? ?? 0,
        shareCount: data['shareCount'] as int? ?? 0,
        allowComments: data['allowComments'] as bool? ?? true,
        collectionIds:
            (data['collectionIds'] as List<dynamic>?)?.cast<String>() ?? [],
        isEditorsPick: data['isEditorsPick'] as bool? ?? false,
        isTrending: data['isTrending'] as bool? ?? false,
        isNewRelease: data['isNewRelease'] as bool? ?? false,
        wishlistCount: data['wishlistCount'] as int? ?? 0,
        clicksBySource: (data['clicksBySource'] as Map<String, dynamic>?)
                ?.cast<String, int>() ??
            {},
        conversionRate: (data['conversionRate'] as num?)?.toDouble() ?? 0.0,
        refundCount: data['refundCount'] as int? ?? 0,
        satisfactionScore:
            (data['satisfactionScore'] as num?)?.toDouble() ?? 0.0,
        // Note-specific fields
        fileUrl: data['fileUrl'] as String?,
        previewUrl: data['previewUrl'] as String?,
        fileSize: data['fileSize'] as int?,
        pageCount: data['pageCount'] as int?,
        // Deck-specific fields
        cardCount: data['cardCount'] as int?,
        previewCards: _parseFlashcardPreviews(data['previewCards']),
        fullDeckRef: data['fullDeckRef'] as String?,
      );
    } catch (e, stackTrace) {
      Logger.error('Error parsing Algolia result: $e\nStackTrace: $stackTrace');
      return null;
    }
  }

  MarketplaceItemType _parseMarketplaceItemType(String? type) {
    switch (type?.toLowerCase()) {
      case 'note':
        return MarketplaceItemType.note;
      case 'deck':
        return MarketplaceItemType.deck;
      default:
        return MarketplaceItemType.note;
    }
  }

  MarketplaceItemStatus _parseStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'published':
        return MarketplaceItemStatus.published;
      case 'pending':
        return MarketplaceItemStatus.pending;
      case 'removed':
        return MarketplaceItemStatus.removed;
      default:
        return MarketplaceItemStatus.pending;
    }
  }

  DateTime _parseDateTime(dynamic value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    } else if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  List<FlashcardPreview>? _parseFlashcardPreviews(dynamic data) {
    if (data == null) return null;
    if (data is! List) return null;

    try {
      return data
          .map((item) => FlashcardPreview(
                front: item['front'] as String? ?? '',
                back: item['back'] as String? ?? '',
              ))
          .toList();
    } catch (e) {
      Logger.warning('Error parsing flashcard previews: $e');
      return null;
    }
  }

  /// Build filter string from parameters
  static String buildFilterString({
    String? subject,
    String? level,
    String? contentType,
    int? maxPrice,
    double? minQuality,
    double? minRating,
  }) {
    final List<String> filters = [];

    if (subject != null) {
      filters.add('subject:"$subject"');
    }

    if (level != null) {
      filters.add('level:"$level"');
    }

    if (contentType != null) {
      filters.add('contentType:"$contentType"');
    }

    if (maxPrice != null) {
      filters.add('priceLP<=$maxPrice');
    }

    if (minQuality != null) {
      filters.add('qualityScore>=$minQuality');
    }

    if (minRating != null) {
      filters.add('avgRating>=$minRating');
    }

    return filters.join(' AND ');
  }
}

/// Algolia Search Result
/// Contains search results and metadata
class AlgoliaSearchResult {
  final List<MarketplaceItem> items;
  final int nbHits;
  final int nbPages;
  final int page;
  final int hitsPerPage;
  final int processingTimeMS;
  final String query;
  final bool exhaustiveNbHits;
  final String? error;

  AlgoliaSearchResult({
    required this.items,
    required this.nbHits,
    required this.nbPages,
    required this.page,
    required this.hitsPerPage,
    required this.processingTimeMS,
    required this.query,
    required this.exhaustiveNbHits,
    this.error,
  });

  bool get hasError => error != null;
  bool get isEmpty => items.isEmpty;
  bool get hasMore => page < nbPages - 1;

  /// Search performance quality indicator
  bool get isInstantSearch => processingTimeMS < 100;
}
