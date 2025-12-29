import 'dart:math' as math;
import 'package:google_generative_ai/google_generative_ai.dart';
import '../utils/logger.dart';

/// 🧠 Embedding Service
/// Production-grade semantic similarity search using vector embeddings
///
/// Features:
/// - Google Generative AI embeddings (text-embedding-004)
/// - In-memory caching to reduce API calls
/// - Cosine similarity calculation
/// - Batch processing support
/// - Automatic cache management
/// - Error handling with fallbacks
///
/// Usage:
/// ```dart
/// final service = EmbeddingService();
/// final embedding = await service.getEmbedding('Hello world');
/// final similarity = service.cosineSimilarity(embedding1, embedding2);
/// ```
class EmbeddingService {
  static const String embeddingModel = 'text-embedding-004';
  static const int maxCacheSize = 1000;
  static const Duration cacheDuration = Duration(hours: 24);

  // Singleton pattern for shared cache
  static final EmbeddingService _instance = EmbeddingService._internal();
  factory EmbeddingService() => _instance;
  EmbeddingService._internal();

  // Cache: text hash -> (embedding, timestamp)
  final Map<String, _CachedEmbedding> _cache = {};

  // Generative AI model for embeddings
  GenerativeModel? _embeddingModel;

  /// Initialize the embedding model with API key
  void initialize(String apiKey) {
    _embeddingModel = GenerativeModel(
      model: embeddingModel,
      apiKey: apiKey,
    );
    Logger.info('🧠 Embedding Service initialized with $embeddingModel');
  }

  /// Get embedding vector for text
  /// Returns cached embedding if available, otherwise generates new one
  Future<List<double>> getEmbedding(String text) async {
    if (_embeddingModel == null) {
      throw Exception(
          'EmbeddingService not initialized. Call initialize() first.');
    }

    // Check cache
    final cacheKey = _getCacheKey(text);
    final cached = _cache[cacheKey];
    if (cached != null && !cached.isExpired()) {
      Logger.debug('📦 Using cached embedding for: ${_truncate(text)}');
      return cached.embedding;
    }

    try {
      // Generate embedding
      Logger.debug('🔄 Generating embedding for: ${_truncate(text)}');
      final response = await _embeddingModel!.embedContent(
        Content.text(text),
      );

      final embedding = response.embedding.values;

      // Cache the result
      _cache[cacheKey] = _CachedEmbedding(
        embedding: embedding,
        timestamp: DateTime.now(),
      );

      // Clean cache if too large
      _cleanCache();

      Logger.debug('✅ Embedding generated: ${embedding.length} dimensions');
      return embedding;
    } catch (e) {
      Logger.error('❌ Error generating embedding: $e');
      rethrow;
    }
  }

  /// Get embeddings for multiple texts in batch
  /// More efficient than calling getEmbedding multiple times
  Future<List<List<double>>> getEmbeddingsBatch(List<String> texts) async {
    final embeddings = <List<double>>[];

    for (final text in texts) {
      try {
        final embedding = await getEmbedding(text);
        embeddings.add(embedding);
      } catch (e) {
        Logger.error('❌ Error in batch embedding for: ${_truncate(text)}');
        // Add zero vector as fallback
        embeddings.add(List.filled(768, 0.0)); // text-embedding-004 is 768-dim
      }
    }

    return embeddings;
  }

  /// Calculate cosine similarity between two embedding vectors
  /// Returns value between -1 (opposite) and 1 (identical)
  /// Typically, similarity > 0.7 indicates high relevance
  double cosineSimilarity(List<double> vec1, List<double> vec2) {
    if (vec1.length != vec2.length) {
      throw ArgumentError(
          'Vectors must have same length: ${vec1.length} vs ${vec2.length}');
    }

    double dotProduct = 0.0;
    double norm1 = 0.0;
    double norm2 = 0.0;

    for (int i = 0; i < vec1.length; i++) {
      dotProduct += vec1[i] * vec2[i];
      norm1 += vec1[i] * vec1[i];
      norm2 += vec2[i] * vec2[i];
    }

    norm1 = math.sqrt(norm1);
    norm2 = math.sqrt(norm2);

    if (norm1 == 0.0 || norm2 == 0.0) {
      return 0.0; // Avoid division by zero
    }

    return dotProduct / (norm1 * norm2);
  }

  /// Find most similar texts to query from a list of candidates
  /// Returns list of (index, similarity_score) sorted by relevance
  Future<List<SimilarityResult>> findMostSimilar({
    required String query,
    required List<String> candidates,
    int topK = 10,
    double minSimilarity = 0.5,
  }) async {
    if (candidates.isEmpty) return [];

    try {
      // Get query embedding
      final queryEmbedding = await getEmbedding(query);

      // Get candidate embeddings
      final candidateEmbeddings = await getEmbeddingsBatch(candidates);

      // Calculate similarities
      final results = <SimilarityResult>[];
      for (int i = 0; i < candidates.length; i++) {
        final similarity =
            cosineSimilarity(queryEmbedding, candidateEmbeddings[i]);

        if (similarity >= minSimilarity) {
          results.add(SimilarityResult(
            index: i,
            text: candidates[i],
            similarity: similarity,
          ));
        }
      }

      // Sort by similarity (descending)
      results.sort((a, b) => b.similarity.compareTo(a.similarity));

      // Return top K
      return results.take(topK).toList();
    } catch (e) {
      Logger.error('❌ Error in similarity search: $e');
      return [];
    }
  }

  /// Clear the embedding cache
  void clearCache() {
    _cache.clear();
    Logger.info('🧹 Embedding cache cleared');
  }

  /// Get cache statistics
  Map<String, dynamic> getCacheStats() {
    final now = DateTime.now();
    final expired = _cache.values.where((c) => c.isExpired(now: now)).length;

    return {
      'total_entries': _cache.length,
      'expired_entries': expired,
      'active_entries': _cache.length - expired,
      'max_size': maxCacheSize,
    };
  }

  /// Clean expired entries and enforce size limit
  void _cleanCache() {
    final now = DateTime.now();

    // Remove expired entries
    _cache.removeWhere((key, value) => value.isExpired(now: now));

    // If still too large, remove oldest entries
    if (_cache.length > maxCacheSize) {
      final entries = _cache.entries.toList()
        ..sort((a, b) => a.value.timestamp.compareTo(b.value.timestamp));

      final toRemove = _cache.length - maxCacheSize;
      for (int i = 0; i < toRemove; i++) {
        _cache.remove(entries[i].key);
      }

      Logger.debug(
          '🧹 Cache cleanup: removed $toRemove old entries, ${_cache.length} remaining');
    }
  }

  /// Generate cache key from text
  String _getCacheKey(String text) {
    // Simple hash based on content
    return text.hashCode.toString();
  }

  /// Truncate text for logging
  String _truncate(String text, {int maxLength = 50}) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }
}

/// Cached embedding with timestamp
class _CachedEmbedding {
  final List<double> embedding;
  final DateTime timestamp;

  _CachedEmbedding({
    required this.embedding,
    required this.timestamp,
  });

  bool isExpired({DateTime? now}) {
    now ??= DateTime.now();
    return now.difference(timestamp) > EmbeddingService.cacheDuration;
  }
}

/// Result from similarity search
class SimilarityResult {
  final int index; // Index in original candidate list
  final String text; // Original text
  final double similarity; // Similarity score (0.0 to 1.0)

  SimilarityResult({
    required this.index,
    required this.text,
    required this.similarity,
  });

  @override
  String toString() {
    final truncatedText =
        text.length > 50 ? '${text.substring(0, 50)}...' : text;
    return 'SimilarityResult(index: $index, similarity: ${similarity.toStringAsFixed(3)}, text: $truncatedText)';
  }
}
