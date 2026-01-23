import 'embedding_service.dart';
import 'pinecone_service.dart';
import 'document_chunking_service.dart';
import '../utils/logger.dart';

/// 🧠 RAG Flashcard Service - NotebookLM-Style Semantic Retrieval
///
/// Implements full RAG (Retrieval-Augmented Generation) pipeline for flashcards:
/// 1. Document → Chunking → Embeddings → Pinecone Storage
/// 2. Query → Embedding → Semantic Search → Top-K Retrieval
/// 3. Retrieved Context + Query → Claude → Grounded Flashcards
///
/// Features:
/// - Semantic search for relevant content
/// - Context-aware flashcard generation
/// - Source-grounded responses (anti-hallucination)
/// - Efficient batch processing
/// - Production-ready error handling
///
/// Usage:
/// ```dart
/// final rag = RAGFlashcardService();
/// await rag.initialize();
/// await rag.indexDocument(content, documentId, documentName);
/// final context = await rag.retrieveContext(query, documentId);
/// ```
class RAGFlashcardService {
  // Singleton pattern
  static final RAGFlashcardService _instance = RAGFlashcardService._internal();
  factory RAGFlashcardService() => _instance;
  RAGFlashcardService._internal();

  // Dependencies
  final EmbeddingService _embeddingService = EmbeddingService();
  final PineconeService _pineconeService = PineconeService();
  final DocumentChunkingService _chunkingService = DocumentChunkingService();

  // State
  bool _isInitialized = false;
  String? _geminiApiKey;

  /// Check if service is initialized
  bool get isInitialized => _isInitialized;

  /// Initialize RAG pipeline
  Future<void> initialize({String? geminiApiKey}) async {
    if (_isInitialized) {
      Logger.debug('RAGFlashcardService already initialized');
      return;
    }

    Logger.info('🚀 Initializing RAG Flashcard Service...');

    try {
      // Initialize Gemini API for embeddings
      _geminiApiKey = geminiApiKey;
      if (_geminiApiKey != null && _geminiApiKey!.isNotEmpty) {
        _embeddingService.initialize(_geminiApiKey!);
      }

      // Initialize Pinecone
      await _pineconeService.initialize();

      _isInitialized = true;
      Logger.info('✅ RAG Flashcard Service initialized');
    } catch (e) {
      Logger.error('❌ Failed to initialize RAG service: $e');
      // Don't throw - allow app to continue without RAG
    }
  }

  /// Index a document for semantic search
  ///
  /// [content] - Full document text
  /// [documentId] - Unique document identifier
  /// [documentName] - Human-readable document name
  /// [onProgress] - Progress callback (0-100)
  Future<IndexingResult> indexDocument({
    required String content,
    required String documentId,
    required String documentName,
    void Function(int progress, String status)? onProgress,
  }) async {
    if (!_isInitialized) {
      Logger.warning('RAG service not initialized - skipping indexing');
      return IndexingResult(
        success: false,
        chunkCount: 0,
        error: 'RAG service not initialized',
      );
    }

    Logger.info('📄 Indexing document: $documentName');
    final startTime = DateTime.now();

    try {
      // Step 1: Chunk the document (0-20%)
      onProgress?.call(5, 'Splitting document into chunks...');
      final chunks = await _chunkingService.chunkDocument(
        content: content,
        documentId: documentId,
        documentName: documentName,
      );

      if (chunks.isEmpty) {
        return IndexingResult(
          success: false,
          chunkCount: 0,
          error: 'No chunks extracted from document',
        );
      }

      Logger.info('   Created ${chunks.length} chunks');
      onProgress?.call(20, 'Created ${chunks.length} chunks');

      // Step 2: Generate embeddings (20-70%)
      onProgress?.call(25, 'Generating embeddings...');
      final chunkDataList = <ChunkData>[];

      for (var i = 0; i < chunks.length; i++) {
        try {
          final embedding =
              await _embeddingService.getEmbedding(chunks[i].text);

          chunkDataList.add(ChunkData(
            id: chunks[i].id,
            text: chunks[i].text,
            embedding: embedding,
            metadata: chunks[i].toMetadata(),
          ));

          final progress = 20 + ((i / chunks.length) * 50).round();
          onProgress?.call(
              progress, 'Embedding chunk ${i + 1}/${chunks.length}');
        } catch (e) {
          Logger.warning('Failed to embed chunk ${i + 1}: $e');
          // Continue with other chunks
        }
      }

      if (chunkDataList.isEmpty) {
        return IndexingResult(
          success: false,
          chunkCount: 0,
          error: 'Failed to generate any embeddings',
        );
      }

      // Step 3: Upsert to Pinecone (70-95%)
      onProgress?.call(75, 'Storing in vector database...');
      final namespace = _getNamespace(documentId);

      await _pineconeService.upsertChunks(
        chunks: chunkDataList,
        namespace: namespace,
        onProgress: (processed, total) {
          final progress = (75 + ((processed / total) * 20)).round();
          onProgress?.call(progress, 'Storing chunk $processed/$total');
        },
      );

      final duration = DateTime.now().difference(startTime);
      onProgress?.call(100, 'Indexing complete!');

      Logger.info(
          '✅ Document indexed in ${duration.inSeconds}s (${chunkDataList.length} chunks)');

      return IndexingResult(
        success: true,
        chunkCount: chunkDataList.length,
        documentId: documentId,
        namespace: namespace,
        durationMs: duration.inMilliseconds,
      );
    } catch (e) {
      Logger.error('❌ Indexing failed: $e');
      return IndexingResult(
        success: false,
        chunkCount: 0,
        error: e.toString(),
      );
    }
  }

  /// Retrieve relevant context for a query
  ///
  /// [query] - The query text (e.g., topic for flashcard generation)
  /// [documentId] - Document to search within
  /// [topK] - Number of chunks to retrieve
  /// [minScore] - Minimum similarity score (0-1)
  Future<RetrievalResult> retrieveContext({
    required String query,
    required String documentId,
    int topK = 10,
    double minScore = 0.5,
  }) async {
    if (!_isInitialized) {
      Logger.warning('RAG service not initialized');
      return RetrievalResult(
        success: false,
        chunks: [],
        error: 'RAG service not initialized',
      );
    }

    Logger.debug('🔍 Retrieving context for: $query');
    final startTime = DateTime.now();

    try {
      // Generate query embedding
      final queryEmbedding = await _embeddingService.getEmbedding(query);

      // Search Pinecone
      final namespace = _getNamespace(documentId);
      final results = await _pineconeService.semanticSearch(
        queryEmbedding: queryEmbedding,
        namespace: namespace,
        topK: topK,
        minScore: minScore,
      );

      if (results.isEmpty) {
        Logger.debug('   No relevant chunks found');
        return RetrievalResult(
          success: true,
          chunks: [],
          query: query,
        );
      }

      // Convert to retrieved chunks
      final chunks = results
          .map((r) => RetrievedChunk(
                id: r.id,
                text: r.metadata['fullText'] as String? ?? r.text,
                score: r.score,
                documentName: r.documentName,
                sectionHeading: r.sectionHeading,
                pageNumber: r.pageNumber,
              ))
          .toList();

      final duration = DateTime.now().difference(startTime);
      Logger.debug(
          '   ✅ Retrieved ${chunks.length} chunks in ${duration.inMilliseconds}ms');

      return RetrievalResult(
        success: true,
        chunks: chunks,
        query: query,
        durationMs: duration.inMilliseconds,
      );
    } catch (e) {
      Logger.error('❌ Retrieval failed: $e');
      return RetrievalResult(
        success: false,
        chunks: [],
        error: e.toString(),
      );
    }
  }

  /// Build grounded context string for Claude
  ///
  /// Combines retrieved chunks into a formatted context for flashcard generation
  String buildContextForGeneration(List<RetrievedChunk> chunks) {
    if (chunks.isEmpty) return '';

    final buffer = StringBuffer();
    buffer.writeln('=== RETRIEVED SOURCE CONTENT ===');
    buffer.writeln('(Use ONLY this content to generate flashcards)\n');

    for (var i = 0; i < chunks.length; i++) {
      final chunk = chunks[i];
      buffer.writeln(
          '--- Source ${i + 1} (Score: ${chunk.score.toStringAsFixed(2)}) ---');
      if (chunk.sectionHeading.isNotEmpty) {
        buffer.writeln('Section: ${chunk.sectionHeading}');
      }
      buffer.writeln(chunk.text);
      buffer.writeln();
    }

    buffer.writeln('=== END SOURCE CONTENT ===\n');
    buffer.writeln(
        'CRITICAL: Generate flashcards ONLY from the source content above.');
    buffer.writeln('Do NOT use any external knowledge.');

    return buffer.toString();
  }

  /// Retrieve context and build generation prompt in one call
  ///
  /// Convenience method for flashcard generation pipeline
  Future<GenerationContext> getGenerationContext({
    required String topic,
    required String documentId,
    int topK = 10,
    double minScore = 0.5,
  }) async {
    final retrieval = await retrieveContext(
      query: topic,
      documentId: documentId,
      topK: topK,
      minScore: minScore,
    );

    if (!retrieval.success || retrieval.chunks.isEmpty) {
      return GenerationContext(
        success: false,
        contextText: '',
        chunkCount: 0,
        error: retrieval.error ?? 'No relevant content found',
      );
    }

    final contextText = buildContextForGeneration(retrieval.chunks);

    return GenerationContext(
      success: true,
      contextText: contextText,
      chunkCount: retrieval.chunks.length,
      totalScore: retrieval.chunks.fold<double>(0.0, (sum, c) => sum + c.score),
      chunks: retrieval.chunks,
    );
  }

  /// Check if a document is indexed
  Future<bool> isDocumentIndexed(String documentId) async {
    if (!_isInitialized) return false;

    try {
      final namespace = _getNamespace(documentId);
      final stats = await _pineconeService.getNamespaceStats(namespace);
      return stats != null && stats.vectorCount > 0;
    } catch (e) {
      return false;
    }
  }

  /// Delete document index
  Future<void> deleteDocumentIndex(String documentId) async {
    if (!_isInitialized) return;

    final namespace = _getNamespace(documentId);
    await _pineconeService.deleteNamespace(namespace);
    Logger.info('🗑️ Deleted index for document: $documentId');
  }

  /// Get namespace for a document
  String _getNamespace(String documentId) => 'flashcard_$documentId';

  /// Dispose resources
  void dispose() {
    _embeddingService.clearCache();
    _pineconeService.dispose();
    _isInitialized = false;
  }
}

// =========================================================================
// RESULT CLASSES
// =========================================================================

/// Result of document indexing
class IndexingResult {
  final bool success;
  final int chunkCount;
  final String? documentId;
  final String? namespace;
  final int? durationMs;
  final String? error;

  IndexingResult({
    required this.success,
    required this.chunkCount,
    this.documentId,
    this.namespace,
    this.durationMs,
    this.error,
  });

  @override
  String toString() => success
      ? 'IndexingResult(chunks: $chunkCount, duration: ${durationMs}ms)'
      : 'IndexingResult(error: $error)';
}

/// Result of context retrieval
class RetrievalResult {
  final bool success;
  final List<RetrievedChunk> chunks;
  final String? query;
  final int? durationMs;
  final String? error;

  RetrievalResult({
    required this.success,
    required this.chunks,
    this.query,
    this.durationMs,
    this.error,
  });

  /// Combined text of all chunks
  String get combinedText => chunks.map((c) => c.text).join('\n\n');

  /// Average relevance score
  double get averageScore => chunks.isEmpty
      ? 0
      : chunks.fold(0.0, (sum, c) => sum + c.score) / chunks.length;
}

/// A single retrieved chunk
class RetrievedChunk {
  final String id;
  final String text;
  final double score;
  final String documentName;
  final String sectionHeading;
  final int pageNumber;

  RetrievedChunk({
    required this.id,
    required this.text,
    required this.score,
    required this.documentName,
    required this.sectionHeading,
    required this.pageNumber,
  });

  @override
  String toString() =>
      'RetrievedChunk(score: ${score.toStringAsFixed(2)}, section: $sectionHeading)';
}

/// Context prepared for flashcard generation
class GenerationContext {
  final bool success;
  final String contextText;
  final int chunkCount;
  final double? totalScore;
  final List<RetrievedChunk>? chunks;
  final String? error;

  GenerationContext({
    required this.success,
    required this.contextText,
    required this.chunkCount,
    this.totalScore,
    this.chunks,
    this.error,
  });

  /// Check if we have sufficient context for generation
  bool get hasSufficientContext => success && chunkCount >= 2;
}
