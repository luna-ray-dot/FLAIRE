import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'enhanced_chunking_service.dart';

/// Enterprise-grade Reranking Service
///
/// Features:
/// - Two-stage retrieval (vector search → contextual reranking)
/// - Gemini-based contextual relevance scoring
/// - Batch reranking for performance
/// - Weighted scoring (40% vector + 60% contextual)
/// - Confidence thresholds
/// - Fallback to vector-only if reranking fails
/// - Comprehensive error handling
class RerankingService {
  // Gemini model for reranking
  late final GenerativeModel _model;

  // API key
  final String _apiKey;

  // Scoring weights
  static const double vectorWeight = 0.4;
  static const double contextualWeight = 0.6;

  // Retry configuration
  static const int _maxRetries = 2;
  static const Duration _retryDelay = Duration(seconds: 1);

  // Batch configuration
  static const int _maxCandidatesPerBatch = 30;

  RerankingService({String? apiKey})
      : _apiKey = apiKey ?? dotenv.env['GEMINI_API_KEY']! {
    _model = GenerativeModel(
      model: 'gemini-1.5-flash', // ✅ FIX: Use stable model
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.0, // Zero temperature for consistent scoring
        topK: 1,
        topP: 1.0,
        maxOutputTokens: 2048,
      ),
    );

    print('✅ RerankingService initialized');
  }

  /// Rerank chunks based on query relevance
  ///
  /// Takes top-K candidates from vector search and reranks them
  /// using Gemini's contextual understanding.
  ///
  /// Returns top-N chunks with combined scores.
  Future<List<RerankedChunk>> rerank({
    required String query,
    required List<ChunkWithScore> candidates,
    int topN = 10,
  }) async {
    if (candidates.isEmpty) {
      print('⚠️  No candidates to rerank');
      return [];
    }

    if (candidates.length <= topN) {
      // No need to rerank if we have fewer candidates than desired
      print('ℹ️  Skipping rerank (${candidates.length} ≤ $topN)');
      return candidates
          .map((c) => RerankedChunk(
                chunk: c.chunk,
                vectorScore: c.score,
                rerankScore: c.score,
                finalScore: c.score,
              ))
          .toList();
    }

    print('\n🎯 Reranking ${candidates.length} candidates → top $topN');
    print('   Query: "$query"');

    final startTime = DateTime.now();

    try {
      // Limit candidates to prevent token overflow
      final limitedCandidates =
          candidates.take(_maxCandidatesPerBatch).toList();

      if (limitedCandidates.length < candidates.length) {
        print(
            '   ⚠️  Limited to ${limitedCandidates.length} candidates (token limit)');
      }

      // Get contextual scores from Gemini
      final rerankScores = await _getRerankScores(
        query: query,
        candidates: limitedCandidates,
      );

      // Combine scores
      final reranked = <RerankedChunk>[];
      for (var i = 0; i < limitedCandidates.length; i++) {
        final candidate = limitedCandidates[i];
        final rerankScore = i < rerankScores.length ? rerankScores[i] : 0.0;

        // Weighted combination: 40% vector + 60% contextual
        final finalScore =
            (candidate.score * vectorWeight) + (rerankScore * contextualWeight);

        reranked.add(RerankedChunk(
          chunk: candidate.chunk,
          vectorScore: candidate.score,
          rerankScore: rerankScore,
          finalScore: finalScore,
        ));
      }

      // Sort by final score (descending)
      reranked.sort((a, b) => b.finalScore.compareTo(a.finalScore));

      // Take top N
      final topResults = reranked.take(topN).toList();

      final duration = DateTime.now().difference(startTime);

      print('   ✅ Reranking complete in ${duration.inMilliseconds}ms');
      print('   Top score: ${topResults.first.finalScore.toStringAsFixed(4)} '
          '(vector: ${topResults.first.vectorScore.toStringAsFixed(4)}, '
          'rerank: ${topResults.first.rerankScore.toStringAsFixed(4)})');

      _logScoreDistribution(topResults);

      return topResults;
    } catch (e, stackTrace) {
      print('   ❌ Reranking failed: $e');
      print('   Stack trace: $stackTrace');

      // Fallback: Use vector scores only
      print('   ⚠️  Falling back to vector scores only');
      return _fallbackToVectorScores(candidates, topN);
    }
  }

  /// Get rerank scores from Gemini
  Future<List<double>> _getRerankScores({
    required String query,
    required List<ChunkWithScore> candidates,
  }) async {
    // Build prompt with all candidates
    final chunksText = StringBuffer();
    for (var i = 0; i < candidates.length; i++) {
      final chunk = candidates[i].chunk;
      chunksText.writeln('CHUNK ${i + 1}:');
      chunksText.writeln('Document: ${chunk.documentName}');
      chunksText.writeln('Section: ${chunk.metadata.sectionHeading}');
      chunksText.writeln('Page: ${chunk.metadata.pageNumber}');
      chunksText.writeln('Text: ${_truncateText(chunk.text, 500)}');
      chunksText.writeln('---');
    }

    final prompt =
        '''Rate how relevant each chunk is to the query. Consider semantic meaning, context, and information value.

QUERY:
"$query"

CHUNKS:
$chunksText

Rate each chunk from 0.0 (not relevant) to 1.0 (highly relevant).

Scoring guidelines:
- 0.0-0.3: Not relevant or tangentially related
- 0.4-0.6: Somewhat relevant, provides context
- 0.7-0.8: Relevant, answers part of the query
- 0.9-1.0: Highly relevant, directly answers query

Return ONLY a JSON array of ${candidates.length} numbers:
[0.95, 0.87, 0.42, ...]

No other text. Just the array.''';

    for (var attempt = 0; attempt < _maxRetries; attempt++) {
      try {
        final response = await _model.generateContent([Content.text(prompt)]);

        if (response.text == null || response.text!.trim().isEmpty) {
          throw RerankingException('Empty response from Gemini');
        }

        // Extract JSON array
        final jsonText = _extractJson(response.text!);
        final data = jsonDecode(jsonText);

        if (data is! List) {
          throw RerankingException('Response is not a JSON array');
        }

        // Parse scores
        final scores = <double>[];
        for (final item in data) {
          if (item is num) {
            // Clamp score to [0.0, 1.0]
            final score = (item.toDouble()).clamp(0.0, 1.0);
            scores.add(score);
          }
        }

        if (scores.length != candidates.length) {
          print(
              '   ⚠️  Score count mismatch: expected ${candidates.length}, got ${scores.length}');
          // Pad with zeros if needed
          while (scores.length < candidates.length) {
            scores.add(0.0);
          }
        }

        return scores;
      } catch (e) {
        if (attempt < _maxRetries - 1) {
          print('   ⚠️  Rerank attempt ${attempt + 1}/$_maxRetries failed: $e');
          await Future.delayed(_retryDelay * (attempt + 1));
          continue;
        }

        throw RerankingException('Failed to get rerank scores: $e');
      }
    }

    throw RerankingException('Max retries exceeded');
  }

  /// Fallback to vector scores only
  List<RerankedChunk> _fallbackToVectorScores(
    List<ChunkWithScore> candidates,
    int topN,
  ) {
    return candidates
        .take(topN)
        .map((c) => RerankedChunk(
              chunk: c.chunk,
              vectorScore: c.score,
              rerankScore: c.score, // Use vector score as fallback
              finalScore: c.score,
            ))
        .toList();
  }

  /// Truncate text to max length
  String _truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}...';
  }

  /// Extract JSON from response
  String _extractJson(String text) {
    text = text.trim();

    // Remove markdown code blocks
    if (text.startsWith('```json')) {
      text = text.substring(7);
    } else if (text.startsWith('```')) {
      text = text.substring(3);
    }
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3);
    }

    text = text.trim();

    // Extract array if wrapped in other text
    final arrayStart = text.indexOf('[');
    final arrayEnd = text.lastIndexOf(']');

    if (arrayStart != -1 && arrayEnd != -1 && arrayEnd > arrayStart) {
      text = text.substring(arrayStart, arrayEnd + 1);
    }

    return text;
  }

  /// Log score distribution for debugging
  void _logScoreDistribution(List<RerankedChunk> results) {
    if (results.isEmpty) return;

    final vectorScores = results.map((r) => r.vectorScore).toList();
    final rerankScores = results.map((r) => r.rerankScore).toList();
    final finalScores = results.map((r) => r.finalScore).toList();

    print('   Score distribution:');
    print('     Vector:  ${_formatScoreRange(vectorScores)}');
    print('     Rerank:  ${_formatScoreRange(rerankScores)}');
    print('     Final:   ${_formatScoreRange(finalScores)}');
  }

  /// Format score range for display
  String _formatScoreRange(List<double> scores) {
    if (scores.isEmpty) return 'N/A';

    final min = scores.reduce((a, b) => a < b ? a : b);
    final max = scores.reduce((a, b) => a > b ? a : b);
    final avg = scores.reduce((a, b) => a + b) / scores.length;

    return 'min=${min.toStringAsFixed(3)}, '
        'max=${max.toStringAsFixed(3)}, '
        'avg=${avg.toStringAsFixed(3)}';
  }

  /// Explain why a chunk was ranked highly
  ///
  /// Uses Gemini to provide human-readable explanation
  /// of relevance score.
  Future<String> explainRelevance({
    required String query,
    required DocumentChunk chunk,
  }) async {
    final prompt =
        '''Explain why this text is relevant to the query. Be concise (2-3 sentences).

QUERY:
"$query"

TEXT:
"""
${chunk.text}
"""

Explanation:''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      return response.text?.trim() ?? 'Unable to generate explanation';
    } catch (e) {
      return 'Explanation unavailable: $e';
    }
  }

  /// Batch rerank multiple queries
  ///
  /// Useful for processing multiple questions at once.
  Future<Map<String, List<RerankedChunk>>> rerankBatch({
    required Map<String, List<ChunkWithScore>> queryCandidates,
    int topN = 10,
  }) async {
    print('\n🎯 Batch reranking ${queryCandidates.length} queries');

    final results = <String, List<RerankedChunk>>{};
    var processed = 0;

    for (final entry in queryCandidates.entries) {
      final query = entry.key;
      final candidates = entry.value;

      try {
        final reranked = await rerank(
          query: query,
          candidates: candidates,
          topN: topN,
        );

        results[query] = reranked;
        processed++;

        print('   Query $processed/${queryCandidates.length} complete');

        // Small delay between queries
        if (processed < queryCandidates.length) {
          await Future.delayed(const Duration(milliseconds: 300));
        }
      } catch (e) {
        print('   ⚠️  Query "$query" failed: $e');
        results[query] = _fallbackToVectorScores(candidates, topN);
      }
    }

    print('   ✅ Batch reranking complete');
    return results;
  }
}

/// Chunk with vector similarity score
class ChunkWithScore {
  final DocumentChunk chunk;
  final double score;

  const ChunkWithScore({
    required this.chunk,
    required this.score,
  });

  @override
  String toString() {
    return 'ChunkWithScore(chunk: ${chunk.id}, score: ${score.toStringAsFixed(4)})';
  }
}

/// Reranked chunk with multiple scores
class RerankedChunk {
  final DocumentChunk chunk;
  final double vectorScore; // Cosine similarity from vector search
  final double rerankScore; // Contextual relevance from Gemini
  final double finalScore; // Weighted combination (40% vector + 60% rerank)

  const RerankedChunk({
    required this.chunk,
    required this.vectorScore,
    required this.rerankScore,
    required this.finalScore,
  });

  /// Format for citation in podcast script
  String get citation {
    return '[Source: ${chunk.documentName}, ${chunk.metadata.sectionHeading}, Page ${chunk.metadata.pageNumber}]';
  }

  /// Format text with citation
  String get textWithCitation {
    return '$citation\n${chunk.text}';
  }

  @override
  String toString() {
    return 'RerankedChunk(\n'
        '  doc: ${chunk.documentName}\n'
        '  section: ${chunk.metadata.sectionHeading}\n'
        '  page: ${chunk.metadata.pageNumber}\n'
        '  vector: ${vectorScore.toStringAsFixed(4)}\n'
        '  rerank: ${rerankScore.toStringAsFixed(4)}\n'
        '  final: ${finalScore.toStringAsFixed(4)}\n'
        ')';
  }
}

/// Reranking exception
class RerankingException implements Exception {
  final String message;

  const RerankingException(this.message);

  @override
  String toString() => 'RerankingException: $message';
}
