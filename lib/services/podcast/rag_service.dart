import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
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

  // Constants for chunking
  static const int maxChunkSize = 1000; // ~1000 tokens
  static const int chunkOverlap = 200; // Overlap for context preservation
  static const int minChunkSize = 100; // Minimum chunk size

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
  Future<String> processDocumentsWithRAG({
    required List<String> documents,
    required List<String> documentNames,
    required String sessionId,
  }) async {
    try {
      print('🔍 Starting RAG pipeline for ${documents.length} documents...');

      // Step 1: Semantic chunking
      final allChunks = <DocumentChunk>[];
      for (var i = 0; i < documents.length; i++) {
        print(
            '📄 Chunking document ${i + 1}/${documents.length}: ${documentNames[i]}');
        final chunks = await chunkDocumentSemantics(
          documents[i],
          documentName: documentNames[i],
          documentIndex: i,
        );
        allChunks.addAll(chunks);
      }
      print('✅ Created ${allChunks.length} semantic chunks');

      // Step 2: Generate embeddings
      print('🧠 Generating embeddings...');
      final chunksWithEmbeddings = await generateEmbeddings(allChunks);
      print('✅ Generated ${chunksWithEmbeddings.length} embeddings');

      // Step 3: Store in Firestore vector collection
      print('💾 Storing in vector database...');
      await storeInVectorDB(chunksWithEmbeddings, sessionId);
      print('✅ Stored in Firestore vector collection');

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

  /// Generate embeddings for chunks using Gemini
  Future<List<DocumentChunkWithEmbedding>> generateEmbeddings(
    List<DocumentChunk> chunks,
  ) async {
    final chunksWithEmbeddings = <DocumentChunkWithEmbedding>[];

    // Process in batches to avoid rate limits
    const batchSize = 10;
    for (var i = 0; i < chunks.length; i += batchSize) {
      final batch = chunks.skip(i).take(batchSize).toList();

      for (final chunk in batch) {
        try {
          // Generate embedding using Gemini
          final result = await _embeddingModel.embedContent(
            Content.text(chunk.text),
          );

          if (result.embedding.values.isNotEmpty) {
            chunksWithEmbeddings.add(DocumentChunkWithEmbedding(
              chunk: chunk,
              embedding: result.embedding.values,
            ));
          }
        } catch (e) {
          print('⚠️ Failed to generate embedding for chunk ${chunk.id}: $e');
        }
      }

      // Small delay to respect rate limits
      if (i + batchSize < chunks.length) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }

    return chunksWithEmbeddings;
  }

  /// Store chunks with embeddings in Firestore
  Future<void> storeInVectorDB(
    List<DocumentChunkWithEmbedding> chunks,
    String sessionId,
  ) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('User not authenticated');

    final batch = _firestore.batch();

    for (final chunkWithEmbedding in chunks) {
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
  }

  /// Retrieve relevant chunks using semantic search
  Future<List<DocumentChunk>> retrieveRelevantChunks({
    required String query,
    required String sessionId,
    int topK = 5,
  }) async {
    try {
      // Generate embedding for query
      final queryResult = await _embeddingModel.embedContent(
        Content.text(query),
      );

      if (queryResult.embedding.values.isEmpty) {
        throw Exception('Failed to generate query embedding');
      }

      final queryEmbedding = queryResult.embedding.values;

      // Retrieve all chunks for this session
      final userId = _auth.currentUser?.uid;
      final snapshot = await _firestore
          .collection('podcast_rag_vectors')
          .where('userId', isEqualTo: userId)
          .where('sessionId', isEqualTo: sessionId)
          .get();

      // Calculate similarity scores
      final chunksWithScores = <({DocumentChunk chunk, double score})>[];

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final chunkEmbedding = List<double>.from(data['embedding'] as List);

        // Calculate cosine similarity
        final similarity = _cosineSimilarity(queryEmbedding, chunkEmbedding);

        chunksWithScores.add((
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
        ));
      }

      // Sort by similarity and take top K
      chunksWithScores.sort((a, b) => b.score.compareTo(a.score));

      return chunksWithScores.take(topK).map((cs) => cs.chunk).toList();
    } catch (e) {
      print('❌ Error retrieving relevant chunks: $e');
      rethrow;
    }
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
