import 'dart:convert';
import 'dart:math';
import '../config/environment_config.dart';
import '../utils/logger.dart';
import 'chatgpt_service_v2.dart';

/// Enterprise Plagiarism Detection Service
///
/// Production-grade features:
/// - AI-powered similarity detection
/// - Multi-source comparison
/// - Detailed match reporting
/// - Citation verification
/// - Paraphrase detection
/// - Quote identification
/// - Originality scoring
/// - Academic integrity recommendations
class PlagiarismDetectionService {
  factory PlagiarismDetectionService() => _instance;
  PlagiarismDetectionService._internal();
  static final PlagiarismDetectionService _instance =
      PlagiarismDetectionService._internal();

  late ChatGPTServiceV2 _chatGPT;
  bool _isInitialized = false;

  // Text fingerprinting for similarity detection
  static const int _shingleSize = 5; // 5-word shingles
  static const double _similarityThreshold = 0.3; // 30% similarity threshold

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    _chatGPT = ChatGPTServiceV2(apiKey: EnvironmentConfig.openAIApiKey);
    _isInitialized = true;
    Logger.info('Plagiarism Detection Service initialized');
  }

  void _ensureInitialized() {
    if (!_isInitialized) {
      _chatGPT = ChatGPTServiceV2(apiKey: EnvironmentConfig.openAIApiKey);
      _isInitialized = true;
    }
  }

  // ============================================================================
  // COMPREHENSIVE PLAGIARISM CHECK
  // ============================================================================

  /// Perform comprehensive plagiarism analysis
  Future<PlagiarismReport> analyzeDocument({
    required String text,
    required String userId,
    List<SourceDocument>? referenceSources,
    bool includeAIDetection = true,
    bool includeParaphraseDetection = true,
    bool checkCitations = true,
  }) async {
    _ensureInitialized();

    final startTime = DateTime.now();
    Logger.info('Starting plagiarism analysis for user: $userId');

    // Step 1: Preprocess text
    final processedText = _preprocessText(text);
    final sentences = _extractSentences(processedText);
    final paragraphs = _extractParagraphs(processedText);

    // Step 2: Generate text fingerprint
    final fingerprint = _generateFingerprint(processedText);

    // Step 3: Compare against reference sources
    final sourceMatches = <SourceMatch>[];
    if (referenceSources != null && referenceSources.isNotEmpty) {
      for (final source in referenceSources) {
        final matches = await _compareWithSource(
          text: processedText,
          source: source,
          fingerprint: fingerprint,
        );
        sourceMatches.addAll(matches);
      }
    }

    // Step 4: AI-powered analysis
    AIAnalysisResult? aiAnalysis;
    if (includeAIDetection) {
      aiAnalysis = await _performAIAnalysis(
        text: text,
        sentences: sentences,
        includeParaphraseDetection: includeParaphraseDetection,
      );
    }

    // Step 5: Check citations
    CitationAnalysis? citationAnalysis;
    if (checkCitations) {
      citationAnalysis = await _analyzeCitations(text);
    }

    // Step 6: Calculate originality score
    final originalityScore = _calculateOriginalityScore(
      sourceMatches: sourceMatches,
      aiAnalysis: aiAnalysis,
      citationAnalysis: citationAnalysis,
    );

    // Step 7: Generate highlighted text
    final highlightedText = _generateHighlightedText(
      originalText: text,
      matches: sourceMatches,
      aiAnalysis: aiAnalysis,
    );

    // Step 8: Generate recommendations
    final recommendations = _generateRecommendations(
      originalityScore: originalityScore,
      sourceMatches: sourceMatches,
      aiAnalysis: aiAnalysis,
      citationAnalysis: citationAnalysis,
    );

    final endTime = DateTime.now();
    final processingTime = endTime.difference(startTime);

    return PlagiarismReport(
      documentId: 'doc_${DateTime.now().millisecondsSinceEpoch}',
      userId: userId,
      originalityScore: originalityScore,
      plagiarismPercentage: 100 - originalityScore,
      isPlagiarized: originalityScore < 70,
      isSuspicious: originalityScore < 85,
      totalWords: processedText.split(RegExp(r'\s+')).length,
      totalSentences: sentences.length,
      totalParagraphs: paragraphs.length,
      sourceMatches: sourceMatches,
      aiAnalysis: aiAnalysis,
      citationAnalysis: citationAnalysis,
      highlightedText: highlightedText,
      recommendations: recommendations,
      processingTimeMs: processingTime.inMilliseconds,
      analyzedAt: DateTime.now(),
    );
  }

  // ============================================================================
  // TEXT PROCESSING
  // ============================================================================

  String _preprocessText(String text) {
    // Remove non-alphanumeric chars except common punctuation
    final cleaned = text
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[^\w\s.,!?;:()-]'), '')
        .trim()
        .toLowerCase();
    return cleaned;
  }

  List<String> _extractSentences(String text) {
    return text
        .split(RegExp(r'[.!?]+'))
        .map((s) => s.trim())
        .where((s) => s.length > 10)
        .toList();
  }

  List<String> _extractParagraphs(String text) {
    return text
        .split(RegExp(r'\n\n+'))
        .map((p) => p.trim())
        .where((p) => p.length > 50)
        .toList();
  }

  // ============================================================================
  // FINGERPRINTING (Winnowing Algorithm)
  // ============================================================================

  Set<int> _generateFingerprint(String text) {
    final words = text.split(RegExp(r'\s+'));
    if (words.length < _shingleSize) return {};

    final shingles = <int>{};

    // Generate k-shingles
    for (var i = 0; i <= words.length - _shingleSize; i++) {
      final shingle = words.sublist(i, i + _shingleSize).join(' ');
      shingles.add(shingle.hashCode);
    }

    return shingles;
  }

  // ============================================================================
  // SOURCE COMPARISON
  // ============================================================================

  Future<List<SourceMatch>> _compareWithSource({
    required String text,
    required SourceDocument source,
    required Set<int> fingerprint,
  }) async {
    final matches = <SourceMatch>[];
    final sourceText = _preprocessText(source.content);
    final sourceFingerprint = _generateFingerprint(sourceText);

    // Calculate Jaccard similarity
    final intersection = fingerprint.intersection(sourceFingerprint).length;
    final union = fingerprint.union(sourceFingerprint).length;
    final similarity = union > 0 ? intersection / union : 0.0;

    if (similarity > _similarityThreshold) {
      // Find exact matching phrases
      final matchedPhrases = _findMatchingPhrases(text, sourceText);

      for (final phrase in matchedPhrases) {
        matches.add(SourceMatch(
          sourceTitle: source.title,
          sourceUrl: source.url,
          sourceAuthor: source.author,
          matchedText: phrase.text,
          startIndex: phrase.startIndex,
          endIndex: phrase.endIndex,
          similarity: phrase.similarity,
          matchType: phrase.isExact ? MatchType.exactMatch : MatchType.similar,
        ));
      }
    }

    return matches;
  }

  List<MatchedPhrase> _findMatchingPhrases(String text, String sourceText) {
    final matches = <MatchedPhrase>[];
    final textWords = text.split(RegExp(r'\s+'));
    final sourceWords = sourceText.split(RegExp(r'\s+'));

    // Find sequences of 5+ matching words
    for (var i = 0; i < textWords.length - 4; i++) {
      for (var j = 0; j < sourceWords.length - 4; j++) {
        var matchLength = 0;
        while (i + matchLength < textWords.length &&
            j + matchLength < sourceWords.length &&
            textWords[i + matchLength] == sourceWords[j + matchLength]) {
          matchLength++;
        }

        if (matchLength >= 5) {
          final matchedText = textWords.sublist(i, i + matchLength).join(' ');
          matches.add(MatchedPhrase(
            text: matchedText,
            startIndex: text.indexOf(matchedText),
            endIndex: text.indexOf(matchedText) + matchedText.length,
            similarity: 1.0,
            isExact: true,
          ));
          i += matchLength - 1; // Skip matched portion
          break;
        }
      }
    }

    return matches;
  }

  // ============================================================================
  // AI ANALYSIS
  // ============================================================================

  Future<AIAnalysisResult> _performAIAnalysis({
    required String text,
    required List<String> sentences,
    required bool includeParaphraseDetection,
  }) async {
    final systemPrompt = '''You are an expert plagiarism detection system.
Analyze the provided text for:
1. AI-generated content detection
2. Paraphrased content identification
3. Writing style consistency
4. Academic integrity issues

Provide analysis as JSON:
{
  "aiGeneratedProbability": 0.15,
  "paraphrasedSections": [
    {
      "text": "...",
      "startIndex": 0,
      "confidence": 0.85,
      "originalStyleNote": "..."
    }
  ],
  "styleInconsistencies": [
    {
      "section": "...",
      "issue": "...",
      "suggestion": "..."
    }
  ],
  "academicIntegrityFlags": ["...", "..."],
  "overallAssessment": "...",
  "confidenceLevel": 0.9
}''';

    try {
      final response = await _chatGPT.sendChatMessage(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': text},
        ],
        model: 'gpt-4o',
        maxTokens: 2000,
        temperature: 0.2,
      );

      final jsonStr = _extractJson(response);
      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final paraphrased = (data['paraphrasedSections'] as List? ?? []).map((p) {
        final section = p as Map<String, dynamic>;
        return ParaphrasedSection(
          text: section['text'] ?? '',
          startIndex: section['startIndex'] ?? 0,
          confidence: (section['confidence'] ?? 0.5).toDouble(),
          originalStyleNote: section['originalStyleNote'] ?? '',
        );
      }).toList();

      final inconsistencies =
          (data['styleInconsistencies'] as List? ?? []).map((s) {
        final inc = s as Map<String, dynamic>;
        return StyleInconsistency(
          section: inc['section'] ?? '',
          issue: inc['issue'] ?? '',
          suggestion: inc['suggestion'] ?? '',
        );
      }).toList();

      return AIAnalysisResult(
        aiGeneratedProbability:
            (data['aiGeneratedProbability'] ?? 0.0).toDouble(),
        paraphrasedSections: paraphrased,
        styleInconsistencies: inconsistencies,
        academicIntegrityFlags:
            List<String>.from(data['academicIntegrityFlags'] ?? []),
        overallAssessment: data['overallAssessment'] ?? '',
        confidenceLevel: (data['confidenceLevel'] ?? 0.8).toDouble(),
      );
    } catch (e) {
      Logger.error('Error in AI analysis: $e');
      return AIAnalysisResult(
        aiGeneratedProbability: 0.0,
        paraphrasedSections: [],
        styleInconsistencies: [],
        academicIntegrityFlags: [],
        overallAssessment: 'Analysis could not be completed',
        confidenceLevel: 0.0,
      );
    }
  }

  // ============================================================================
  // CITATION ANALYSIS
  // ============================================================================

  Future<CitationAnalysis> _analyzeCitations(String text) async {
    final systemPrompt = '''You are an expert citation analyst.
Analyze the text for citation issues:
1. Identify all citations (in-text references)
2. Check for missing citations where needed
3. Verify citation format consistency
4. Identify quotations without attribution

Provide as JSON:
{
  "citationsFound": [
    {"text": "...", "format": "APA", "isValid": true}
  ],
  "missingCitations": [
    {"text": "...", "reason": "..."}
  ],
  "formatIssues": [
    {"citation": "...", "issue": "...", "correction": "..."}
  ],
  "unattributedQuotes": [
    {"quote": "...", "location": "..."}
  ],
  "citationScore": 85,
  "recommendations": ["...", "..."]
}''';

    try {
      final response = await _chatGPT.sendChatMessage(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': text},
        ],
        model: 'gpt-4o-mini',
        maxTokens: 1500,
        temperature: 0.2,
      );

      final jsonStr = _extractJson(response);
      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final citationsFound = (data['citationsFound'] as List? ?? []).map((c) {
        final cit = c as Map<String, dynamic>;
        return FoundCitation(
          text: cit['text'] ?? '',
          format: cit['format'] ?? 'Unknown',
          isValid: cit['isValid'] ?? false,
        );
      }).toList();

      final missingCitations =
          (data['missingCitations'] as List? ?? []).map((m) {
        final missing = m as Map<String, dynamic>;
        return MissingCitation(
          text: missing['text'] ?? '',
          reason: missing['reason'] ?? '',
        );
      }).toList();

      final formatIssues = (data['formatIssues'] as List? ?? []).map((f) {
        final issue = f as Map<String, dynamic>;
        return CitationFormatIssue(
          citation: issue['citation'] ?? '',
          issue: issue['issue'] ?? '',
          correction: issue['correction'] ?? '',
        );
      }).toList();

      final unattributedQuotes =
          (data['unattributedQuotes'] as List? ?? []).map((q) {
        final quote = q as Map<String, dynamic>;
        return UnattributedQuote(
          quote: quote['quote'] ?? '',
          location: quote['location'] ?? '',
        );
      }).toList();

      return CitationAnalysis(
        citationsFound: citationsFound,
        missingCitations: missingCitations,
        formatIssues: formatIssues,
        unattributedQuotes: unattributedQuotes,
        citationScore: (data['citationScore'] ?? 70).toDouble(),
        recommendations: List<String>.from(data['recommendations'] ?? []),
      );
    } catch (e) {
      Logger.error('Error analyzing citations: $e');
      return CitationAnalysis(
        citationsFound: [],
        missingCitations: [],
        formatIssues: [],
        unattributedQuotes: [],
        citationScore: 100.0,
        recommendations: [],
      );
    }
  }

  // ============================================================================
  // SCORING & RECOMMENDATIONS
  // ============================================================================

  double _calculateOriginalityScore({
    required List<SourceMatch> sourceMatches,
    AIAnalysisResult? aiAnalysis,
    CitationAnalysis? citationAnalysis,
  }) {
    var score = 100.0;

    // Deduct for source matches
    for (final match in sourceMatches) {
      if (match.matchType == MatchType.exactMatch) {
        score -= match.similarity * 15; // Up to 15% per exact match
      } else {
        score -= match.similarity * 8; // Up to 8% per similar match
      }
    }

    // Deduct for AI-generated probability
    if (aiAnalysis != null) {
      score -= aiAnalysis.aiGeneratedProbability * 20;
      score -= aiAnalysis.paraphrasedSections.length * 3;
    }

    // Deduct for citation issues
    if (citationAnalysis != null) {
      score -= citationAnalysis.missingCitations.length * 5;
      score -= citationAnalysis.unattributedQuotes.length * 8;
    }

    return max(0, min(100, score));
  }

  String _generateHighlightedText({
    required String originalText,
    required List<SourceMatch> matches,
    AIAnalysisResult? aiAnalysis,
  }) {
    // For now, return text with match markers
    // In production, this would return HTML/rich text with highlights
    var highlighted = originalText;

    for (final match in matches) {
      highlighted = highlighted.replaceAll(
        match.matchedText,
        '[[MATCH:${match.matchType.name}]]${match.matchedText}[[/MATCH]]',
      );
    }

    return highlighted;
  }

  List<String> _generateRecommendations({
    required double originalityScore,
    required List<SourceMatch> sourceMatches,
    AIAnalysisResult? aiAnalysis,
    CitationAnalysis? citationAnalysis,
  }) {
    final recommendations = <String>[];

    if (originalityScore < 70) {
      recommendations.add(
          '⚠️ Critical: Originality score is below acceptable threshold. Major revisions needed.');
    } else if (originalityScore < 85) {
      recommendations.add(
          '⚡ Warning: Originality could be improved. Review flagged sections.');
    }

    if (sourceMatches.isNotEmpty) {
      recommendations.add(
          '📝 ${sourceMatches.length} text matches found. Paraphrase or add proper citations.');
    }

    if (aiAnalysis != null && aiAnalysis.aiGeneratedProbability > 0.3) {
      recommendations.add(
          '🤖 AI-generated content detected. Review and ensure original contribution.');
    }

    if (aiAnalysis != null && aiAnalysis.paraphrasedSections.isNotEmpty) {
      recommendations.add(
          '✏️ ${aiAnalysis.paraphrasedSections.length} paraphrased sections identified. Add citations.');
    }

    if (citationAnalysis != null &&
        citationAnalysis.missingCitations.isNotEmpty) {
      recommendations.add(
          '📚 ${citationAnalysis.missingCitations.length} statements need citations.');
    }

    if (citationAnalysis != null &&
        citationAnalysis.unattributedQuotes.isNotEmpty) {
      recommendations.add(
          '💬 ${citationAnalysis.unattributedQuotes.length} quotes need attribution.');
    }

    if (recommendations.isEmpty) {
      recommendations.add('✅ Good originality. No major issues detected.');
    }

    return recommendations;
  }

  String _extractJson(String response) {
    final codeBlockMatch =
        RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(response);
    if (codeBlockMatch != null) {
      return codeBlockMatch.group(1)!.trim();
    }
    final jsonMatch = RegExp(r'[\[{][\s\S]*[\]}]').firstMatch(response);
    if (jsonMatch != null) {
      return jsonMatch.group(0)!;
    }
    return response;
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

/// Source document for comparison
class SourceDocument {
  final String title;
  final String content;
  final String? url;
  final String? author;

  SourceDocument({
    required this.title,
    required this.content,
    this.url,
    this.author,
  });
}

/// Complete plagiarism report
class PlagiarismReport {
  final String documentId;
  final String userId;
  final double originalityScore;
  final double plagiarismPercentage;
  final bool isPlagiarized;
  final bool isSuspicious;
  final int totalWords;
  final int totalSentences;
  final int totalParagraphs;
  final List<SourceMatch> sourceMatches;
  final AIAnalysisResult? aiAnalysis;
  final CitationAnalysis? citationAnalysis;
  final String highlightedText;
  final List<String> recommendations;
  final int processingTimeMs;
  final DateTime analyzedAt;

  PlagiarismReport({
    required this.documentId,
    required this.userId,
    required this.originalityScore,
    required this.plagiarismPercentage,
    required this.isPlagiarized,
    required this.isSuspicious,
    required this.totalWords,
    required this.totalSentences,
    required this.totalParagraphs,
    required this.sourceMatches,
    this.aiAnalysis,
    this.citationAnalysis,
    required this.highlightedText,
    required this.recommendations,
    required this.processingTimeMs,
    required this.analyzedAt,
  });

  Map<String, dynamic> toJson() => {
        'documentId': documentId,
        'userId': userId,
        'originalityScore': originalityScore,
        'plagiarismPercentage': plagiarismPercentage,
        'isPlagiarized': isPlagiarized,
        'isSuspicious': isSuspicious,
        'totalWords': totalWords,
        'totalSentences': totalSentences,
        'totalParagraphs': totalParagraphs,
        'sourceMatchesCount': sourceMatches.length,
        'recommendations': recommendations,
        'processingTimeMs': processingTimeMs,
        'analyzedAt': analyzedAt.toIso8601String(),
      };
}

enum MatchType { exactMatch, similar, paraphrased }

class SourceMatch {
  final String sourceTitle;
  final String? sourceUrl;
  final String? sourceAuthor;
  final String matchedText;
  final int startIndex;
  final int endIndex;
  final double similarity;
  final MatchType matchType;

  SourceMatch({
    required this.sourceTitle,
    this.sourceUrl,
    this.sourceAuthor,
    required this.matchedText,
    required this.startIndex,
    required this.endIndex,
    required this.similarity,
    required this.matchType,
  });
}

class MatchedPhrase {
  final String text;
  final int startIndex;
  final int endIndex;
  final double similarity;
  final bool isExact;

  MatchedPhrase({
    required this.text,
    required this.startIndex,
    required this.endIndex,
    required this.similarity,
    required this.isExact,
  });
}

class AIAnalysisResult {
  final double aiGeneratedProbability;
  final List<ParaphrasedSection> paraphrasedSections;
  final List<StyleInconsistency> styleInconsistencies;
  final List<String> academicIntegrityFlags;
  final String overallAssessment;
  final double confidenceLevel;

  AIAnalysisResult({
    required this.aiGeneratedProbability,
    required this.paraphrasedSections,
    required this.styleInconsistencies,
    required this.academicIntegrityFlags,
    required this.overallAssessment,
    required this.confidenceLevel,
  });
}

class ParaphrasedSection {
  final String text;
  final int startIndex;
  final double confidence;
  final String originalStyleNote;

  ParaphrasedSection({
    required this.text,
    required this.startIndex,
    required this.confidence,
    required this.originalStyleNote,
  });
}

class StyleInconsistency {
  final String section;
  final String issue;
  final String suggestion;

  StyleInconsistency({
    required this.section,
    required this.issue,
    required this.suggestion,
  });
}

class CitationAnalysis {
  final List<FoundCitation> citationsFound;
  final List<MissingCitation> missingCitations;
  final List<CitationFormatIssue> formatIssues;
  final List<UnattributedQuote> unattributedQuotes;
  final double citationScore;
  final List<String> recommendations;

  CitationAnalysis({
    required this.citationsFound,
    required this.missingCitations,
    required this.formatIssues,
    required this.unattributedQuotes,
    required this.citationScore,
    required this.recommendations,
  });
}

class FoundCitation {
  final String text;
  final String format;
  final bool isValid;

  FoundCitation({
    required this.text,
    required this.format,
    required this.isValid,
  });
}

class MissingCitation {
  final String text;
  final String reason;

  MissingCitation({
    required this.text,
    required this.reason,
  });
}

class CitationFormatIssue {
  final String citation;
  final String issue;
  final String correction;

  CitationFormatIssue({
    required this.citation,
    required this.issue,
    required this.correction,
  });
}

class UnattributedQuote {
  final String quote;
  final String location;

  UnattributedQuote({
    required this.quote,
    required this.location,
  });
}
