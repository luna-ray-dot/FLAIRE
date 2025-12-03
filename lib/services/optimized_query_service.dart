import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Optimized Database Query Service
///
/// This service provides:
/// - Paginated queries with cursor-based pagination
/// - Batch operations for efficient writes
/// - Query caching for frequently accessed data
/// - Optimized query patterns with proper indexing
///
/// Best Practices Implemented:
/// - Use cursors instead of offset pagination
/// - Limit query results to reduce data transfer
/// - Use composite indexes for complex queries
/// - Batch writes to reduce round trips
/// - Cache frequently accessed data
class OptimizedQueryService {
  factory OptimizedQueryService() => _instance;
  OptimizedQueryService._internal();
  static final OptimizedQueryService _instance =
      OptimizedQueryService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Query cache for frequently accessed data
  final Map<String, _CachedQuery> _queryCache = {};
  static const Duration _cacheDuration = Duration(minutes: 5);

  // Default page size
  static const int defaultPageSize = 20;

  // ============================================================================
  // PAGINATED QUERIES
  // ============================================================================

  /// Get paginated study sessions for current user
  ///
  /// Uses cursor-based pagination for efficiency.
  /// Returns [PaginatedResult] with data and cursor for next page.
  Future<PaginatedResult<Map<String, dynamic>>> getStudySessions({
    int pageSize = defaultPageSize,
    DocumentSnapshot? startAfter,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return PaginatedResult(items: [], hasMore: false);
    }

    Query query = _firestore
        .collection('study_sessions')
        .where('userId', isEqualTo: userId)
        .orderBy('date', descending: true)
        .limit(pageSize + 1); // Get one extra to check if there's more

    if (startDate != null) {
      query = query.where('date',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startDate));
    }
    if (endDate != null) {
      query =
          query.where('date', isLessThanOrEqualTo: Timestamp.fromDate(endDate));
    }
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final hasMore = snapshot.docs.length > pageSize;
    final docs =
        hasMore ? snapshot.docs.take(pageSize).toList() : snapshot.docs;

    return PaginatedResult(
      items: docs
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList(),
      hasMore: hasMore,
      lastDocument: docs.isNotEmpty ? docs.last : null,
    );
  }

  /// Get paginated flashcards for a deck
  Future<PaginatedResult<Map<String, dynamic>>> getFlashcards({
    required String deckId,
    int pageSize = defaultPageSize,
    DocumentSnapshot? startAfter,
    bool? needsReview,
  }) async {
    Query query = _firestore
        .collection('flashcard_decks')
        .doc(deckId)
        .collection('cards')
        .orderBy('nextReviewDate', descending: false)
        .limit(pageSize + 1);

    if (needsReview == true) {
      query =
          query.where('nextReviewDate', isLessThanOrEqualTo: Timestamp.now());
    }
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final hasMore = snapshot.docs.length > pageSize;
    final docs =
        hasMore ? snapshot.docs.take(pageSize).toList() : snapshot.docs;

    return PaginatedResult(
      items: docs
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList(),
      hasMore: hasMore,
      lastDocument: docs.isNotEmpty ? docs.last : null,
    );
  }

  /// Get paginated exam results
  Future<PaginatedResult<Map<String, dynamic>>> getExamResults({
    int pageSize = defaultPageSize,
    DocumentSnapshot? startAfter,
    String? subject,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return PaginatedResult(items: [], hasMore: false);
    }

    Query query = _firestore
        .collection('exam_results')
        .where('userId', isEqualTo: userId)
        .orderBy('completedAt', descending: true)
        .limit(pageSize + 1);

    if (subject != null) {
      query = query.where('subject', isEqualTo: subject);
    }
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final hasMore = snapshot.docs.length > pageSize;
    final docs =
        hasMore ? snapshot.docs.take(pageSize).toList() : snapshot.docs;

    return PaginatedResult(
      items: docs
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList(),
      hasMore: hasMore,
      lastDocument: docs.isNotEmpty ? docs.last : null,
    );
  }

  /// Get paginated notifications
  Future<PaginatedResult<Map<String, dynamic>>> getNotifications({
    int pageSize = defaultPageSize,
    DocumentSnapshot? startAfter,
    bool? unreadOnly,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return PaginatedResult(items: [], hasMore: false);
    }

    Query query = _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(pageSize + 1);

    if (unreadOnly == true) {
      query = query.where('read', isEqualTo: false);
    }
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    final hasMore = snapshot.docs.length > pageSize;
    final docs =
        hasMore ? snapshot.docs.take(pageSize).toList() : snapshot.docs;

    return PaginatedResult(
      items: docs
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList(),
      hasMore: hasMore,
      lastDocument: docs.isNotEmpty ? docs.last : null,
    );
  }

  /// Get paginated marketplace items
  Future<PaginatedResult<Map<String, dynamic>>> getMarketplaceItems({
    int pageSize = defaultPageSize,
    DocumentSnapshot? startAfter,
    String? category,
    String? subject,
    double? minPrice,
    double? maxPrice,
  }) async {
    Query query = _firestore
        .collection('marketplace_items')
        .where('status', isEqualTo: 'published')
        .orderBy('createdAt', descending: true)
        .limit(pageSize + 1);

    // Note: Firestore doesn't support multiple inequality filters
    // Use category/subject filters and filter price client-side if needed
    if (category != null) {
      query = query.where('category', isEqualTo: category);
    }
    if (subject != null) {
      query = query.where('subject', isEqualTo: subject);
    }
    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }

    final snapshot = await query.get();
    var docs = snapshot.docs;

    // Client-side price filtering (if price range specified)
    if (minPrice != null || maxPrice != null) {
      docs = docs.where((doc) {
        final price =
            (doc.data() as Map<String, dynamic>)['price'] as num? ?? 0;
        if (minPrice != null && price < minPrice) return false;
        if (maxPrice != null && price > maxPrice) return false;
        return true;
      }).toList();
    }

    final hasMore = docs.length > pageSize;
    docs = hasMore ? docs.take(pageSize).toList() : docs;

    return PaginatedResult(
      items: docs
          .map((doc) => {'id': doc.id, ...doc.data() as Map<String, dynamic>})
          .toList(),
      hasMore: hasMore,
      lastDocument: docs.isNotEmpty ? docs.last : null,
    );
  }

  // ============================================================================
  // BATCH OPERATIONS
  // ============================================================================

  /// Batch update multiple documents
  Future<void> batchUpdate(
    String collection,
    List<Map<String, dynamic>> updates,
  ) async {
    if (updates.isEmpty) return;

    // Firestore batch limit is 500 operations
    const batchLimit = 500;
    final batches = <WriteBatch>[];

    for (var i = 0; i < updates.length; i += batchLimit) {
      final batch = _firestore.batch();
      final chunk = updates.skip(i).take(batchLimit);

      for (final update in chunk) {
        final docId = update['id'] as String?;
        if (docId == null) continue;

        final data = Map<String, dynamic>.from(update);
        data.remove('id');

        final ref = _firestore.collection(collection).doc(docId);
        batch.update(ref, data);
      }

      batches.add(batch);
    }

    // Execute all batches
    await Future.wait(batches.map((b) => b.commit()));
    Logger.info('Batch updated ${updates.length} documents in $collection');
  }

  /// Batch delete multiple documents
  Future<void> batchDelete(String collection, List<String> docIds) async {
    if (docIds.isEmpty) return;

    const batchLimit = 500;

    for (var i = 0; i < docIds.length; i += batchLimit) {
      final batch = _firestore.batch();
      final chunk = docIds.skip(i).take(batchLimit);

      for (final docId in chunk) {
        final ref = _firestore.collection(collection).doc(docId);
        batch.delete(ref);
      }

      await batch.commit();
    }

    Logger.info('Batch deleted ${docIds.length} documents from $collection');
  }

  /// Batch create multiple documents
  Future<List<String>> batchCreate(
    String collection,
    List<Map<String, dynamic>> documents,
  ) async {
    if (documents.isEmpty) return [];

    const batchLimit = 500;
    final createdIds = <String>[];

    for (var i = 0; i < documents.length; i += batchLimit) {
      final batch = _firestore.batch();
      final chunk = documents.skip(i).take(batchLimit).toList();

      for (final doc in chunk) {
        final ref = _firestore.collection(collection).doc();
        batch.set(ref, {
          ...doc,
          'createdAt': FieldValue.serverTimestamp(),
        });
        createdIds.add(ref.id);
      }

      await batch.commit();
    }

    Logger.info('Batch created ${documents.length} documents in $collection');
    return createdIds;
  }

  // ============================================================================
  // CACHED QUERIES
  // ============================================================================

  /// Get cached query result or execute query
  Future<T> getCachedOrFetch<T>({
    required String cacheKey,
    required Future<T> Function() fetcher,
    Duration? cacheDuration,
  }) async {
    final cached = _queryCache[cacheKey];
    final now = DateTime.now();

    if (cached != null && now.isBefore(cached.expiresAt)) {
      Logger.debug('Cache hit for $cacheKey');
      return cached.data as T;
    }

    Logger.debug('Cache miss for $cacheKey');
    final result = await fetcher();

    _queryCache[cacheKey] = _CachedQuery(
      data: result,
      expiresAt: now.add(cacheDuration ?? _cacheDuration),
    );

    return result;
  }

  /// Clear cache for a specific key
  void clearCache(String cacheKey) {
    _queryCache.remove(cacheKey);
  }

  /// Clear all cache
  void clearAllCache() {
    _queryCache.clear();
  }

  // ============================================================================
  // AGGREGATION QUERIES
  // ============================================================================

  /// Get count of documents (efficient for large collections)
  Future<int> getDocumentCount(
    String collection, {
    List<QueryFilter>? filters,
  }) async {
    Query query = _firestore.collection(collection);

    if (filters != null) {
      for (final filter in filters) {
        query = query.where(
          filter.field,
          isEqualTo: filter.isEqualTo,
          isGreaterThan: filter.isGreaterThan,
          isLessThan: filter.isLessThan,
        );
      }
    }

    final snapshot = await query.count().get();
    return snapshot.count ?? 0;
  }

  /// Get sum of a numeric field
  Future<double> getSum(
    String collection,
    String field, {
    List<QueryFilter>? filters,
  }) async {
    Query query = _firestore.collection(collection);

    if (filters != null) {
      for (final filter in filters) {
        query = query.where(
          filter.field,
          isEqualTo: filter.isEqualTo,
          isGreaterThan: filter.isGreaterThan,
          isLessThan: filter.isLessThan,
        );
      }
    }

    final snapshot = await query.aggregate(sum(field)).get();
    return snapshot.getSum(field)?.toDouble() ?? 0.0;
  }

  /// Get average of a numeric field
  Future<double> getAverage(
    String collection,
    String field, {
    List<QueryFilter>? filters,
  }) async {
    Query query = _firestore.collection(collection);

    if (filters != null) {
      for (final filter in filters) {
        query = query.where(
          filter.field,
          isEqualTo: filter.isEqualTo,
          isGreaterThan: filter.isGreaterThan,
          isLessThan: filter.isLessThan,
        );
      }
    }

    final snapshot = await query.aggregate(average(field)).get();
    return snapshot.getAverage(field) ?? 0.0;
  }

  // ============================================================================
  // REALTIME LISTENERS WITH PAGINATION
  // ============================================================================

  /// Listen to paginated collection with updates
  Stream<List<Map<String, dynamic>>> listenToPaginatedCollection({
    required String collection,
    required String orderByField,
    int limit = defaultPageSize,
    bool descending = true,
    List<QueryFilter>? filters,
  }) {
    final userId = _auth.currentUser?.uid;

    Query query = _firestore.collection(collection);

    // Add user filter if authenticated
    if (userId != null) {
      query = query.where('userId', isEqualTo: userId);
    }

    // Add custom filters
    if (filters != null) {
      for (final filter in filters) {
        query = query.where(
          filter.field,
          isEqualTo: filter.isEqualTo,
          isGreaterThan: filter.isGreaterThan,
          isLessThan: filter.isLessThan,
        );
      }
    }

    query = query.orderBy(orderByField, descending: descending).limit(limit);

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return {'id': doc.id, ...doc.data() as Map<String, dynamic>};
      }).toList();
    });
  }
}

// ============================================================================
// DATA CLASSES
// ============================================================================

/// Result of a paginated query
class PaginatedResult<T> {
  final List<T> items;
  final bool hasMore;
  final DocumentSnapshot? lastDocument;

  PaginatedResult({
    required this.items,
    required this.hasMore,
    this.lastDocument,
  });

  bool get isEmpty => items.isEmpty;
  int get length => items.length;
}

/// Filter for queries
class QueryFilter {
  final String field;
  final dynamic isEqualTo;
  final dynamic isGreaterThan;
  final dynamic isLessThan;

  QueryFilter({
    required this.field,
    this.isEqualTo,
    this.isGreaterThan,
    this.isLessThan,
  });
}

/// Cached query data
class _CachedQuery {
  final dynamic data;
  final DateTime expiresAt;

  _CachedQuery({required this.data, required this.expiresAt});
}
