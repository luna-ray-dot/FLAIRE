import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../utils/logger.dart';

/// 🌲 Pinecone Service - Enterprise-Grade Vector Search for Flashcards
///
/// Features:
/// - Sub-millisecond semantic similarity search
/// - Document chunk storage and retrieval
/// - Namespace isolation per course/document
/// - Automatic batch processing
/// - Connection pooling and retry logic
/// - Production-ready error handling
///
/// Usage:
/// ```dart
/// final pinecone = PineconeService();
/// await pinecone.initialize();
/// await pinecone.upsertChunks(chunks, namespace: 'course_123');
/// final results = await pinecone.semanticSearch(query, namespace: 'course_123');
/// ```
class PineconeService {
  // Singleton pattern
  static final PineconeService _instance = PineconeService._internal();
  factory PineconeService() => _instance;
  PineconeService._internal();

  // Configuration
  late String _apiKey;
  late String _environment;
  late String _indexName;
  late String _baseUrl;

  // HTTP client
  late http.Client _client;

  // Index host cache
  String? _indexHost;
  DateTime? _indexHostCachedAt;
  static const Duration _cacheExpiry = Duration(hours: 1);

  // Batch configuration
  static const int _maxBatchSize = 100;
  static const int _maxRetries = 3;
  static const Duration _retryDelay = Duration(seconds: 2);

  // State
  bool _isInitialized = false;

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Initialize Pinecone service
  Future<void> initialize() async {
    if (_isInitialized) {
      Logger.debug('PineconeService already initialized');
      return;
    }

    _apiKey = dotenv.env['PINECONE_API_KEY'] ?? '';
    _environment = dotenv.env['PINECONE_ENVIRONMENT'] ?? 'gcp-starter';
    _indexName =
        dotenv.env['PINECONE_INDEX_NAME'] ?? 'flaire-flashcard-vectors';
    _baseUrl = 'https://api.pinecone.io';

    if (_apiKey.isEmpty) {
      Logger.warning(
          '⚠️ PINECONE_API_KEY not configured - semantic search disabled');
      return;
    }

    _client = http.Client();

    try {
      // Check/create index
      final exists = await _indexExists();
      if (!exists) {
        Logger.info('📦 Creating Pinecone index: $_indexName');
        await _createIndex();
        await _waitForIndexReady();
      }

      // Cache index host
      await _getIndexHost();

      _isInitialized = true;
      Logger.info('✅ PineconeService initialized');
      Logger.info('   Environment: $_environment');
      Logger.info('   Index: $_indexName');
    } catch (e) {
      Logger.error('❌ Failed to initialize PineconeService: $e');
      // Don't throw - allow app to continue without vector search
    }
  }

  /// Upsert document chunks with embeddings
  ///
  /// [chunks] - List of ChunkData with text, embedding, and metadata
  /// [namespace] - Isolation namespace (e.g., course ID or document ID)
  Future<void> upsertChunks({
    required List<ChunkData> chunks,
    required String namespace,
    void Function(int processed, int total)? onProgress,
  }) async {
    if (!_isInitialized) {
      Logger.warning('PineconeService not initialized - skipping upsert');
      return;
    }

    if (chunks.isEmpty) {
      Logger.debug('No chunks to upsert');
      return;
    }

    Logger.info('📤 Upserting ${chunks.length} chunks to Pinecone');
    Logger.info('   Namespace: $namespace');

    final startTime = DateTime.now();
    var successCount = 0;

    // Process in batches
    for (var i = 0; i < chunks.length; i += _maxBatchSize) {
      final batch = chunks.skip(i).take(_maxBatchSize).toList();
      final batchNum = (i ~/ _maxBatchSize) + 1;
      final totalBatches = (chunks.length / _maxBatchSize).ceil();

      try {
        await _upsertBatch(batch, namespace);
        successCount += batch.length;

        Logger.debug(
            '   ✅ Batch $batchNum/$totalBatches (${batch.length} chunks)');
        onProgress?.call(successCount, chunks.length);
      } catch (e) {
        Logger.error('   ❌ Batch $batchNum/$totalBatches failed: $e');
      }

      // Rate limit protection
      if (i + _maxBatchSize < chunks.length) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }

    final duration = DateTime.now().difference(startTime);
    Logger.info(
        '✅ Upsert complete in ${duration.inSeconds}s ($successCount/$chunks.length)');
  }

  /// Semantic search for relevant chunks
  ///
  /// [queryEmbedding] - Embedding vector of the query
  /// [namespace] - Isolation namespace to search within
  /// [topK] - Number of top results to return
  /// [minScore] - Minimum similarity score (0-1)
  Future<List<SearchResult>> semanticSearch({
    required List<double> queryEmbedding,
    required String namespace,
    int topK = 10,
    double minScore = 0.5,
    Map<String, dynamic>? filter,
  }) async {
    if (!_isInitialized) {
      Logger.warning(
          'PineconeService not initialized - returning empty results');
      return [];
    }

    if (queryEmbedding.isEmpty) {
      throw PineconeException('Query embedding cannot be empty');
    }

    Logger.debug('🔍 Semantic search in namespace: $namespace (top-$topK)');
    final startTime = DateTime.now();

    try {
      final host = await _getIndexHost();

      final body = {
        'vector': queryEmbedding,
        'namespace': namespace,
        'topK': topK,
        'includeMetadata': true,
        'includeValues': false,
        if (filter != null) 'filter': filter,
      };

      final response = await _makeRequest(
        method: 'POST',
        path: '/query',
        body: body,
        host: host,
        useIndexHost: true,
      );

      final data = jsonDecode(response.body);
      final matches =
          (data['matches'] as List?)?.cast<Map<String, dynamic>>() ?? [];

      final results = matches
          .map((m) => SearchResult.fromJson(m))
          .where((r) => r.score >= minScore)
          .toList();

      final duration = DateTime.now().difference(startTime);
      Logger.debug(
          '   ✅ Found ${results.length} matches in ${duration.inMilliseconds}ms');

      return results;
    } catch (e) {
      Logger.error('❌ Semantic search failed: $e');
      return [];
    }
  }

  /// Search with text query (auto-generates embedding)
  ///
  /// Requires embedding function to be provided
  Future<List<SearchResult>> search({
    required String query,
    required String namespace,
    required Future<List<double>> Function(String text) generateEmbedding,
    int topK = 10,
    double minScore = 0.5,
  }) async {
    try {
      final queryEmbedding = await generateEmbedding(query);
      return await semanticSearch(
        queryEmbedding: queryEmbedding,
        namespace: namespace,
        topK: topK,
        minScore: minScore,
      );
    } catch (e) {
      Logger.error('❌ Search failed: $e');
      return [];
    }
  }

  /// Delete all chunks in a namespace
  Future<void> deleteNamespace(String namespace) async {
    if (!_isInitialized) return;

    Logger.info('🗑️ Deleting namespace: $namespace');

    try {
      final host = await _getIndexHost();

      await _makeRequest(
        method: 'POST',
        path: '/vectors/delete',
        body: {
          'deleteAll': true,
          'namespace': namespace,
        },
        host: host,
        useIndexHost: true,
      );

      Logger.info('   ✅ Namespace deleted');
    } catch (e) {
      Logger.error('❌ Failed to delete namespace: $e');
    }
  }

  /// Delete specific chunk IDs
  Future<void> deleteChunks({
    required List<String> ids,
    required String namespace,
  }) async {
    if (!_isInitialized || ids.isEmpty) return;

    try {
      final host = await _getIndexHost();

      await _makeRequest(
        method: 'POST',
        path: '/vectors/delete',
        body: {
          'ids': ids,
          'namespace': namespace,
        },
        host: host,
        useIndexHost: true,
      );

      Logger.debug('   ✅ Deleted ${ids.length} chunks');
    } catch (e) {
      Logger.error('❌ Failed to delete chunks: $e');
    }
  }

  /// Get namespace statistics
  Future<NamespaceStats?> getNamespaceStats(String namespace) async {
    if (!_isInitialized) return null;

    try {
      final host = await _getIndexHost();

      final response = await _makeRequest(
        method: 'POST',
        path: '/describe_index_stats',
        body: {},
        host: host,
        useIndexHost: true,
      );

      final data = jsonDecode(response.body);
      final namespaces = data['namespaces'] as Map<String, dynamic>?;

      if (namespaces == null || !namespaces.containsKey(namespace)) {
        return NamespaceStats(namespace: namespace, vectorCount: 0);
      }

      final nsData = namespaces[namespace] as Map<String, dynamic>;
      return NamespaceStats(
        namespace: namespace,
        vectorCount: nsData['vectorCount'] as int? ?? 0,
      );
    } catch (e) {
      Logger.error('❌ Failed to get namespace stats: $e');
      return null;
    }
  }

  // =========================================================================
  // PRIVATE METHODS
  // =========================================================================

  Future<bool> _indexExists() async {
    try {
      final response = await _makeRequest(method: 'GET', path: '/indexes');
      final data = jsonDecode(response.body);
      final indexes = (data as List?)?.cast<Map<String, dynamic>>() ?? [];
      return indexes.any((index) => index['name'] == _indexName);
    } catch (e) {
      Logger.debug('Error checking index existence: $e');
      return false;
    }
  }

  Future<void> _createIndex() async {
    await _makeRequest(
      method: 'POST',
      path: '/indexes',
      body: {
        'name': _indexName,
        'dimension': 768, // text-embedding-004 dimension
        'metric': 'cosine',
        'spec': {
          'serverless': {
            'cloud': 'gcp',
            'region': 'us-central1',
          }
        }
      },
    );
  }

  Future<void> _waitForIndexReady() async {
    Logger.debug('   Waiting for index to be ready...');

    for (var i = 0; i < 60; i++) {
      await Future.delayed(const Duration(seconds: 2));

      final response = await _makeRequest(
        method: 'GET',
        path: '/indexes/$_indexName',
      );

      final data = jsonDecode(response.body);
      final status = data['status']?['ready'];

      if (status == true) {
        Logger.debug('   ✅ Index is ready');
        return;
      }

      Logger.debug('   ⏳ Index not ready yet (${i + 1}/60)...');
    }

    throw PineconeException('Index creation timeout');
  }

  Future<String> _getIndexHost() async {
    // Return cached host if valid
    if (_indexHost != null && _indexHostCachedAt != null) {
      final age = DateTime.now().difference(_indexHostCachedAt!);
      if (age < _cacheExpiry) {
        return _indexHost!;
      }
    }

    final response = await _makeRequest(
      method: 'GET',
      path: '/indexes/$_indexName',
    );

    final data = jsonDecode(response.body);
    _indexHost = data['host'] as String?;

    if (_indexHost == null) {
      throw PineconeException('Index host not found');
    }

    _indexHostCachedAt = DateTime.now();
    return _indexHost!;
  }

  Future<void> _upsertBatch(List<ChunkData> chunks, String namespace) async {
    final host = await _getIndexHost();

    final vectors = chunks
        .map((c) => {
              'id': c.id,
              'values': c.embedding,
              'metadata': c.metadata,
            })
        .toList();

    await _makeRequest(
      method: 'POST',
      path: '/vectors/upsert',
      body: {
        'vectors': vectors,
        'namespace': namespace,
      },
      host: host,
      useIndexHost: true,
    );
  }

  Future<http.Response> _makeRequest({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    String? host,
    bool useIndexHost = false,
  }) async {
    final url =
        useIndexHost && host != null ? 'https://$host$path' : '$_baseUrl$path';

    final headers = {
      'Api-Key': _apiKey,
      'Content-Type': 'application/json',
    };

    http.Response? response;
    Exception? lastError;

    for (var attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        switch (method) {
          case 'GET':
            response = await _client.get(Uri.parse(url), headers: headers);
            break;
          case 'POST':
            response = await _client.post(
              Uri.parse(url),
              headers: headers,
              body: body != null ? jsonEncode(body) : null,
            );
            break;
          case 'DELETE':
            response = await _client.delete(Uri.parse(url), headers: headers);
            break;
        }

        if (response!.statusCode >= 200 && response.statusCode < 300) {
          return response;
        }

        // Handle specific error codes
        if (response.statusCode == 401) {
          throw PineconeException('Invalid API key', code: 'UNAUTHORIZED');
        }
        if (response.statusCode == 429) {
          // Rate limited - wait longer
          await Future.delayed(_retryDelay * (attempt + 1));
          continue;
        }

        lastError = PineconeException(
          'Request failed: ${response.statusCode} - ${response.body}',
          code: 'REQUEST_FAILED',
        );
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
      }

      if (attempt < _maxRetries - 1) {
        await Future.delayed(_retryDelay);
      }
    }

    throw lastError ??
        PineconeException('Request failed after $_maxRetries retries');
  }

  /// Dispose resources
  void dispose() {
    _client.close();
    _isInitialized = false;
  }
}

// =========================================================================
// DATA CLASSES
// =========================================================================

/// Data for a single chunk to be stored in Pinecone
class ChunkData {
  final String id;
  final String text;
  final List<double> embedding;
  final Map<String, dynamic> metadata;

  ChunkData({
    required this.id,
    required this.text,
    required this.embedding,
    required this.metadata,
  });

  factory ChunkData.fromChunk({
    required String chunkId,
    required String text,
    required List<double> embedding,
    required String documentId,
    required String documentName,
    int? pageNumber,
    String? sectionHeading,
    int? chunkIndex,
  }) {
    return ChunkData(
      id: chunkId,
      text: text,
      embedding: embedding,
      metadata: {
        'text': text.substring(
            0, text.length > 500 ? 500 : text.length), // Truncate for metadata
        'documentId': documentId,
        'documentName': documentName,
        'pageNumber': pageNumber ?? 1,
        'sectionHeading': sectionHeading ?? '',
        'chunkIndex': chunkIndex ?? 0,
        'timestamp': DateTime.now().toIso8601String(),
      },
    );
  }
}

/// Search result from Pinecone
class SearchResult {
  final String id;
  final double score;
  final Map<String, dynamic> metadata;

  SearchResult({
    required this.id,
    required this.score,
    required this.metadata,
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      id: json['id'] as String,
      score: (json['score'] as num).toDouble(),
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
    );
  }

  /// Get the text content from metadata
  String get text => metadata['text'] as String? ?? '';

  /// Get the document name
  String get documentName => metadata['documentName'] as String? ?? '';

  /// Get the section heading
  String get sectionHeading => metadata['sectionHeading'] as String? ?? '';

  /// Get the page number
  int get pageNumber => metadata['pageNumber'] as int? ?? 1;

  @override
  String toString() =>
      'SearchResult(id: $id, score: ${score.toStringAsFixed(3)})';
}

/// Namespace statistics
class NamespaceStats {
  final String namespace;
  final int vectorCount;

  NamespaceStats({
    required this.namespace,
    required this.vectorCount,
  });
}

/// Pinecone-specific exception
class PineconeException implements Exception {
  final String message;
  final String? code;

  PineconeException(this.message, {this.code});

  @override
  String toString() =>
      'PineconeException: $message${code != null ? ' ($code)' : ''}';
}
