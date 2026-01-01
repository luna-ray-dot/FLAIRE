import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

/// Enterprise-grade Vector Database Service using Pinecone
///
/// Features:
/// - Sub-millisecond vector similarity search
/// - Automatic index management
/// - Batch upsert operations
/// - Connection pooling and retry logic
/// - Comprehensive error handling
/// - Metadata filtering
/// - Production-ready logging
class VectorStoreService {
  // Pinecone configuration
  final String _apiKey;
  final String _environment;
  final String _indexName;
  final String _baseUrl;

  // HTTP client with connection pooling
  late final http.Client _client;

  // Cache for index information
  String? _indexHost;
  DateTime? _indexHostCachedAt;
  static const Duration _cacheExpiry = Duration(hours: 1);

  // Retry configuration
  static const int _maxRetries = 3;
  static const Duration _retryDelay = Duration(seconds: 2);

  // Batch configuration
  static const int _maxBatchSize = 100; // Pinecone limit

  VectorStoreService({
    String? apiKey,
    String? environment,
    String? indexName,
  })  : _apiKey = apiKey ?? dotenv.env['PINECONE_API_KEY']!,
        _environment = environment ?? dotenv.env['PINECONE_ENVIRONMENT']!,
        _indexName = indexName ?? dotenv.env['PINECONE_INDEX_NAME']!,
        _baseUrl = 'https://api.pinecone.io' {
    _client = http.Client();
    _validateConfiguration();
  }

  /// Validate required configuration
  void _validateConfiguration() {
    if (_apiKey.isEmpty) {
      throw VectorStoreException(
        'PINECONE_API_KEY not configured. Add it to .env file.',
        code: 'MISSING_API_KEY',
      );
    }
    if (_environment.isEmpty) {
      throw VectorStoreException(
        'PINECONE_ENVIRONMENT not configured. Add it to .env file.',
        code: 'MISSING_ENVIRONMENT',
      );
    }
    if (_indexName.isEmpty) {
      throw VectorStoreException(
        'PINECONE_INDEX_NAME not configured. Add it to .env file.',
        code: 'MISSING_INDEX_NAME',
      );
    }

    print('✅ VectorStoreService initialized');
    print('   Environment: $_environment');
    print('   Index: $_indexName');
  }

  /// Initialize the vector index (create if doesn't exist)
  Future<void> initialize({
    int dimension = 768, // Gemini text-embedding-004 dimension
    String metric = 'cosine',
    int pods = 1,
    String podType = 'p1.x1',
  }) async {
    print('\n🚀 Initializing Pinecone index: $_indexName');

    try {
      // Check if index exists
      final exists = await _indexExists();

      if (!exists) {
        print('   Index does not exist. Creating...');
        await _createIndex(
          dimension: dimension,
          metric: metric,
          pods: pods,
          podType: podType,
        );
        print('   ✅ Index created successfully');

        // Wait for index to be ready
        await _waitForIndexReady();
      } else {
        print('   ✅ Index already exists');
      }

      // Get and cache index host
      await _getIndexHost();

      print('✅ VectorStoreService ready for operations');
    } catch (e) {
      throw VectorStoreException(
        'Failed to initialize index: $e',
        code: 'INITIALIZATION_FAILED',
      );
    }
  }

  /// Check if index exists
  Future<bool> _indexExists() async {
    try {
      final response = await _makeRequest(
        method: 'GET',
        path: '/indexes',
      );

      final data = jsonDecode(response.body);

      // ✅ FIX: Handle both List and Map responses from Pinecone API
      List<Map<String, dynamic>> indexes;
      if (data is List) {
        indexes = data.cast<Map<String, dynamic>>();
      } else if (data is Map && data.containsKey('indexes')) {
        indexes = (data['indexes'] as List).cast<Map<String, dynamic>>();
      } else {
        print('⚠️  Unexpected index list format: ${data.runtimeType}');
        return false;
      }

      return indexes.any((index) => index['name'] == _indexName);
    } catch (e) {
      print('⚠️  Error checking index existence: $e');
      print('   Index does not exist. Creating...');
      return false;
    }
  }

  /// Create a new index
  Future<void> _createIndex({
    required int dimension,
    required String metric,
    required int pods,
    required String podType,
  }) async {
    // ✅ FIX: Add proper spec field for Pinecone v2 API
    // Use serverless spec for free tier (gcp-starter)
    await _makeRequest(
      method: 'POST',
      path: '/indexes',
      body: {
        'name': _indexName,
        'dimension': dimension,
        'metric': metric,
        'spec': {
          // Use serverless for free tier
          'serverless': {
            'cloud': 'gcp',
            'region': 'us-central1',
          },
          // Alternative for pod-based (commented out):
          // 'pod': {
          //   'environment': _environment,
          //   'pods': pods,
          //   'pod_type': podType,
          // },
        },
      },
    );
  }

  /// Wait for index to be ready
  Future<void> _waitForIndexReady() async {
    print('   Waiting for index to be ready...');

    for (var i = 0; i < 30; i++) {
      await Future.delayed(const Duration(seconds: 2));

      final response = await _makeRequest(
        method: 'GET',
        path: '/indexes/$_indexName',
      );

      final data = jsonDecode(response.body);
      final status = data['status']?['ready'];

      if (status == true) {
        print('   ✅ Index is ready');
        return;
      }

      print('   ⏳ Index not ready yet (${i + 1}/30)...');
    }

    throw VectorStoreException(
      'Index creation timeout after 60 seconds',
      code: 'INDEX_TIMEOUT',
    );
  }

  /// Get index host URL and cache it
  Future<String> _getIndexHost() async {
    // Return cached host if valid
    if (_indexHost != null && _indexHostCachedAt != null) {
      final age = DateTime.now().difference(_indexHostCachedAt!);
      if (age < _cacheExpiry) {
        return _indexHost!;
      }
    }

    // Fetch fresh host
    final response = await _makeRequest(
      method: 'GET',
      path: '/indexes/$_indexName',
    );

    final data = jsonDecode(response.body);
    _indexHost = data['status']?['host'] as String?;

    if (_indexHost == null) {
      throw VectorStoreException(
        'Index host not found in response',
        code: 'INVALID_INDEX_HOST',
      );
    }

    _indexHostCachedAt = DateTime.now();
    return _indexHost!;
  }

  /// Upsert vectors in batches
  ///
  /// Uploads document embeddings to Pinecone with metadata.
  /// Automatically handles batching and retry logic.
  Future<void> upsertVectors({
    required List<VectorData> vectors,
    required String namespace,
    void Function(int processed, int total)? onProgress,
  }) async {
    if (vectors.isEmpty) {
      print('⚠️  No vectors to upsert');
      return;
    }

    print('\n📤 Upserting ${vectors.length} vectors to Pinecone');
    print('   Namespace: $namespace');
    print('   Batch size: $_maxBatchSize');

    final startTime = DateTime.now();
    var successCount = 0;
    var errorCount = 0;

    // Process in batches
    for (var i = 0; i < vectors.length; i += _maxBatchSize) {
      final batch = vectors.skip(i).take(_maxBatchSize).toList();
      final batchNum = (i ~/ _maxBatchSize) + 1;
      final totalBatches = (vectors.length / _maxBatchSize).ceil();

      try {
        await _upsertBatch(batch, namespace);
        successCount += batch.length;

        print('   ✅ Batch $batchNum/$totalBatches complete '
            '(${batch.length} vectors)');

        // Call progress callback
        onProgress?.call(successCount, vectors.length);
      } catch (e) {
        errorCount += batch.length;
        print('   ❌ Batch $batchNum/$totalBatches failed: $e');

        // Continue with next batch instead of failing completely
        continue;
      }

      // Small delay between batches to avoid rate limits
      if (i + _maxBatchSize < vectors.length) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }

    final duration = DateTime.now().difference(startTime);

    print('\n✅ Upsert complete in ${duration.inSeconds}s');
    print('   Success: $successCount vectors');
    if (errorCount > 0) {
      print('   ⚠️  Errors: $errorCount vectors');
    }
  }

  /// Upsert a single batch
  Future<void> _upsertBatch(
    List<VectorData> vectors,
    String namespace,
  ) async {
    final host = await _getIndexHost();

    final body = {
      'vectors': vectors.map((v) => v.toJson()).toList(),
      'namespace': namespace,
    };

    await _makeRequest(
      method: 'POST',
      path: '/vectors/upsert',
      body: body,
      host: host,
      useIndexHost: true,
    );
  }

  /// Query vectors by similarity
  ///
  /// Performs semantic search and returns top-K most similar vectors
  /// with their metadata and similarity scores.
  Future<List<VectorMatch>> query({
    required List<double> queryVector,
    required String namespace,
    int topK = 10,
    Map<String, dynamic>? filter,
    bool includeMetadata = true,
    bool includeValues = false,
  }) async {
    if (queryVector.isEmpty) {
      throw VectorStoreException(
        'Query vector cannot be empty',
        code: 'INVALID_QUERY_VECTOR',
      );
    }

    print('\n🔍 Querying Pinecone');
    print('   Namespace: $namespace');
    print('   Top K: $topK');
    if (filter != null) {
      print('   Filter: $filter');
    }

    final startTime = DateTime.now();

    try {
      final host = await _getIndexHost();

      final body = {
        'vector': queryVector,
        'namespace': namespace,
        'topK': topK,
        'includeMetadata': includeMetadata,
        'includeValues': includeValues,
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

      final results = matches.map((m) => VectorMatch.fromJson(m)).toList();

      final duration = DateTime.now().difference(startTime);

      print(
          '   ✅ Found ${results.length} matches in ${duration.inMilliseconds}ms');
      if (results.isNotEmpty) {
        print('   Top score: ${results.first.score.toStringAsFixed(4)}');
      }

      return results;
    } catch (e) {
      throw VectorStoreException(
        'Query failed: $e',
        code: 'QUERY_FAILED',
      );
    }
  }

  /// Delete vectors by IDs
  Future<void> deleteVectors({
    required List<String> ids,
    required String namespace,
  }) async {
    if (ids.isEmpty) {
      print('⚠️  No vectors to delete');
      return;
    }

    print('\n🗑️  Deleting ${ids.length} vectors from Pinecone');
    print('   Namespace: $namespace');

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

      print('   ✅ Vectors deleted successfully');
    } catch (e) {
      throw VectorStoreException(
        'Delete failed: $e',
        code: 'DELETE_FAILED',
      );
    }
  }

  /// Delete all vectors in a namespace
  Future<void> deleteNamespace(String namespace) async {
    print('\n🗑️  Deleting namespace: $namespace');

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

      print('   ✅ Namespace deleted successfully');
    } catch (e) {
      throw VectorStoreException(
        'Delete namespace failed: $e',
        code: 'DELETE_NAMESPACE_FAILED',
      );
    }
  }

  /// Get index statistics
  Future<IndexStats> getStats() async {
    try {
      final host = await _getIndexHost();

      final response = await _makeRequest(
        method: 'GET',
        path: '/describe_index_stats',
        host: host,
        useIndexHost: true,
      );

      final data = jsonDecode(response.body);
      return IndexStats.fromJson(data);
    } catch (e) {
      throw VectorStoreException(
        'Failed to get stats: $e',
        code: 'STATS_FAILED',
      );
    }
  }

  /// Make HTTP request with retry logic
  Future<http.Response> _makeRequest({
    required String method,
    required String path,
    Map<String, dynamic>? body,
    String? host,
    bool useIndexHost = false,
  }) async {
    final url =
        useIndexHost ? Uri.https(host!, path) : Uri.parse('$_baseUrl$path');

    for (var attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        final headers = {
          'Api-Key': _apiKey,
          'Content-Type': 'application/json',
        };

        late http.Response response;

        switch (method.toUpperCase()) {
          case 'GET':
            response = await _client
                .get(url, headers: headers)
                .timeout(const Duration(seconds: 30));
            break;
          case 'POST':
            response = await _client
                .post(
                  url,
                  headers: headers,
                  body: body != null ? jsonEncode(body) : null,
                )
                .timeout(const Duration(seconds: 30));
            break;
          case 'DELETE':
            response = await _client
                .delete(url, headers: headers)
                .timeout(const Duration(seconds: 30));
            break;
          default:
            throw VectorStoreException(
              'Unsupported HTTP method: $method',
              code: 'INVALID_METHOD',
            );
        }

        // Check for errors
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return response;
        }

        // Handle specific error codes
        if (response.statusCode == 401) {
          throw VectorStoreException(
            'Invalid Pinecone API key',
            code: 'UNAUTHORIZED',
            statusCode: 401,
          );
        }

        if (response.statusCode == 404) {
          throw VectorStoreException(
            'Index not found: $_indexName',
            code: 'INDEX_NOT_FOUND',
            statusCode: 404,
          );
        }

        if (response.statusCode >= 500) {
          // Server error - retry
          if (attempt < _maxRetries - 1) {
            print('   ⚠️  Server error (${response.statusCode}), '
                'retrying in ${_retryDelay.inSeconds}s...');
            await Future.delayed(_retryDelay * (attempt + 1));
            continue;
          }
        }

        // Other errors
        throw VectorStoreException(
          'HTTP ${response.statusCode}: ${response.body}',
          code: 'HTTP_ERROR',
          statusCode: response.statusCode,
        );
      } on TimeoutException {
        if (attempt < _maxRetries - 1) {
          print('   ⚠️  Request timeout, retrying...');
          await Future.delayed(_retryDelay * (attempt + 1));
          continue;
        }
        throw VectorStoreException(
          'Request timeout after $_maxRetries attempts',
          code: 'TIMEOUT',
        );
      } catch (e) {
        if (e is VectorStoreException) rethrow;

        if (attempt < _maxRetries - 1) {
          print('   ⚠️  Request failed: $e, retrying...');
          await Future.delayed(_retryDelay * (attempt + 1));
          continue;
        }

        throw VectorStoreException(
          'Request failed: $e',
          code: 'REQUEST_FAILED',
        );
      }
    }

    throw VectorStoreException(
      'Request failed after $_maxRetries attempts',
      code: 'MAX_RETRIES_EXCEEDED',
    );
  }

  /// Clean up resources
  void dispose() {
    _client.close();
    print('🔌 VectorStoreService disposed');
  }
}

/// Vector data for upsert operations
class VectorData {
  final String id;
  final List<double> values;
  final Map<String, dynamic> metadata;

  const VectorData({
    required this.id,
    required this.values,
    required this.metadata,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'values': values,
        'metadata': metadata,
      };
}

/// Vector match result from query
class VectorMatch {
  final String id;
  final double score;
  final List<double>? values;
  final Map<String, dynamic>? metadata;

  const VectorMatch({
    required this.id,
    required this.score,
    this.values,
    this.metadata,
  });

  factory VectorMatch.fromJson(Map<String, dynamic> json) {
    return VectorMatch(
      id: json['id'] as String,
      score: (json['score'] as num).toDouble(),
      values: (json['values'] as List?)?.cast<double>(),
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  @override
  String toString() {
    return 'VectorMatch(id: $id, score: ${score.toStringAsFixed(4)})';
  }
}

/// Index statistics
class IndexStats {
  final int dimension;
  final int totalVectorCount;
  final Map<String, NamespaceStats> namespaces;

  const IndexStats({
    required this.dimension,
    required this.totalVectorCount,
    required this.namespaces,
  });

  factory IndexStats.fromJson(Map<String, dynamic> json) {
    final namespacesData = json['namespaces'] as Map<String, dynamic>? ?? {};
    final namespaces = namespacesData.map(
      (key, value) => MapEntry(
        key,
        NamespaceStats.fromJson(value as Map<String, dynamic>),
      ),
    );

    return IndexStats(
      dimension: json['dimension'] as int,
      totalVectorCount: json['totalVectorCount'] as int,
      namespaces: namespaces,
    );
  }

  @override
  String toString() {
    return 'IndexStats(dimension: $dimension, '
        'totalVectors: $totalVectorCount, '
        'namespaces: ${namespaces.length})';
  }
}

/// Namespace statistics
class NamespaceStats {
  final int vectorCount;

  const NamespaceStats({required this.vectorCount});

  factory NamespaceStats.fromJson(Map<String, dynamic> json) {
    return NamespaceStats(
      vectorCount: json['vectorCount'] as int,
    );
  }
}

/// Vector store exception
class VectorStoreException implements Exception {
  final String message;
  final String code;
  final int? statusCode;

  const VectorStoreException(
    this.message, {
    required this.code,
    this.statusCode,
  });

  @override
  String toString() {
    return 'VectorStoreException($code): $message';
  }
}
