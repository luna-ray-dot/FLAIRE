import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'vector_store_service.dart';
import 'enhanced_chunking_service.dart';
import 'reranking_service.dart';
import 'knowledge_extraction_service.dart';

/// Enterprise-grade RAG-Based Script Generation Service
///
/// Features:
/// - Full RAG pipeline integration (vector search → rerank → generate)
/// - Multiple podcast styles (deep-dive, summary, critique, debate)
/// - Inline citations with source attribution
/// - Knowledge graph integration for entity awareness
/// - Natural dialogue with reactions and questions
/// - Context-aware prompts per style
/// - Comprehensive error handling
class RAGScriptGenerationService {
  // Services
  final VectorStoreService _vectorStore;
  final RerankingService _rerankingService;
  final KnowledgeExtractionService? _knowledgeService;

  // Gemini model for script generation
  late final GenerativeModel _model;

  // API key
  final String _apiKey;

  // Generation configuration
  static const int defaultTopK = 10;
  static const int retrieveK = 30; // Retrieve 30, rerank to 10
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 2);

  RAGScriptGenerationService({
    required VectorStoreService vectorStore,
    required RerankingService rerankingService,
    KnowledgeExtractionService? knowledgeService,
    String? apiKey,
  })  : _vectorStore = vectorStore,
        _rerankingService = rerankingService,
        _knowledgeService = knowledgeService,
        _apiKey = apiKey ?? dotenv.env['GEMINI_API_KEY']! {
    _model = GenerativeModel(
      model: 'gemini-1.5-flash', // ✅ FIX: Use stable model
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.8, // Creative but controlled
        topK: 40,
        topP: 0.95,
        maxOutputTokens: 16384,
      ),
    );

    print('✅ RAGScriptGenerationService initialized');
  }

  /// Generate podcast script using RAG pipeline
  ///
  /// This is the main entry point for NotebookLM-quality script generation.
  Future<PodcastScript> generateScript({
    required String sessionId,
    required String userId,
    required String focus,
    required PodcastStyle style,
    required Duration targetDuration,
    List<String>? emphasizeTopics,
    void Function(String stage, double progress)? onProgress,
  }) async {
    print('\n🎙️  Generating RAG-based podcast script');
    print('   Session: $sessionId');
    print('   Style: ${style.name}');
    print('   Focus: "$focus"');
    print('   Duration: ${targetDuration.inMinutes} minutes');

    final startTime = DateTime.now();

    try {
      // Step 1: Generate query embedding
      onProgress?.call('Generating query embedding', 0.1);
      print('   Step 1: Generating query embedding...');

      final queryEmbedding = await _generateQueryEmbedding(focus);

      // Step 2: Vector search (retrieve top 30 candidates)
      onProgress?.call('Searching vector database', 0.2);
      print('   Step 2: Vector search (top $retrieveK)...');

      final candidates = await _vectorSearch(
        queryEmbedding: queryEmbedding,
        namespace: 'user-$userId-session-$sessionId',
        topK: retrieveK,
      );

      if (candidates.isEmpty) {
        throw ScriptGenerationException(
          'No relevant content found. Please ensure documents are properly indexed.',
        );
      }

      print('   Found ${candidates.length} candidates');

      // Step 3: Rerank candidates (top 30 → top 10)
      onProgress?.call('Reranking for relevance', 0.4);
      print('   Step 3: Reranking to top $defaultTopK...');

      final rerankedChunks = await _rerankingService.rerank(
        query: focus,
        candidates: candidates,
        topN: defaultTopK,
      );

      print('   Top ${rerankedChunks.length} chunks selected');

      // Step 4: Build context with citations
      onProgress?.call('Building context', 0.5);
      print('   Step 4: Building context with citations...');

      final context = _buildContextWithCitations(rerankedChunks);

      // Step 5: Extract key entities (if knowledge service available)
      List<Entity>? keyEntities;
      if (_knowledgeService != null) {
        onProgress?.call('Extracting key entities', 0.6);
        print('   Step 5: Extracting key entities...');

        try {
          final chunks = rerankedChunks.map((r) => r.chunk).toList();
          keyEntities = await _knowledgeService!.extractEntities(
            chunks: chunks,
          );
          print('   Found ${keyEntities.length} entities');
        } catch (e) {
          print('   ⚠️  Entity extraction failed: $e');
        }
      }

      // Step 6: Generate script based on style
      onProgress?.call('Generating script', 0.7);
      print('   Step 6: Generating ${style.name} script...');

      final script = await _generateScriptFromContext(
        context: context,
        focus: focus,
        style: style,
        targetDuration: targetDuration,
        keyEntities: keyEntities,
        emphasizeTopics: emphasizeTopics,
      );

      final duration = DateTime.now().difference(startTime);

      onProgress?.call('Complete', 1.0);
      print('   ✅ Script generated in ${duration.inSeconds}s');
      print('   Exchanges: ${script.exchanges.length}');
      print(
          '   Estimated duration: ${script.estimatedDuration.inMinutes}m ${script.estimatedDuration.inSeconds % 60}s');

      return script;
    } catch (e, stackTrace) {
      print('   ❌ Script generation failed: $e');
      print('   Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Generate query embedding
  Future<List<double>> _generateQueryEmbedding(String query) async {
    // Use the same embedding model as document indexing
    final embeddingModel = GenerativeModel(
      model: 'text-embedding-004',
      apiKey: _apiKey,
    );

    final result = await embeddingModel.embedContent(Content.text(query));
    return result.embedding.values;
  }

  /// Vector search for relevant chunks
  Future<List<ChunkWithScore>> _vectorSearch({
    required List<double> queryEmbedding,
    required String namespace,
    required int topK,
  }) async {
    final matches = await _vectorStore.query(
      queryVector: queryEmbedding,
      namespace: namespace,
      topK: topK,
      includeMetadata: true,
    );

    // Convert VectorMatch to ChunkWithScore
    return matches.map((match) {
      final chunk = DocumentChunk.fromJson(match.metadata!);
      return ChunkWithScore(chunk: chunk, score: match.score);
    }).toList();
  }

  /// Build context with citations
  String _buildContextWithCitations(List<RerankedChunk> chunks) {
    final buffer = StringBuffer();

    for (var i = 0; i < chunks.length; i++) {
      final chunk = chunks[i];

      buffer.writeln('CHUNK ${i + 1}:');
      buffer.writeln(chunk.citation);
      buffer.writeln('Relevance Score: ${chunk.finalScore.toStringAsFixed(3)}');
      buffer.writeln('---');
      buffer.writeln(chunk.chunk.text);
      buffer.writeln('');
      buffer.writeln('═' * 80);
      buffer.writeln('');
    }

    return buffer.toString();
  }

  /// Generate script from context
  Future<PodcastScript> _generateScriptFromContext({
    required String context,
    required String focus,
    required PodcastStyle style,
    required Duration targetDuration,
    List<Entity>? keyEntities,
    List<String>? emphasizeTopics,
  }) async {
    // Build prompt based on style
    final prompt = _buildPromptForStyle(
      style: style,
      context: context,
      focus: focus,
      targetDuration: targetDuration,
      keyEntities: keyEntities,
      emphasizeTopics: emphasizeTopics,
    );

    // Generate script with retry logic
    for (var attempt = 0; attempt < maxRetries; attempt++) {
      try {
        final response = await _model.generateContent([Content.text(prompt)]);

        if (response.text == null || response.text!.trim().isEmpty) {
          throw ScriptGenerationException('Empty response from model');
        }

        // Parse script from JSON
        final script = _parseScript(response.text!, style, targetDuration);

        return script;
      } catch (e) {
        if (attempt < maxRetries - 1) {
          print(
              '   ⚠️  Generation attempt ${attempt + 1}/$maxRetries failed: $e');
          await Future.delayed(retryDelay * (attempt + 1));
          continue;
        }

        throw ScriptGenerationException('Failed to generate script: $e');
      }
    }

    throw ScriptGenerationException('Max retries exceeded');
  }

  /// Build prompt for specific style
  String _buildPromptForStyle({
    required PodcastStyle style,
    required String context,
    required String focus,
    required Duration targetDuration,
    List<Entity>? keyEntities,
    List<String>? emphasizeTopics,
  }) {
    // Calculate target word count (150 words per minute of speech)
    final targetWords = targetDuration.inMinutes * 150;

    // Build entity context
    final entityContext = keyEntities != null && keyEntities.isNotEmpty
        ? '\n\nKEY ENTITIES MENTIONED:\n${keyEntities.take(10).map((e) => '- ${e.text} (${e.type.name}): ${e.context}').join('\n')}'
        : '';

    // Build emphasis context
    final emphasisContext = emphasizeTopics != null &&
            emphasizeTopics.isNotEmpty
        ? '\n\nTOPICS TO EMPHASIZE:\n${emphasizeTopics.map((t) => '- $t').join('\n')}'
        : '';

    final basePrompt =
        '''Create an engaging podcast conversation between two hosts.

FOCUS:
"$focus"

SOURCE MATERIAL (with citations):
$context$entityContext$emphasisContext

TARGET LENGTH: ~$targetWords words (${targetDuration.inMinutes} minutes)

CRITICAL RULES:
1. ONLY use information from the provided sources above
2. Include inline citations: "According to [Source: Document, Section, Page X]..."
3. Make it conversational with natural dialogue:
   - Natural reactions ("Wow!", "That's fascinating!", "Hold on...")
   - Follow-up questions ("So what does that mean for...", "Can you elaborate...")
   - Smooth transitions between topics
   - Light humor when appropriate (but stay professional)
   - Occasional disagreements or different perspectives
4. Cite sources frequently (every major claim)
5. Use simple language (avoid jargon without explanation)
6. Include verbal cues: pauses [PAUSE], emphasis *word*, laughter [LAUGHS]

HOST PROFILES:
- Host A: ${_getHostAProfile(style)}
- Host B: ${_getHostBProfile(style)}

''';

    // Style-specific instructions
    switch (style) {
      case PodcastStyle.deepDive:
        return '''$basePrompt

DEEP-DIVE STYLE:
- Thorough exploration of technical details
- Break down complex concepts step-by-step
- Examine multiple perspectives
- Discuss implications and edge cases
- Go beyond surface-level understanding
- Ask probing questions about "why" and "how"

Host A leads with deep technical explanations.
Host B asks clarifying questions and challenges assumptions.

Return ONLY a JSON array of exchanges:
[
  {"host": "A", "text": "Welcome! Today we're diving deep into..."},
  {"host": "B", "text": "This sounds complex. Can you break that down?"},
  ...
]''';

      case PodcastStyle.summary:
        return '''$basePrompt

SUMMARY STYLE:
- High-level overview, hitting main points
- Clear and concise explanations
- Focus on key takeaways
- Perfect for busy listeners
- Avoid unnecessary details
- Keep it moving forward

Host A presents information clearly and concisely.
Host B ensures clarity and asks for summaries.

Return ONLY a JSON array of exchanges:
[
  {"host": "A", "text": "Let's quickly cover the main points..."},
  {"host": "B", "text": "So the key takeaway is..."},
  ...
]''';

      case PodcastStyle.critique:
        return '''$basePrompt

CRITIQUE STYLE:
- Analyze strengths and weaknesses
- Question assumptions and methodology
- Identify gaps in logic or evidence
- Consider counterarguments
- Balanced assessment (not just negative)
- Evidence-based critique

Host A presents the material objectively.
Host B critically analyzes, playing devil's advocate.

Return ONLY a JSON array of exchanges:
[
  {"host": "A", "text": "The research claims that..."},
  {"host": "B", "text": "But wait, there's a problem with that assumption..."},
  ...
]''';

      case PodcastStyle.debate:
        return '''$basePrompt

DEBATE STYLE:
- Present multiple perspectives on the topic
- Respectful disagreement between hosts
- Evidence-based arguments from both sides
- Find common ground where possible
- Acknowledge valid points from opposing view
- Conclude with synthesis

Host A argues one perspective (based on sources).
Host B argues counter-perspective (also based on sources).

Return ONLY a JSON array of exchanges:
[
  {"host": "A", "text": "I believe the evidence shows..."},
  {"host": "B", "text": "I respectfully disagree. The data actually suggests..."},
  ...
]''';
    }
  }

  /// Get Host A profile for style
  String _getHostAProfile(PodcastStyle style) {
    switch (style) {
      case PodcastStyle.deepDive:
        return 'Technical expert who explains deeply, patient teacher';
      case PodcastStyle.summary:
        return 'Clear communicator, synthesizes information efficiently';
      case PodcastStyle.critique:
        return 'Objective presenter, research-focused';
      case PodcastStyle.debate:
        return 'Passionate advocate for Position A, evidence-driven';
    }
  }

  /// Get Host B profile for style
  String _getHostBProfile(PodcastStyle style) {
    switch (style) {
      case PodcastStyle.deepDive:
        return 'Curious questioner, challenges for deeper understanding';
      case PodcastStyle.summary:
        return 'Ensures clarity, asks for concise summaries';
      case PodcastStyle.critique:
        return 'Critical thinker, devil\'s advocate, questions everything';
      case PodcastStyle.debate:
        return 'Thoughtful advocate for Position B, seeks common ground';
    }
  }

  /// Parse script from JSON response
  PodcastScript _parseScript(
    String jsonText,
    PodcastStyle style,
    Duration targetDuration,
  ) {
    // Extract JSON array from response
    jsonText = jsonText.trim();

    // Remove markdown formatting
    if (jsonText.startsWith('```json')) {
      jsonText = jsonText.substring(7);
    } else if (jsonText.startsWith('```')) {
      jsonText = jsonText.substring(3);
    }
    if (jsonText.endsWith('```')) {
      jsonText = jsonText.substring(0, jsonText.length - 3);
    }

    jsonText = jsonText.trim();

    // Find JSON array
    final arrayStart = jsonText.indexOf('[');
    final arrayEnd = jsonText.lastIndexOf(']');

    if (arrayStart == -1 || arrayEnd == -1) {
      throw ScriptGenerationException('Invalid JSON format: no array found');
    }

    jsonText = jsonText.substring(arrayStart, arrayEnd + 1);

    // Parse JSON
    final data = jsonDecode(jsonText) as List;

    // Convert to exchanges
    final exchanges = <ScriptExchange>[];
    var totalWords = 0;

    for (final item in data) {
      if (item is! Map<String, dynamic>) continue;

      final host = item['host'] as String?;
      final text = item['text'] as String?;

      if (host == null || text == null) continue;

      // Count words
      final words = text.split(RegExp(r'\s+')).length;
      totalWords += words;

      exchanges.add(ScriptExchange(
        host: host,
        text: text,
      ));
    }

    // Estimate duration (150 words per minute)
    final estimatedMinutes = totalWords / 150.0;
    final estimatedDuration = Duration(
      minutes: estimatedMinutes.floor(),
      seconds: ((estimatedMinutes % 1) * 60).round(),
    );

    return PodcastScript(
      style: style,
      exchanges: exchanges,
      targetDuration: targetDuration,
      estimatedDuration: estimatedDuration,
      wordCount: totalWords,
    );
  }
}

/// Podcast style enum
enum PodcastStyle {
  deepDive, // Thorough exploration
  summary, // Quick overview
  critique, // Critical analysis
  debate, // Multiple perspectives
}

/// Podcast script
class PodcastScript {
  final PodcastStyle style;
  final List<ScriptExchange> exchanges;
  final Duration targetDuration;
  final Duration estimatedDuration;
  final int wordCount;

  const PodcastScript({
    required this.style,
    required this.exchanges,
    required this.targetDuration,
    required this.estimatedDuration,
    required this.wordCount,
  });

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
        'style': style.name,
        'exchanges': exchanges.map((e) => e.toJson()).toList(),
        'targetDuration': targetDuration.inSeconds,
        'estimatedDuration': estimatedDuration.inSeconds,
        'wordCount': wordCount,
      };

  /// Get full script text
  String get fullText {
    return exchanges.map((e) => 'Host ${e.host}: ${e.text}').join('\n\n');
  }

  @override
  String toString() {
    return 'PodcastScript('
        'style: ${style.name}, '
        'exchanges: ${exchanges.length}, '
        'words: $wordCount, '
        'duration: ${estimatedDuration.inMinutes}m)';
  }
}

/// Script exchange (one line of dialogue)
class ScriptExchange {
  final String host; // 'A' or 'B'
  final String text;

  const ScriptExchange({
    required this.host,
    required this.text,
  });

  Map<String, dynamic> toJson() => {
        'host': host,
        'text': text,
      };

  @override
  String toString() => 'Host $host: $text';
}

/// Script generation exception
class ScriptGenerationException implements Exception {
  final String message;

  const ScriptGenerationException(this.message);

  @override
  String toString() => 'ScriptGenerationException: $message';
}
