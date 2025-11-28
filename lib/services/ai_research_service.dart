import 'dart:convert';
import '../config/environment_config.dart';
import '../utils/logger.dart';
import 'chatgpt_service_v2.dart';

/// Enterprise AI Research Service powered by GPT-4o
///
/// Production-grade features:
/// - Paper/document summarization with key insights extraction
/// - Literature review generation
/// - Research methodology analysis
/// - Citation suggestion based on topic
/// - Fact verification and source credibility
/// - Research gap identification
/// - Writing style improvement
class AIResearchService {
  factory AIResearchService() => _instance;
  AIResearchService._internal();
  static final AIResearchService _instance = AIResearchService._internal();

  late ChatGPTServiceV2 _chatGPT;
  bool _isInitialized = false;

  /// Initialize the AI Research Service
  Future<void> initialize() async {
    if (_isInitialized) return;

    _chatGPT = ChatGPTServiceV2(apiKey: EnvironmentConfig.openAIApiKey);
    _isInitialized = true;
    Logger.info('AI Research Service initialized with GPT-4o');
  }

  /// Ensure service is initialized
  void _ensureInitialized() {
    if (!_isInitialized) {
      _chatGPT = ChatGPTServiceV2(apiKey: EnvironmentConfig.openAIApiKey);
      _isInitialized = true;
    }
  }

  // ============================================================================
  // PAPER SUMMARIZATION
  // ============================================================================

  /// Generate comprehensive AI summary of a research paper
  /// Returns structured summary with key insights, methodology, findings, and implications
  Future<ResearchSummary> summarizePaper({
    required String title,
    required String content,
    String? abstract,
    String? authors,
    int? year,
    SummaryLength length = SummaryLength.medium,
  }) async {
    _ensureInitialized();

    final systemPrompt = '''You are an expert academic research analyst. 
Analyze the provided research paper and generate a comprehensive summary.

Requirements:
1. Extract the main thesis/hypothesis
2. Identify key methodology used
3. Summarize main findings and results
4. Highlight limitations and future research directions
5. Extract 5-10 keywords
6. Identify the research domain/field
7. Rate the paper's significance (1-10)

Format your response as JSON with these exact fields:
{
  "mainThesis": "...",
  "methodology": "...",
  "keyFindings": ["...", "..."],
  "conclusions": "...",
  "limitations": ["...", "..."],
  "futureResearch": ["...", "..."],
  "keywords": ["...", "..."],
  "domain": "...",
  "significanceScore": 8,
  "executiveSummary": "2-3 sentence summary",
  "detailedSummary": "Longer detailed summary based on requested length"
}''';

    final lengthInstruction = switch (length) {
      SummaryLength.brief => 'Keep the detailed summary under 150 words.',
      SummaryLength.medium => 'Keep the detailed summary around 300 words.',
      SummaryLength.comprehensive =>
        'Provide a comprehensive summary of 500-700 words.',
    };

    final userPrompt = '''
Title: $title
${authors != null ? 'Authors: $authors' : ''}
${year != null ? 'Year: $year' : ''}
${abstract != null ? 'Abstract: $abstract' : ''}

Content:
$content

$lengthInstruction
''';

    try {
      final response = await _chatGPT.sendChatMessage(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        model: 'gpt-4o',
        maxTokens: length == SummaryLength.comprehensive ? 2000 : 1000,
        temperature: 0.3, // Lower temperature for factual accuracy
      );

      // Parse JSON response
      final jsonStr = _extractJson(response);
      final data = json.decode(jsonStr) as Map<String, dynamic>;

      return ResearchSummary(
        title: title,
        mainThesis: data['mainThesis'] ?? '',
        methodology: data['methodology'] ?? '',
        keyFindings: List<String>.from(data['keyFindings'] ?? []),
        conclusions: data['conclusions'] ?? '',
        limitations: List<String>.from(data['limitations'] ?? []),
        futureResearch: List<String>.from(data['futureResearch'] ?? []),
        keywords: List<String>.from(data['keywords'] ?? []),
        domain: data['domain'] ?? '',
        significanceScore: (data['significanceScore'] ?? 5).toDouble(),
        executiveSummary: data['executiveSummary'] ?? '',
        detailedSummary: data['detailedSummary'] ?? '',
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error summarizing paper: $e');
      rethrow;
    }
  }

  // ============================================================================
  // LITERATURE REVIEW
  // ============================================================================

  /// Generate a literature review analysis for a research topic
  Future<LiteratureReviewAnalysis> analyzeLiterature({
    required String topic,
    required List<String> paperTitles,
    List<String>? paperAbstracts,
    String? researchQuestion,
  }) async {
    _ensureInitialized();

    final systemPrompt =
        '''You are an expert academic literature review specialist.
Analyze the provided papers and generate a comprehensive literature review analysis.

Your analysis should:
1. Identify common themes across papers
2. Find research gaps
3. Synthesize methodological approaches
4. Identify conflicts or debates in the field
5. Suggest research directions
6. Recommend additional topics to explore

Format your response as JSON:
{
  "thematicAnalysis": {
    "majorThemes": ["...", "..."],
    "themeDescriptions": {"theme1": "description", ...}
  },
  "methodologicalReview": {
    "commonMethods": ["...", "..."],
    "methodStrengths": ["...", "..."],
    "methodWeaknesses": ["...", "..."]
  },
  "researchGaps": ["...", "..."],
  "debatesAndConflicts": ["...", "..."],
  "synthesizedInsights": "...",
  "recommendedDirections": ["...", "..."],
  "suggestedTopics": ["...", "..."],
  "overallAssessment": "..."
}''';

    final papersInfo = paperTitles.asMap().entries.map((e) {
      final abstract = paperAbstracts != null && e.key < paperAbstracts.length
          ? paperAbstracts[e.key]
          : null;
      return '${e.key + 1}. ${e.value}${abstract != null ? '\n   Abstract: $abstract' : ''}';
    }).join('\n\n');

    final userPrompt = '''
Research Topic: $topic
${researchQuestion != null ? 'Research Question: $researchQuestion' : ''}

Papers to analyze:
$papersInfo

Provide a comprehensive literature review analysis.
''';

    try {
      final response = await _chatGPT.sendChatMessage(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        model: 'gpt-4o',
        maxTokens: 2500,
        temperature: 0.4,
      );

      final jsonStr = _extractJson(response);
      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final thematic = data['thematicAnalysis'] as Map<String, dynamic>? ?? {};
      final methodological =
          data['methodologicalReview'] as Map<String, dynamic>? ?? {};

      return LiteratureReviewAnalysis(
        topic: topic,
        majorThemes: List<String>.from(thematic['majorThemes'] ?? []),
        themeDescriptions:
            Map<String, String>.from(thematic['themeDescriptions'] ?? {}),
        commonMethods: List<String>.from(methodological['commonMethods'] ?? []),
        methodStrengths:
            List<String>.from(methodological['methodStrengths'] ?? []),
        methodWeaknesses:
            List<String>.from(methodological['methodWeaknesses'] ?? []),
        researchGaps: List<String>.from(data['researchGaps'] ?? []),
        debatesAndConflicts:
            List<String>.from(data['debatesAndConflicts'] ?? []),
        synthesizedInsights: data['synthesizedInsights'] ?? '',
        recommendedDirections:
            List<String>.from(data['recommendedDirections'] ?? []),
        suggestedTopics: List<String>.from(data['suggestedTopics'] ?? []),
        overallAssessment: data['overallAssessment'] ?? '',
        analyzedPapersCount: paperTitles.length,
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error analyzing literature: $e');
      rethrow;
    }
  }

  // ============================================================================
  // RESEARCH SUGGESTIONS
  // ============================================================================

  /// Get AI-powered research suggestions based on a topic
  Future<List<ResearchSuggestionAI>> getResearchSuggestions({
    required String topic,
    String? currentResearchFocus,
    int maxSuggestions = 10,
  }) async {
    _ensureInitialized();

    final systemPrompt = '''You are an expert research advisor.
Generate relevant research suggestions for the given topic.

For each suggestion, provide:
1. A specific research direction or paper topic
2. Why it's relevant
3. Key methodological approach to consider
4. Estimated difficulty (easy, medium, hard)
5. Potential impact (low, medium, high)

Format as JSON array:
[
  {
    "title": "...",
    "description": "...",
    "relevance": "...",
    "methodology": "...",
    "difficulty": "medium",
    "potentialImpact": "high",
    "keywords": ["...", "..."],
    "suggestedSources": ["...", "..."]
  }
]''';

    final userPrompt = '''
Research Topic: $topic
${currentResearchFocus != null ? 'Current Focus: $currentResearchFocus' : ''}

Generate $maxSuggestions research suggestions.
''';

    try {
      final response = await _chatGPT.sendChatMessage(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        model: 'gpt-4o-mini', // Use mini for cost efficiency
        maxTokens: 2000,
        temperature: 0.6, // Slightly higher for creativity
      );

      final jsonStr = _extractJson(response);
      final dataList = json.decode(jsonStr) as List;

      return dataList.map((data) {
        final map = data as Map<String, dynamic>;
        return ResearchSuggestionAI(
          title: map['title'] ?? '',
          description: map['description'] ?? '',
          relevance: map['relevance'] ?? '',
          methodology: map['methodology'] ?? '',
          difficulty: _parseDifficulty(map['difficulty']),
          potentialImpact: _parseImpact(map['potentialImpact']),
          keywords: List<String>.from(map['keywords'] ?? []),
          suggestedSources: List<String>.from(map['suggestedSources'] ?? []),
        );
      }).toList();
    } catch (e) {
      Logger.error('Error getting research suggestions: $e');
      return [];
    }
  }

  // ============================================================================
  // FACT CHECKING & VERIFICATION
  // ============================================================================

  /// Verify claims and facts in research text
  Future<FactCheckResult> factCheck({
    required String text,
    String? context,
  }) async {
    _ensureInitialized();

    final systemPrompt =
        '''You are an expert fact-checker and research verifier.
Analyze the provided text and verify the claims made.

For each claim:
1. Identify the claim
2. Assess its verifiability
3. Provide your confidence level (0-100)
4. Note if it needs citation
5. Suggest verification sources

Format as JSON:
{
  "overallCredibility": 85,
  "claims": [
    {
      "claim": "...",
      "isVerifiable": true,
      "confidenceLevel": 90,
      "needsCitation": true,
      "verificationNote": "...",
      "suggestedSources": ["...", "..."]
    }
  ],
  "redFlags": ["...", "..."],
  "recommendations": ["...", "..."]
}''';

    final userMessage =
        '${context != null ? 'Context: $context\n\n' : ''}Text to verify:\n$text';

    try {
      final response = await _chatGPT.sendChatMessage(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userMessage},
        ],
        model: 'gpt-4o',
        maxTokens: 1500,
        temperature: 0.2, // Very low for factual accuracy
      );

      final jsonStr = _extractJson(response);
      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final claimsList = (data['claims'] as List? ?? []).map((c) {
        final claim = c as Map<String, dynamic>;
        return VerifiedClaim(
          claim: claim['claim'] ?? '',
          isVerifiable: claim['isVerifiable'] ?? false,
          confidenceLevel: (claim['confidenceLevel'] ?? 50).toDouble(),
          needsCitation: claim['needsCitation'] ?? true,
          verificationNote: claim['verificationNote'] ?? '',
          suggestedSources: List<String>.from(claim['suggestedSources'] ?? []),
        );
      }).toList();

      return FactCheckResult(
        overallCredibility: (data['overallCredibility'] ?? 50).toDouble(),
        claims: claimsList,
        redFlags: List<String>.from(data['redFlags'] ?? []),
        recommendations: List<String>.from(data['recommendations'] ?? []),
        checkedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error fact-checking: $e');
      rethrow;
    }
  }

  // ============================================================================
  // WRITING IMPROVEMENT
  // ============================================================================

  /// Get AI suggestions to improve academic writing
  Future<WritingImprovement> improveWriting({
    required String text,
    WritingStyle style = WritingStyle.academic,
    bool checkGrammar = true,
    bool improveClarity = true,
    bool enhanceFlow = true,
  }) async {
    _ensureInitialized();

    final styleDesc = switch (style) {
      WritingStyle.academic => 'formal academic',
      WritingStyle.professional => 'professional',
      WritingStyle.journalistic => 'journalistic',
      WritingStyle.technical => 'technical documentation',
    };

    final systemPrompt = '''You are an expert academic editor and writing coach.
Analyze the text and provide comprehensive writing improvements for $styleDesc style.

Provide:
1. Grammar and spelling corrections
2. Clarity improvements
3. Flow and structure suggestions
4. Vocabulary enhancements
5. Overall writing score (0-100)

Format as JSON:
{
  "originalWordCount": 150,
  "improvedText": "...",
  "writingScore": 75,
  "grammarIssues": [
    {"original": "...", "correction": "...", "explanation": "..."}
  ],
  "clarityIssues": [
    {"issue": "...", "suggestion": "..."}
  ],
  "flowSuggestions": ["...", "..."],
  "vocabularyEnhancements": [
    {"original": "...", "enhanced": "...", "reason": "..."}
  ],
  "overallFeedback": "..."
}''';

    try {
      final response = await _chatGPT.sendChatMessage(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': text},
        ],
        model: 'gpt-4o',
        maxTokens: 2000,
        temperature: 0.3,
      );

      final jsonStr = _extractJson(response);
      final data = json.decode(jsonStr) as Map<String, dynamic>;

      final grammarIssues = (data['grammarIssues'] as List? ?? []).map((g) {
        final issue = g as Map<String, dynamic>;
        return GrammarIssue(
          original: issue['original'] ?? '',
          correction: issue['correction'] ?? '',
          explanation: issue['explanation'] ?? '',
        );
      }).toList();

      final clarityIssues = (data['clarityIssues'] as List? ?? []).map((c) {
        final issue = c as Map<String, dynamic>;
        return ClarityIssue(
          issue: issue['issue'] ?? '',
          suggestion: issue['suggestion'] ?? '',
        );
      }).toList();

      final vocabEnhancements =
          (data['vocabularyEnhancements'] as List? ?? []).map((v) {
        final vocab = v as Map<String, dynamic>;
        return VocabularyEnhancement(
          original: vocab['original'] ?? '',
          enhanced: vocab['enhanced'] ?? '',
          reason: vocab['reason'] ?? '',
        );
      }).toList();

      return WritingImprovement(
        originalText: text,
        improvedText: data['improvedText'] ?? text,
        writingScore: (data['writingScore'] ?? 70).toDouble(),
        grammarIssues: grammarIssues,
        clarityIssues: clarityIssues,
        flowSuggestions: List<String>.from(data['flowSuggestions'] ?? []),
        vocabularyEnhancements: vocabEnhancements,
        overallFeedback: data['overallFeedback'] ?? '',
        analyzedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error improving writing: $e');
      rethrow;
    }
  }

  // ============================================================================
  // CITATION GENERATION
  // ============================================================================

  /// Generate properly formatted citation from metadata
  Future<GeneratedCitation> generateCitation({
    required String title,
    String? author,
    String? source,
    String? url,
    int? year,
    required String citationStyle,
  }) async {
    _ensureInitialized();

    final systemPrompt = '''You are an expert citation formatter.
Generate a properly formatted citation in the requested style.

Provide the citation in multiple formats and include:
1. The formatted citation string
2. BibTeX format
3. RIS format
4. In-text citation format
5. Notes about the citation

Format as JSON:
{
  "formattedCitation": "...",
  "bibTeX": "...",
  "ris": "...",
  "inTextCitation": "...",
  "notes": ["...", "..."]
}''';

    final userPrompt = '''
Generate a $citationStyle citation for:
Title: $title
${author != null ? 'Author(s): $author' : ''}
${source != null ? 'Source/Journal: $source' : ''}
${year != null ? 'Year: $year' : ''}
${url != null ? 'URL: $url' : ''}
''';

    try {
      final response = await _chatGPT.sendChatMessage(
        messages: [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        model: 'gpt-4o-mini', // Use mini for simple formatting
        maxTokens: 500,
        temperature: 0.1, // Very low for precise formatting
      );

      final jsonStr = _extractJson(response);
      final data = json.decode(jsonStr) as Map<String, dynamic>;

      return GeneratedCitation(
        formattedCitation: data['formattedCitation'] ?? '',
        bibTeX: data['bibTeX'] ?? '',
        ris: data['ris'] ?? '',
        inTextCitation: data['inTextCitation'] ?? '',
        citationStyle: citationStyle,
        notes: List<String>.from(data['notes'] ?? []),
        generatedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error generating citation: $e');
      rethrow;
    }
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  /// Extract JSON from GPT response (handles markdown code blocks)
  String _extractJson(String response) {
    // Try to find JSON in code block
    final codeBlockMatch =
        RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```').firstMatch(response);
    if (codeBlockMatch != null) {
      return codeBlockMatch.group(1)!.trim();
    }

    // Try to find JSON directly
    final jsonMatch = RegExp(r'[\[{][\s\S]*[\]}]').firstMatch(response);
    if (jsonMatch != null) {
      return jsonMatch.group(0)!;
    }

    return response;
  }

  ResearchDifficulty _parseDifficulty(String? value) {
    return switch (value?.toLowerCase()) {
      'easy' => ResearchDifficulty.easy,
      'hard' => ResearchDifficulty.hard,
      _ => ResearchDifficulty.medium,
    };
  }

  ResearchImpact _parseImpact(String? value) {
    return switch (value?.toLowerCase()) {
      'low' => ResearchImpact.low,
      'high' => ResearchImpact.high,
      _ => ResearchImpact.medium,
    };
  }
}

// ============================================================================
// DATA MODELS
// ============================================================================

enum SummaryLength { brief, medium, comprehensive }

enum WritingStyle { academic, professional, journalistic, technical }

enum ResearchDifficulty { easy, medium, hard }

enum ResearchImpact { low, medium, high }

/// Research paper summary result
class ResearchSummary {
  final String title;
  final String mainThesis;
  final String methodology;
  final List<String> keyFindings;
  final String conclusions;
  final List<String> limitations;
  final List<String> futureResearch;
  final List<String> keywords;
  final String domain;
  final double significanceScore;
  final String executiveSummary;
  final String detailedSummary;
  final DateTime generatedAt;

  ResearchSummary({
    required this.title,
    required this.mainThesis,
    required this.methodology,
    required this.keyFindings,
    required this.conclusions,
    required this.limitations,
    required this.futureResearch,
    required this.keywords,
    required this.domain,
    required this.significanceScore,
    required this.executiveSummary,
    required this.detailedSummary,
    required this.generatedAt,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'mainThesis': mainThesis,
        'methodology': methodology,
        'keyFindings': keyFindings,
        'conclusions': conclusions,
        'limitations': limitations,
        'futureResearch': futureResearch,
        'keywords': keywords,
        'domain': domain,
        'significanceScore': significanceScore,
        'executiveSummary': executiveSummary,
        'detailedSummary': detailedSummary,
        'generatedAt': generatedAt.toIso8601String(),
      };
}

/// Literature review analysis result
class LiteratureReviewAnalysis {
  final String topic;
  final List<String> majorThemes;
  final Map<String, String> themeDescriptions;
  final List<String> commonMethods;
  final List<String> methodStrengths;
  final List<String> methodWeaknesses;
  final List<String> researchGaps;
  final List<String> debatesAndConflicts;
  final String synthesizedInsights;
  final List<String> recommendedDirections;
  final List<String> suggestedTopics;
  final String overallAssessment;
  final int analyzedPapersCount;
  final DateTime generatedAt;

  LiteratureReviewAnalysis({
    required this.topic,
    required this.majorThemes,
    required this.themeDescriptions,
    required this.commonMethods,
    required this.methodStrengths,
    required this.methodWeaknesses,
    required this.researchGaps,
    required this.debatesAndConflicts,
    required this.synthesizedInsights,
    required this.recommendedDirections,
    required this.suggestedTopics,
    required this.overallAssessment,
    required this.analyzedPapersCount,
    required this.generatedAt,
  });
}

/// AI-generated research suggestion
class ResearchSuggestionAI {
  final String title;
  final String description;
  final String relevance;
  final String methodology;
  final ResearchDifficulty difficulty;
  final ResearchImpact potentialImpact;
  final List<String> keywords;
  final List<String> suggestedSources;

  ResearchSuggestionAI({
    required this.title,
    required this.description,
    required this.relevance,
    required this.methodology,
    required this.difficulty,
    required this.potentialImpact,
    required this.keywords,
    required this.suggestedSources,
  });
}

/// Fact check result
class FactCheckResult {
  final double overallCredibility;
  final List<VerifiedClaim> claims;
  final List<String> redFlags;
  final List<String> recommendations;
  final DateTime checkedAt;

  FactCheckResult({
    required this.overallCredibility,
    required this.claims,
    required this.redFlags,
    required this.recommendations,
    required this.checkedAt,
  });
}

/// Verified claim detail
class VerifiedClaim {
  final String claim;
  final bool isVerifiable;
  final double confidenceLevel;
  final bool needsCitation;
  final String verificationNote;
  final List<String> suggestedSources;

  VerifiedClaim({
    required this.claim,
    required this.isVerifiable,
    required this.confidenceLevel,
    required this.needsCitation,
    required this.verificationNote,
    required this.suggestedSources,
  });
}

/// Writing improvement result
class WritingImprovement {
  final String originalText;
  final String improvedText;
  final double writingScore;
  final List<GrammarIssue> grammarIssues;
  final List<ClarityIssue> clarityIssues;
  final List<String> flowSuggestions;
  final List<VocabularyEnhancement> vocabularyEnhancements;
  final String overallFeedback;
  final DateTime analyzedAt;

  WritingImprovement({
    required this.originalText,
    required this.improvedText,
    required this.writingScore,
    required this.grammarIssues,
    required this.clarityIssues,
    required this.flowSuggestions,
    required this.vocabularyEnhancements,
    required this.overallFeedback,
    required this.analyzedAt,
  });
}

class GrammarIssue {
  final String original;
  final String correction;
  final String explanation;

  GrammarIssue({
    required this.original,
    required this.correction,
    required this.explanation,
  });
}

class ClarityIssue {
  final String issue;
  final String suggestion;

  ClarityIssue({
    required this.issue,
    required this.suggestion,
  });
}

class VocabularyEnhancement {
  final String original;
  final String enhanced;
  final String reason;

  VocabularyEnhancement({
    required this.original,
    required this.enhanced,
    required this.reason,
  });
}

/// Generated citation in multiple formats
class GeneratedCitation {
  final String formattedCitation;
  final String bibTeX;
  final String ris;
  final String inTextCitation;
  final String citationStyle;
  final List<String> notes;
  final DateTime generatedAt;

  GeneratedCitation({
    required this.formattedCitation,
    required this.bibTeX,
    required this.ris,
    required this.inTextCitation,
    required this.citationStyle,
    required this.notes,
    required this.generatedAt,
  });
}
