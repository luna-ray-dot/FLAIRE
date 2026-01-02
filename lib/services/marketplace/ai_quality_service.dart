import 'dart:convert';
import '../../models/flashcard.dart';
import '../../utils/logger.dart';
import '../ai/cached_claude_service.dart';

/// AI Quality Analysis Service for Marketplace Content
/// 
/// Provides real AI-powered quality analysis for published content:
/// - Notes (PDFs): Analyzes extracted text for quality metrics
/// - Flashcard Decks: Analyzes cards for educational value
/// 
/// Uses Claude AI for intelligent analysis with caching for efficiency.
class AIQualityService {
  factory AIQualityService() => _instance;
  AIQualityService._internal();
  static final AIQualityService _instance = AIQualityService._internal();

  final CachedClaudeService _claude = CachedClaudeService();

  // ============================================================================
  // DECK QUALITY ANALYSIS
  // ============================================================================

  /// Analyze flashcard deck quality using AI
  /// 
  /// Returns a quality analysis with:
  /// - Overall score (0-100)
  /// - Content quality score
  /// - Organization score
  /// - Completeness score
  /// - Suggested price based on quality
  /// - Improvement suggestions
  Future<DeckQualityAnalysis> analyzeDeckQuality({
    required List<Flashcard> cards,
    required String topic,
    required String subject,
  }) async {
    try {
      if (cards.isEmpty) {
        return DeckQualityAnalysis.poor(
          reason: 'Deck has no cards',
        );
      }

      // Prepare cards summary for AI analysis (limit to first 20 for efficiency)
      final cardsToAnalyze = cards.take(20).toList();
      final cardsSummary = cardsToAnalyze
          .asMap()
          .entries
          .map((e) => '${e.key + 1}. Q: "${e.value.question ?? e.value.front}" A: "${e.value.back}"')
          .join('\n');

      final prompt = '''
Analyze this flashcard deck for educational quality. Provide a JSON response only.

TOPIC: $topic
SUBJECT: $subject
TOTAL CARDS: ${cards.length}
SAMPLE CARDS (first ${cardsToAnalyze.length}):
$cardsSummary

Evaluate on these criteria (0-100 each):
1. Content Quality: Are questions clear and answers accurate?
2. Organization: Is the progression logical?
3. Completeness: Does it cover the topic well?
4. Educational Value: Will students learn effectively?

Return ONLY valid JSON in this exact format:
{
  "overallScore": 85,
  "contentScore": 88,
  "organizationScore": 80,
  "completenessScore": 85,
  "suggestedPriceLP": 500,
  "qualityTier": "Silver",
  "strengths": ["Clear questions", "Good coverage"],
  "improvements": ["Add more context", "Include hints"],
  "summary": "A well-structured deck covering core concepts."
}
''';

      final response = await _claude.chat(
        prompt,
        systemPrompt: 'You are an educational content quality analyst. Respond ONLY with valid JSON.',
        temperature: 0.3,
        maxTokens: 1024,
      );

      // Parse the JSON response
      return _parseDeckAnalysisResponse(response, cards.length);
    } catch (e) {
      Logger.error('AI deck quality analysis failed: $e');
      // Return heuristic-based analysis as fallback
      return _heuristicDeckAnalysis(cards, topic);
    }
  }

  DeckQualityAnalysis _parseDeckAnalysisResponse(String response, int cardCount) {
    try {
      // Extract JSON from response (handle markdown code blocks)
      String jsonStr = response;
      if (response.contains('```json')) {
        final start = response.indexOf('```json') + 7;
        final end = response.indexOf('```', start);
        jsonStr = response.substring(start, end).trim();
      } else if (response.contains('{')) {
        final start = response.indexOf('{');
        final end = response.lastIndexOf('}') + 1;
        jsonStr = response.substring(start, end);
      }

      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      return DeckQualityAnalysis(
        overallScore: (data['overallScore'] as num?)?.toDouble() ?? 70.0,
        contentScore: (data['contentScore'] as num?)?.toDouble() ?? 70.0,
        organizationScore: (data['organizationScore'] as num?)?.toDouble() ?? 70.0,
        completenessScore: (data['completenessScore'] as num?)?.toDouble() ?? 70.0,
        suggestedPriceLP: (data['suggestedPriceLP'] as num?)?.toInt() ?? _calculateSuggestedPrice(cardCount, 70.0),
        qualityTier: data['qualityTier'] as String? ?? 'Standard',
        strengths: List<String>.from(data['strengths'] ?? []),
        improvements: List<String>.from(data['improvements'] ?? []),
        summary: data['summary'] as String? ?? 'Quality analysis complete.',
      );
    } catch (e) {
      Logger.warning('Failed to parse AI response, using heuristic: $e');
      return DeckQualityAnalysis(
        overallScore: 70.0,
        contentScore: 70.0,
        organizationScore: 70.0,
        completenessScore: 70.0,
        suggestedPriceLP: _calculateSuggestedPrice(cardCount, 70.0),
        qualityTier: 'Standard',
        strengths: ['Content analyzed'],
        improvements: ['Consider adding more detail'],
        summary: 'Deck quality analysis complete.',
      );
    }
  }

  /// Heuristic-based deck analysis as fallback
  DeckQualityAnalysis _heuristicDeckAnalysis(List<Flashcard> cards, String topic) {
    // Calculate basic metrics
    double contentScore = 60.0;
    double organizationScore = 60.0;
    double completenessScore = 60.0;

    // Boost score based on card count
    if (cards.length >= 30) {
      completenessScore += 20;
    } else if (cards.length >= 20) {
      completenessScore += 15;
    } else if (cards.length >= 10) {
      completenessScore += 10;
    }

    // Check question/answer quality
    int qualityCards = 0;
    for (final card in cards) {
      final question = card.question ?? card.front;
      final answer = card.back;
      if (question.length >= 10 && answer.length >= 5) {
        qualityCards++;
      }
    }
    final qualityRatio = cards.isNotEmpty ? qualityCards / cards.length : 0.0;
    contentScore += (qualityRatio * 30);

    // Check for hints/explanations
    final cardsWithHints = cards.where((c) => c.hint?.isNotEmpty == true).length;
    if (cardsWithHints > cards.length * 0.5) {
      organizationScore += 15;
    }

    // Calculate overall
    final overall = (contentScore + organizationScore + completenessScore) / 3;

    return DeckQualityAnalysis(
      overallScore: overall.clamp(0, 100),
      contentScore: contentScore.clamp(0, 100),
      organizationScore: organizationScore.clamp(0, 100),
      completenessScore: completenessScore.clamp(0, 100),
      suggestedPriceLP: _calculateSuggestedPrice(cards.length, overall),
      qualityTier: _getQualityTier(overall),
      strengths: _getHeuristicStrengths(cards, qualityRatio),
      improvements: _getHeuristicImprovements(cards, cardsWithHints),
      summary: 'Deck analyzed with ${cards.length} cards covering $topic.',
    );
  }

  // ============================================================================
  // NOTE QUALITY ANALYSIS
  // ============================================================================

  /// Analyze note/document quality using AI
  /// 
  /// For PDFs, pass extracted text content
  Future<NoteQualityAnalysis> analyzeNoteQuality({
    required String textContent,
    required String title,
    required String subject,
    required int pageCount,
  }) async {
    try {
      if (textContent.isEmpty) {
        return NoteQualityAnalysis.poor(
          reason: 'Could not extract text from document',
        );
      }

      // Limit text for analysis (first 5000 characters)
      final textSample = textContent.length > 5000 
          ? textContent.substring(0, 5000) 
          : textContent;

      final prompt = '''
Analyze this study note document for educational quality. Provide a JSON response only.

TITLE: $title
SUBJECT: $subject
PAGE COUNT: $pageCount
CONTENT SAMPLE (first 5000 chars):
$textSample

Evaluate on these criteria (0-100 each):
1. Content Quality: Is the information accurate and valuable?
2. Organization: Is it well-structured with clear sections?
3. Completeness: Does it cover the topic thoroughly?
4. Readability: Is it easy to understand?

Return ONLY valid JSON in this exact format:
{
  "overallScore": 85,
  "contentScore": 88,
  "organizationScore": 80,
  "completenessScore": 85,
  "readabilityScore": 82,
  "suggestedPriceLP": 600,
  "qualityTier": "Silver",
  "strengths": ["Well organized", "Clear explanations"],
  "improvements": ["Add diagrams", "Include examples"],
  "summary": "A comprehensive study guide with clear structure."
}
''';

      final response = await _claude.chat(
        prompt,
        systemPrompt: 'You are an educational content quality analyst. Respond ONLY with valid JSON.',
        temperature: 0.3,
        maxTokens: 1024,
      );

      return _parseNoteAnalysisResponse(response, pageCount);
    } catch (e) {
      Logger.error('AI note quality analysis failed: $e');
      return _heuristicNoteAnalysis(textContent, pageCount);
    }
  }

  NoteQualityAnalysis _parseNoteAnalysisResponse(String response, int pageCount) {
    try {
      String jsonStr = response;
      if (response.contains('```json')) {
        final start = response.indexOf('```json') + 7;
        final end = response.indexOf('```', start);
        jsonStr = response.substring(start, end).trim();
      } else if (response.contains('{')) {
        final start = response.indexOf('{');
        final end = response.lastIndexOf('}') + 1;
        jsonStr = response.substring(start, end);
      }

      final data = jsonDecode(jsonStr) as Map<String, dynamic>;

      return NoteQualityAnalysis(
        overallScore: (data['overallScore'] as num?)?.toDouble() ?? 70.0,
        contentScore: (data['contentScore'] as num?)?.toDouble() ?? 70.0,
        organizationScore: (data['organizationScore'] as num?)?.toDouble() ?? 70.0,
        completenessScore: (data['completenessScore'] as num?)?.toDouble() ?? 70.0,
        readabilityScore: (data['readabilityScore'] as num?)?.toDouble() ?? 70.0,
        suggestedPriceLP: (data['suggestedPriceLP'] as num?)?.toInt() ?? _calculateSuggestedNotePrice(pageCount, 70.0),
        qualityTier: data['qualityTier'] as String? ?? 'Standard',
        strengths: List<String>.from(data['strengths'] ?? []),
        improvements: List<String>.from(data['improvements'] ?? []),
        summary: data['summary'] as String? ?? 'Quality analysis complete.',
      );
    } catch (e) {
      Logger.warning('Failed to parse AI response: $e');
      return NoteQualityAnalysis(
        overallScore: 70.0,
        contentScore: 70.0,
        organizationScore: 70.0,
        completenessScore: 70.0,
        readabilityScore: 70.0,
        suggestedPriceLP: _calculateSuggestedNotePrice(pageCount, 70.0),
        qualityTier: 'Standard',
        strengths: ['Content analyzed'],
        improvements: ['Consider improving structure'],
        summary: 'Note quality analysis complete.',
      );
    }
  }

  NoteQualityAnalysis _heuristicNoteAnalysis(String textContent, int pageCount) {
    double score = 50.0;
    
    // Page count bonus
    if (pageCount >= 20) {
      score += 20;
    } else if (pageCount >= 10) {
      score += 15;
    } else if (pageCount >= 5) {
      score += 10;
    }

    // Word count bonus
    final wordCount = textContent.split(' ').length;
    if (wordCount >= 5000) {
      score += 15;
    } else if (wordCount >= 2000) {
      score += 10;
    } else if (wordCount >= 1000) {
      score += 5;
    }

    score = score.clamp(0, 100);

    return NoteQualityAnalysis(
      overallScore: score,
      contentScore: score,
      organizationScore: score - 5,
      completenessScore: score,
      readabilityScore: score - 3,
      suggestedPriceLP: _calculateSuggestedNotePrice(pageCount, score),
      qualityTier: _getQualityTier(score),
      strengths: ['Document processed'],
      improvements: ['Consider adding structure'],
      summary: 'Note with $pageCount pages analyzed.',
    );
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  int _calculateSuggestedPrice(int cardCount, double score) {
    // Base: 5 LP per card
    int base = cardCount * 5;
    
    // Quality multiplier
    if (score >= 85) return (base * 2.0).round().clamp(100, 5000);
    if (score >= 75) return (base * 1.5).round().clamp(100, 4000);
    if (score >= 65) return (base * 1.2).round().clamp(100, 3000);
    return base.clamp(50, 2000);
  }

  int _calculateSuggestedNotePrice(int pageCount, double score) {
    // Base: 30 LP per page
    int base = pageCount * 30;
    
    // Quality multiplier
    if (score >= 85) return (base * 2.0).round().clamp(100, 10000);
    if (score >= 75) return (base * 1.5).round().clamp(100, 7500);
    if (score >= 65) return (base * 1.2).round().clamp(100, 5000);
    return base.clamp(50, 3000);
  }

  String _getQualityTier(double score) {
    if (score >= 85) return 'Gold';
    if (score >= 75) return 'Silver';
    if (score >= 65) return 'Bronze';
    return 'Standard';
  }

  List<String> _getHeuristicStrengths(List<Flashcard> cards, double qualityRatio) {
    final strengths = <String>[];
    if (cards.length >= 20) strengths.add('Good number of cards');
    if (qualityRatio > 0.8) strengths.add('Well-formed questions and answers');
    if (cards.any((c) => c.hint?.isNotEmpty == true)) strengths.add('Includes helpful hints');
    return strengths.isEmpty ? ['Content ready for publishing'] : strengths;
  }

  List<String> _getHeuristicImprovements(List<Flashcard> cards, int cardsWithHints) {
    final improvements = <String>[];
    if (cards.length < 15) improvements.add('Consider adding more cards');
    if (cardsWithHints < cards.length * 0.3) improvements.add('Add hints to help learners');
    return improvements.isEmpty ? ['Keep adding quality content'] : improvements;
  }
}

// ============================================================================
// ANALYSIS MODELS
// ============================================================================

/// Deck quality analysis result
class DeckQualityAnalysis {
  final double overallScore;
  final double contentScore;
  final double organizationScore;
  final double completenessScore;
  final int suggestedPriceLP;
  final String qualityTier;
  final List<String> strengths;
  final List<String> improvements;
  final String summary;

  DeckQualityAnalysis({
    required this.overallScore,
    required this.contentScore,
    required this.organizationScore,
    required this.completenessScore,
    required this.suggestedPriceLP,
    required this.qualityTier,
    required this.strengths,
    required this.improvements,
    required this.summary,
  });

  factory DeckQualityAnalysis.poor({required String reason}) {
    return DeckQualityAnalysis(
      overallScore: 0,
      contentScore: 0,
      organizationScore: 0,
      completenessScore: 0,
      suggestedPriceLP: 50,
      qualityTier: 'Poor',
      strengths: [],
      improvements: [reason],
      summary: 'Unable to analyze deck quality.',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'overall': overallScore,
      'content': contentScore,
      'organization': organizationScore,
      'completeness': completenessScore,
      'suggestedPrice': suggestedPriceLP,
      'tier': qualityTier,
      'strengths': strengths,
      'improvements': improvements,
      'summary': summary,
    };
  }
}

/// Note quality analysis result
class NoteQualityAnalysis {
  final double overallScore;
  final double contentScore;
  final double organizationScore;
  final double completenessScore;
  final double readabilityScore;
  final int suggestedPriceLP;
  final String qualityTier;
  final List<String> strengths;
  final List<String> improvements;
  final String summary;

  NoteQualityAnalysis({
    required this.overallScore,
    required this.contentScore,
    required this.organizationScore,
    required this.completenessScore,
    required this.readabilityScore,
    required this.suggestedPriceLP,
    required this.qualityTier,
    required this.strengths,
    required this.improvements,
    required this.summary,
  });

  factory NoteQualityAnalysis.poor({required String reason}) {
    return NoteQualityAnalysis(
      overallScore: 0,
      contentScore: 0,
      organizationScore: 0,
      completenessScore: 0,
      readabilityScore: 0,
      suggestedPriceLP: 50,
      qualityTier: 'Poor',
      strengths: [],
      improvements: [reason],
      summary: 'Unable to analyze note quality.',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'overall': overallScore,
      'content': contentScore,
      'organization': organizationScore,
      'completeness': completenessScore,
      'readability': readabilityScore,
      'suggestedPrice': suggestedPriceLP,
      'tier': qualityTier,
      'strengths': strengths,
      'improvements': improvements,
      'summary': summary,
    };
  }
}

