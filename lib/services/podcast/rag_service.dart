import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert'; // For JSON parsing
import '../../config/ai_config.dart';

/// RAG (Retrieval-Augmented Generation) Service for Podcast Generation
///
/// Implements NotebookLM-style semantic search and context retrieval:
/// 1. Semantic chunking of documents
/// 2. Vector embeddings generation (Gemini text-embedding-004)
/// 3. Vector storage in Firestore
/// 4. Semantic search for relevant context
/// 5. Context-aware script generation
class RAGService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final String _geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? '';

  late final GenerativeModel _embeddingModel;

  // Constants for chunking (NotebookLM-optimized)
  static const int maxChunkSize = 400; // ~400 tokens (NotebookLM: 200-500)
  static const int chunkOverlap = 75; // 75 token overlap (NotebookLM: 50-100)
  static const int minChunkSize = 100; // Minimum chunk size

  // Batch processing for speed
  static const int embeddingBatchSize = 50; // Process 50 chunks in parallel
  static const int firestoreBatchSize = 500; // Firestore batch limit

  RAGService() {
    if (_geminiApiKey.isNotEmpty) {
      // Initialize Gemini embedding model from config
      _embeddingModel = GenerativeModel(
        model: AIConfig.geminiEmbeddingModel, // Use config embedding model
        apiKey: _geminiApiKey,
      );
    }
  }

  /// Main RAG pipeline: Process documents and prepare for retrieval
  /// OPTIMIZED: Parallel chunking and batch embedding for maximum speed
  Future<String> processDocumentsWithRAG({
    required List<String> documents,
    required List<String> documentNames,
    required String sessionId,
  }) async {
    try {
      print(
          '� Starting SPEED-OPTIMIZED RAG pipeline for ${documents.length} documents...');
      final startTime = DateTime.now();

      // Step 1: PARALLEL semantic chunking (all documents at once)
      print('📄 Chunking all documents in parallel...');
      final chunkingFutures = <Future<List<DocumentChunk>>>[];
      for (var i = 0; i < documents.length; i++) {
        chunkingFutures.add(
          chunkDocumentSemantics(
            documents[i],
            documentName: documentNames[i],
            documentIndex: i,
          ),
        );
      }

      final chunkLists = await Future.wait(chunkingFutures);
      final allChunks = chunkLists.expand((list) => list).toList();
      print('✅ Created ${allChunks.length} semantic chunks in parallel');

      // Step 2: PARALLEL embedding generation (batch processing)
      print('🧠 Generating embeddings in batches of $embeddingBatchSize...');
      final chunksWithEmbeddings = await generateEmbeddingsParallel(allChunks);
      print('✅ Generated ${chunksWithEmbeddings.length} embeddings');

      // Step 3: BATCH store in Firestore (write 500 at a time)
      print('💾 Storing in Firestore in batches...');
      await storeInVectorDBBatched(chunksWithEmbeddings, sessionId);
      print('✅ Stored in Firestore vector collection');

      final duration = DateTime.now().difference(startTime);
      print('⚡ RAG pipeline completed in ${duration.inSeconds}s');

      return sessionId;
    } catch (e) {
      print('❌ RAG pipeline error: $e');
      rethrow;
    }
  }

  /// Chunk document into semantic segments
  Future<List<DocumentChunk>> chunkDocumentSemantics(
    String text, {
    required String documentName,
    required int documentIndex,
  }) async {
    final chunks = <DocumentChunk>[];

    // Split into paragraphs first (preserve semantic boundaries)
    final paragraphs = text
        .split(RegExp(r'\n\s*\n'))
        .map((p) => p.trim())
        .where((p) => p.isNotEmpty)
        .toList();

    String currentChunk = '';
    int chunkIndex = 0;

    for (final paragraph in paragraphs) {
      // If adding this paragraph would exceed max size, save current chunk
      if ((currentChunk.length + paragraph.length) > maxChunkSize &&
          currentChunk.isNotEmpty) {
        chunks.add(DocumentChunk(
          id: '${documentIndex}_$chunkIndex',
          text: currentChunk.trim(),
          documentName: documentName,
          documentIndex: documentIndex,
          chunkIndex: chunkIndex,
          startPosition: text.indexOf(currentChunk),
          endPosition: text.indexOf(currentChunk) + currentChunk.length,
        ));

        // Start new chunk with overlap
        final words = currentChunk.split(' ');
        final overlapWords =
            words.length > 30 ? words.sublist(words.length - 30).join(' ') : '';
        currentChunk = '$overlapWords\n\n$paragraph';
        chunkIndex++;
      } else {
        // Add paragraph to current chunk
        currentChunk += (currentChunk.isEmpty ? '' : '\n\n') + paragraph;
      }
    }

    // Add final chunk
    if (currentChunk.isNotEmpty && currentChunk.length >= minChunkSize) {
      chunks.add(DocumentChunk(
        id: '${documentIndex}_$chunkIndex',
        text: currentChunk.trim(),
        documentName: documentName,
        documentIndex: documentIndex,
        chunkIndex: chunkIndex,
        startPosition: text.indexOf(currentChunk),
        endPosition: text.indexOf(currentChunk) + currentChunk.length,
      ));
    }

    return chunks;
  }

  /// Generate embeddings for chunks using Gemini (PARALLEL & BATCHED)
  Future<List<DocumentChunkWithEmbedding>> generateEmbeddingsParallel(
    List<DocumentChunk> chunks,
  ) async {
    final chunksWithEmbeddings = <DocumentChunkWithEmbedding>[];

    // Process in LARGE batches with parallel requests for maximum speed
    for (var i = 0; i < chunks.length; i += embeddingBatchSize) {
      final batch = chunks.skip(i).take(embeddingBatchSize).toList();

      print(
          '  Processing embedding batch ${i ~/ embeddingBatchSize + 1}/${(chunks.length / embeddingBatchSize).ceil()} (${batch.length} chunks)');

      // PARALLEL: Process all chunks in batch simultaneously
      final futures = batch.map((chunk) async {
        try {
          final result = await _embeddingModel.embedContent(
            Content.text(chunk.text),
          );

          if (result.embedding.values.isNotEmpty) {
            return DocumentChunkWithEmbedding(
              chunk: chunk,
              embedding: result.embedding.values,
            );
          }
        } catch (e) {
          print('⚠️ Failed to generate embedding for chunk ${chunk.id}: $e');
        }
        return null;
      }).toList();

      final results = await Future.wait(futures);
      chunksWithEmbeddings
          .addAll(results.whereType<DocumentChunkWithEmbedding>());

      // Small delay only between batches (not within batches)
      if (i + embeddingBatchSize < chunks.length) {
        await Future.delayed(
            const Duration(milliseconds: 100)); // Minimal delay
      }
    }

    return chunksWithEmbeddings;
  }

  /// Store chunks with embeddings in Firestore (BATCHED WRITES)
  Future<void> storeInVectorDBBatched(
    List<DocumentChunkWithEmbedding> chunks,
    String sessionId,
  ) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    // Firestore allows max 500 operations per batch
    for (var i = 0; i < chunks.length; i += firestoreBatchSize) {
      final batch = _firestore.batch();
      final batchChunks = chunks.skip(i).take(firestoreBatchSize).toList();

      for (final chunkWithEmbedding in batchChunks) {
        final docRef = _firestore
            .collection('podcast_rag_vectors')
            .doc('$sessionId-${chunkWithEmbedding.chunk.id}');

        batch.set(docRef, {
          'userId': userId,
          'sessionId': sessionId,
          'chunkId': chunkWithEmbedding.chunk.id,
          'text': chunkWithEmbedding.chunk.text,
          'documentName': chunkWithEmbedding.chunk.documentName,
          'documentIndex': chunkWithEmbedding.chunk.documentIndex,
          'chunkIndex': chunkWithEmbedding.chunk.chunkIndex,
          'embedding': chunkWithEmbedding.embedding,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
      print(
          '  Stored batch ${i ~/ firestoreBatchSize + 1}/${(chunks.length / firestoreBatchSize).ceil()} (${batchChunks.length} chunks)');
    }
  }

  /// Retrieve relevant chunks using semantic search with RERANKING
  /// Returns top-K most relevant chunks with confidence scores
  Future<List<RerankedChunk>> retrieveAndRerankChunks({
    required String query,
    required String sessionId,
    int topK = 10,
    int retrieveK = 30, // Retrieve more, then rerank
  }) async {
    try {
      print('🔍 Retrieving and reranking chunks for query...');

      // Step 1: Generate embedding for query
      final queryResult = await _embeddingModel.embedContent(
        Content.text(query),
      );

      if (queryResult.embedding.values.isEmpty) {
        throw Exception('Failed to generate query embedding');
      }

      final queryEmbedding = queryResult.embedding.values;

      // Step 2: Retrieve all chunks for this session (cached in Firestore)
      final userId = _auth.currentUser?.uid;
      final snapshot = await _firestore
          .collection('podcast_rag_vectors')
          .where('userId', isEqualTo: userId)
          .where('sessionId', isEqualTo: sessionId)
          .get();

      print('  Found ${snapshot.docs.length} chunks in database');

      // Step 3: PARALLEL similarity calculation
      final scoringFutures = snapshot.docs.map((doc) async {
        final data = doc.data();
        final chunkEmbedding = List<double>.from(data['embedding'] as List);

        // Calculate cosine similarity
        final similarity = _cosineSimilarity(queryEmbedding, chunkEmbedding);

        return (
          chunk: DocumentChunk(
            id: data['chunkId'],
            text: data['text'],
            documentName: data['documentName'],
            documentIndex: data['documentIndex'],
            chunkIndex: data['chunkIndex'],
            startPosition: 0,
            endPosition: 0,
          ),
          score: similarity,
        );
      }).toList();

      final chunksWithScores = await Future.wait(scoringFutures);

      // Step 4: Sort by similarity and take top retrieveK
      chunksWithScores.sort((a, b) => b.score.compareTo(a.score));
      final topCandidates = chunksWithScores.take(retrieveK).toList();

      print('  Retrieved top $retrieveK candidates');

      // Step 5: RERANK using Gemini for contextual relevance
      print('  Reranking for contextual relevance...');
      final reranked = await _rerankWithGemini(query, topCandidates, topK);

      print('✅ Retrieved and reranked top $topK chunks');

      return reranked;
    } catch (e) {
      print('❌ Error retrieving relevant chunks: $e');
      rethrow;
    }
  }

  /// Rerank chunks using Gemini for better contextual understanding
  Future<List<RerankedChunk>> _rerankWithGemini(
    String query,
    List<({DocumentChunk chunk, double score})> candidates,
    int topK,
  ) async {
    final reranked = <RerankedChunk>[];

    // Build prompt for batch reranking (faster than one-by-one)
    final chunksText = candidates.asMap().entries.map((e) {
      return 'CHUNK ${e.key + 1}:\n${e.value.chunk.text}\n';
    }).join('\n---\n');

    final prompt = '''Rate how relevant each chunk is to the query.

QUERY: "$query"

CHUNKS:
$chunksText

TASK: For each chunk, provide a relevance score from 0.0 to 1.0.
- 1.0 = Perfectly answers the query
- 0.5 = Somewhat relevant
- 0.0 = Not relevant at all

Return ONLY a JSON array of numbers, one per chunk:
[0.95, 0.87, 0.42, ...]''';

    try {
      // Use Gemini model for reranking
      final model = GenerativeModel(
        model: 'gemini-1.5-flash', // ✅ FIX: Use stable model for scoring
        apiKey: _geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.1, // Low temperature for consistent scoring
          maxOutputTokens: 500,
        ),
      );

      final response = await model.generateContent([Content.text(prompt)]);
      final scoresText = response.text?.trim() ?? '[]';

      // Parse scores
      final scoresJson = scoresText
          .replaceAll(RegExp(r'```json\s*'), '')
          .replaceAll(RegExp(r'```\s*'), '')
          .trim();

      final scores = List<double>.from(jsonDecode(scoresJson) as List);

      // Combine vector score with Gemini rerank score
      for (var i = 0; i < candidates.length && i < scores.length; i++) {
        final vectorScore = candidates[i].score;
        final rerankScore = scores[i];

        // Weighted average: 40% vector, 60% rerank
        final finalScore = (vectorScore * 0.4) + (rerankScore * 0.6);

        reranked.add(RerankedChunk(
          chunk: candidates[i].chunk,
          vectorScore: vectorScore,
          rerankScore: rerankScore,
          finalScore: finalScore,
        ));
      }
    } catch (e) {
      print('⚠️ Reranking failed, falling back to vector scores: $e');
      // Fallback: use vector scores only
      for (final candidate in candidates) {
        reranked.add(RerankedChunk(
          chunk: candidate.chunk,
          vectorScore: candidate.score,
          rerankScore: candidate.score,
          finalScore: candidate.score,
        ));
      }
    }

    // Sort by final score and return top K
    reranked.sort((a, b) => b.finalScore.compareTo(a.finalScore));
    return reranked.take(topK).toList();
  }

  /// DEPRECATED: Use retrieveAndRerankChunks instead
  Future<List<DocumentChunk>> retrieveRelevantChunks({
    required String query,
    required String sessionId,
    int topK = 5,
  }) async {
    final reranked = await retrieveAndRerankChunks(
      query: query,
      sessionId: sessionId,
      topK: topK,
    );
    return reranked.map((r) => r.chunk).toList();
  }

  /// Calculate cosine similarity between two vectors
  double _cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length) return 0.0;

    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (var i = 0; i < a.length; i++) {
      dotProduct += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }

    if (normA == 0 || normB == 0) return 0.0;

    return dotProduct / (sqrt(normA) * sqrt(normB));
  }

  double sqrt(double value) => value <= 0 ? 0 : _sqrtNewton(value);

  double _sqrtNewton(double value) {
    double guess = value / 2;
    for (var i = 0; i < 10; i++) {
      guess = (guess + value / guess) / 2;
    }
    return guess;
  }

  /// Clean up RAG data for a session
  Future<void> cleanupSession(String sessionId) async {
    final userId = _auth.currentUser?.uid;
    final snapshot = await _firestore
        .collection('podcast_rag_vectors')
        .where('userId', isEqualTo: userId)
        .where('sessionId', isEqualTo: sessionId)
        .get();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}

/// Document chunk model
class DocumentChunk {
  final String id;
  final String text;
  final String documentName;
  final int documentIndex;
  final int chunkIndex;
  final int startPosition;
  final int endPosition;

  DocumentChunk({
    required this.id,
    required this.text,
    required this.documentName,
    required this.documentIndex,
    required this.chunkIndex,
    required this.startPosition,
    required this.endPosition,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'documentName': documentName,
        'documentIndex': documentIndex,
        'chunkIndex': chunkIndex,
        'startPosition': startPosition,
        'endPosition': endPosition,
      };
}

/// Document chunk with embedding
class DocumentChunkWithEmbedding {
  final DocumentChunk chunk;
  final List<double> embedding;

  DocumentChunkWithEmbedding({
    required this.chunk,
    required this.embedding,
  });
}

/// Reranked chunk with multiple relevance scores
class RerankedChunk {
  final DocumentChunk chunk;
  final double vectorScore; // Cosine similarity score
  final double rerankScore; // Gemini rerank score
  final double finalScore; // Combined score (weighted)

  RerankedChunk({
    required this.chunk,
    required this.vectorScore,
    required this.rerankScore,
    required this.finalScore,
  });

  @override
  String toString() => 'RerankedChunk(doc: ${chunk.documentName}, '
      'vector: ${vectorScore.toStringAsFixed(3)}, '
      'rerank: ${rerankScore.toStringAsFixed(3)}, '
      'final: ${finalScore.toStringAsFixed(3)})';
}
