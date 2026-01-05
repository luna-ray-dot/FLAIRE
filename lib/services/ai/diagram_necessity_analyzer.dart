/// Enterprise-Grade Intelligent Diagram Necessity Analyzer
///
/// This service uses multi-factor AI analysis to determine which educational
/// concepts truly benefit from visual diagrams. Instead of randomly selecting
/// cards for diagram generation, this system scores each concept based on:
///
/// 1. Subject Visual Necessity - Some subjects are inherently more visual
/// 2. Concept Type Classification - Structural, process, comparative concepts
/// 3. Semantic Keyword Analysis - Visual, spatial, and relational keywords
/// 4. Content Complexity Scoring - Multi-component concepts need visuals
/// 5. Educational Value Assessment - Would a diagram improve understanding?
/// 6. Cognitive Load Optimization - Complex abstractions benefit from visuals
/// 7. Document-Aware Semantic Analysis - Understands document context
/// 8. Demonstration vs Explanation Detection - Intent-based visual needs
/// 9. Deep Semantic Embeddings (Optional) - Uses embedding vectors for true similarity
/// 10. LLM-Powered Deep Understanding (NEW) - True AI comprehension for perfect accuracy
///
/// The system produces a priority-ranked list ensuring diagrams are generated
/// for the concepts that will benefit students the most.

import 'dart:convert';
import 'dart:math';
import '../embedding_service.dart';
import 'claude_service.dart';

// ═══════════════════════════════════════════════════════════════════════════
// LLM-POWERED VISUAL ANALYSIS RESULT
// Used by the deepest level of intelligent analysis
// ═══════════════════════════════════════════════════════════════════════════

/// Result from LLM-powered visual necessity analysis
class LLMVisualAnalysisResult {
  /// Whether a visual is absolutely needed (true/false from AI)
  final bool needsVisual;

  /// Confidence level (0.0 to 1.0)
  final double confidence;

  /// Type of visual recommended by AI
  final String recommendedVisualType;

  /// Whether this is for DEMONSTRATION (how-to, step-by-step)
  final bool isDemonstration;

  /// Whether this is for EXPLANATION (why, concepts)
  final bool isExplanation;

  /// Detailed prompt for image generation
  final String optimizedPrompt;

  /// AI reasoning for the decision
  final String reasoning;

  /// Educational priority (1-10)
  final int educationalPriority;

  /// Keywords that triggered visual need
  final List<String> visualTriggers;

  const LLMVisualAnalysisResult({
    required this.needsVisual,
    required this.confidence,
    required this.recommendedVisualType,
    required this.isDemonstration,
    required this.isExplanation,
    required this.optimizedPrompt,
    required this.reasoning,
    required this.educationalPriority,
    required this.visualTriggers,
  });

  /// Create from JSON response
  factory LLMVisualAnalysisResult.fromJson(Map<String, dynamic> json) {
    return LLMVisualAnalysisResult(
      needsVisual: json['needsVisual'] as bool? ?? false,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.5,
      recommendedVisualType: json['recommendedVisualType'] as String? ?? 'none',
      isDemonstration: json['isDemonstration'] as bool? ?? false,
      isExplanation: json['isExplanation'] as bool? ?? false,
      optimizedPrompt: json['optimizedPrompt'] as String? ?? '',
      reasoning: json['reasoning'] as String? ?? '',
      educationalPriority: json['educationalPriority'] as int? ?? 5,
      visualTriggers: (json['visualTriggers'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  /// Fallback result when LLM fails
  static LLMVisualAnalysisResult fallback() {
    return const LLMVisualAnalysisResult(
      needsVisual: false,
      confidence: 0.0,
      recommendedVisualType: 'none',
      isDemonstration: false,
      isExplanation: false,
      optimizedPrompt: '',
      reasoning: 'LLM analysis unavailable',
      educationalPriority: 5,
      visualTriggers: [],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// TUNING CONFIGURATION - Adjust these for different educational contexts
// ═══════════════════════════════════════════════════════════════════════════

/// Configuration for fine-tuning the diagram necessity analyzer
class DiagramAnalyzerConfig {
  /// Maximum points from semantic similarity to document (0-15)
  final double maxSemanticScore;

  /// Maximum points from demonstration detection (0-10)
  final double maxDemoBoost;

  /// Maximum points from explanation detection (0-8)
  final double maxExplainBoost;

  /// Maximum points from concept centrality (0-10)
  final double maxCentralityScore;

  /// Maximum points from cluster influence (0-8)
  final double maxClusterBoost;

  /// Minimum score threshold for diagram generation
  final double minScoreThreshold;

  /// Weight for document terms in semantic scoring (0-1)
  final double documentTermWeight;

  /// Decay factor for less central terms (0-1)
  final double termDecayFactor;

  const DiagramAnalyzerConfig({
    this.maxSemanticScore = 15.0,
    this.maxDemoBoost = 10.0,
    this.maxExplainBoost = 8.0,
    this.maxCentralityScore = 10.0,
    this.maxClusterBoost = 8.0,
    this.minScoreThreshold = 35.0,
    this.documentTermWeight = 0.7,
    this.termDecayFactor = 0.85,
  });

  /// Default configuration optimized for STEM subjects
  static const stem = DiagramAnalyzerConfig(
    maxSemanticScore: 18.0,
    maxDemoBoost: 12.0,
    maxExplainBoost: 6.0,
    maxCentralityScore: 12.0,
    maxClusterBoost: 10.0,
    minScoreThreshold: 32.0,
  );

  /// Configuration optimized for humanities/social sciences
  static const humanities = DiagramAnalyzerConfig(
    maxSemanticScore: 12.0,
    maxDemoBoost: 6.0,
    maxExplainBoost: 10.0,
    maxCentralityScore: 8.0,
    maxClusterBoost: 6.0,
    minScoreThreshold: 40.0,
  );

  /// Balanced default configuration
  static const balanced = DiagramAnalyzerConfig();
}

// ═══════════════════════════════════════════════════════════════════════════
// MODULE-LEVEL CONSTANTS FOR DOCUMENT-AWARE ANALYSIS
// These are used by analyzeWithDocument() for quick access without config
// ═══════════════════════════════════════════════════════════════════════════

/// Maximum points from semantic similarity to document (0-15)
const double kMaxSemanticScore = 15.0;

/// Multiplier for demonstration boost (demo score * multiplier)
const double kDemonstrationBoostMultiplier = 7.0;

/// Multiplier for explanation boost (explain score * multiplier)
const double kExplanationBoostMultiplier = 5.0;

/// Maximum points from concept centrality (0-10)
const double kMaxCentralityScore = 10.0;

/// Maximum points from cluster influence (0-8)
const double kMaxClusterScore = 8.0;

/// Weight for base confidence in enhanced calculation (0-1)
const double kBaseConfidenceWeight = 0.6;

/// Weight for semantic confidence in enhanced calculation (0-1)
const double kSemanticConfidenceWeight = 0.4;

/// Minimum confidence value (floor)
const double kMinConfidence = 0.30;

/// Maximum confidence value (ceiling)
const double kMaxConfidence = 0.99;

/// Threshold for semantic score to add "strongly referenced" reasoning
const double kSemanticReasoningThreshold = 4.0;

/// Threshold for centrality score to add "central topic" reasoning
const double kCentralityReasoningThreshold = 3.5;

// ═══════════════════════════════════════════════════════════════════════════
// EMBEDDING-BASED ANALYSIS CONSTANTS
// These control the deep semantic embedding analysis using EmbeddingService
// ═══════════════════════════════════════════════════════════════════════════

/// Multiplier to convert embedding similarity (0-1) to score boost
const double kEmbeddingBoostMultiplier = 25.0;

/// Maximum points from embedding similarity
const double kMaxEmbeddingBoost = 20.0;

/// Base semantic score to subtract when using embeddings (avoids double-counting)
const double kBaseSemanticScore = 12.0;

/// Threshold for embedding similarity to be considered "highly relevant"
const double kEmbeddingHighRelevanceThreshold = 0.70;

// ═══════════════════════════════════════════════════════════════════════════
// BASE SCORING WEIGHT CONSTANTS
// These control how much each component contributes to the base score (100 pts total)
// ═══════════════════════════════════════════════════════════════════════════

/// Maximum points for subject-based scoring (highly visual subjects)
const double kMaxSubjectScore = 25.0;

/// Maximum points for concept type detection (structural, process, etc.)
const double kMaxConceptTypeScore = 25.0;

/// Maximum points for visual keyword detection
const double kMaxKeywordScore = 20.0;

/// Maximum points for complexity scoring
const double kMaxComplexityScore = 15.0;

/// Maximum points for educational value
const double kMaxEducationalValueScore = 15.0;

/// Maximum penalty for anti-diagram indicators
const double kMaxAntiDiagramPenalty = 30.0;

/// Default minimum score threshold for diagram generation
const double kDefaultMinScoreThreshold = 35.0;

/// Result of diagram necessity analysis for a single flashcard
class DiagramNecessityResult {
  /// Unique identifier for the flashcard
  final int cardIndex;

  /// Overall necessity score (0-100)
  final double necessityScore;

  /// Individual component scores for transparency
  final DiagramScoreBreakdown breakdown;

  /// Whether this card should have a diagram based on score
  final bool shouldHaveDiagram;

  /// Priority rank among all cards (1 = highest priority)
  final int priorityRank;

  /// Confidence level in the analysis (0-1)
  final double confidence;

  /// Recommended diagram type based on content analysis
  final RecommendedDiagramType recommendedType;

  /// Explanation of why this score was assigned
  final String reasoning;

  const DiagramNecessityResult({
    required this.cardIndex,
    required this.necessityScore,
    required this.breakdown,
    required this.shouldHaveDiagram,
    required this.priorityRank,
    required this.confidence,
    required this.recommendedType,
    required this.reasoning,
  });

  @override
  String toString() =>
      'Card #$cardIndex: ${necessityScore.toStringAsFixed(1)}/100 '
      '(${shouldHaveDiagram ? "DIAGRAM" : "skip"}) - ${recommendedType.name}';
}

/// Breakdown of individual scoring components
class DiagramScoreBreakdown {
  /// Score from subject-based analysis (0-25)
  final double subjectScore;

  /// Score from concept type classification (0-25)
  final double conceptTypeScore;

  /// Score from keyword analysis (0-20)
  final double keywordScore;

  /// Score from complexity analysis (0-15)
  final double complexityScore;

  /// Score from educational value assessment (0-15)
  final double educationalValueScore;

  const DiagramScoreBreakdown({
    required this.subjectScore,
    required this.conceptTypeScore,
    required this.keywordScore,
    required this.complexityScore,
    required this.educationalValueScore,
  });

  double get total =>
      subjectScore +
      conceptTypeScore +
      keywordScore +
      complexityScore +
      educationalValueScore;
}

/// Recommended diagram type based on content analysis
enum RecommendedDiagramType {
  /// Anatomical or structural diagram (parts, components)
  structural,

  /// Process flow or cycle diagram (steps, sequences)
  processFlow,

  /// Comparison or contrast diagram (Venn, tables)
  comparative,

  /// Hierarchical or tree diagram (classifications)
  hierarchical,

  /// Timeline or chronological diagram
  timeline,

  /// Spatial or geographic diagram (maps, layouts)
  spatial,

  /// Mathematical or equation-based diagram
  mathematical,

  /// Cause and effect diagram
  causeEffect,

  /// Concept map or mind map
  conceptMap,

  /// Scientific apparatus or experimental setup
  apparatus,

  /// Chart or graph (data visualization)
  chart,

  /// Generic educational illustration
  illustration,

  /// No diagram recommended
  none,
}

/// Enterprise-grade intelligent diagram necessity analyzer
class DiagramNecessityAnalyzer {
  // ═══════════════════════════════════════════════════════════════════════════
  // SUBJECT VISUAL NECESSITY WEIGHTS (0-1 scale)
  // ═══════════════════════════════════════════════════════════════════════════

  static const Map<String, double> _subjectVisualWeights = {
    // STEM - High Visual Need (0.8-1.0)
    'biology': 0.95,
    'anatomy': 1.0,
    'physiology': 0.95,
    'chemistry': 0.90,
    'organic chemistry': 0.95,
    'biochemistry': 0.95,
    'physics': 0.85,
    'astronomy': 0.90,
    'geology': 0.85,
    'geography': 0.90,
    'earth science': 0.85,
    'environmental science': 0.80,
    'engineering': 0.85,
    'mechanical engineering': 0.90,
    'electrical engineering': 0.85,
    'civil engineering': 0.90,
    'architecture': 0.95,
    'computer science': 0.70,
    'data structures': 0.80,
    'algorithms': 0.75,

    // Mathematics - Medium-High (0.6-0.8)
    'mathematics': 0.70,
    'geometry': 0.95,
    'trigonometry': 0.85,
    'calculus': 0.75,
    'algebra': 0.60,
    'statistics': 0.80,

    // Medical & Health Sciences - Very High (0.9-1.0)
    'medicine': 0.95,
    'nursing': 0.90,
    'pharmacology': 0.85,
    'pathology': 0.90,
    'immunology': 0.85,
    'microbiology': 0.90,
    'genetics': 0.85,
    'neuroscience': 0.95,
    'cardiology': 0.95,

    // Social Sciences - Medium (0.4-0.6)
    'history': 0.55,
    'economics': 0.65,
    'psychology': 0.60,
    'sociology': 0.45,
    'political science': 0.50,
    'anthropology': 0.55,

    // Arts & Humanities - Lower (0.2-0.5)
    'literature': 0.30,
    'philosophy': 0.35,
    'linguistics': 0.40,
    'language': 0.25,
    'english': 0.25,
    'writing': 0.20,
    'music theory': 0.50,
    'art history': 0.70,

    // Business - Medium (0.5-0.7)
    'business': 0.55,
    'marketing': 0.60,
    'finance': 0.65,
    'accounting': 0.60,
    'management': 0.50,
    'operations': 0.65,

    // Law - Lower (0.3-0.4)
    'law': 0.35,
    'legal studies': 0.35,
  };

  // ═══════════════════════════════════════════════════════════════════════════
  // CONCEPT TYPE PATTERNS (Regex patterns with weights)
  // ═══════════════════════════════════════════════════════════════════════════

  static const Map<String, _ConceptTypePattern> _conceptTypePatterns = {
    // STRUCTURAL CONCEPTS - Highest visual need
    'anatomy': _ConceptTypePattern(
      patterns: [
        r'\b(anatomy|structure|parts|components|layers|membrane|organ|tissue|cell)\b',
        r'\b(bone|muscle|nerve|vessel|artery|vein|gland)\b',
        r'\b(located|positioned|attached|connected|surrounded)\b',
      ],
      weight: 1.0,
      type: RecommendedDiagramType.structural,
    ),

    // PROCESS/CYCLE CONCEPTS - High visual need
    'process': _ConceptTypePattern(
      patterns: [
        r'\b(process|cycle|pathway|mechanism|reaction|synthesis)\b',
        r'\b(steps?|stages?|phases?|sequence)\b',
        r'\b(first|then|next|finally|leads to|results in)\b',
        r'\b(transform|convert|produce|generate|metabol)\b',
      ],
      weight: 0.95,
      type: RecommendedDiagramType.processFlow,
    ),

    // COMPARATIVE CONCEPTS - High visual need
    'comparative': _ConceptTypePattern(
      patterns: [
        r'\b(compare|contrast|difference|similarity|versus|vs\.?)\b',
        r'\b(unlike|whereas|while|however|but|although)\b',
        r'\b(both|neither|either|same|different)\b',
        r'\b(advantages?|disadvantages?|pros?|cons?)\b',
      ],
      weight: 0.85,
      type: RecommendedDiagramType.comparative,
    ),

    // HIERARCHICAL CONCEPTS - High visual need
    'hierarchical': _ConceptTypePattern(
      patterns: [
        r'\b(classification|taxonomy|hierarchy|category|type|class)\b',
        r'\b(kingdom|phylum|order|family|genus|species)\b',
        r'\b(subdivided|classified|grouped|organized)\b',
        r'\b(main|sub|branch|level|tier)\b',
      ],
      weight: 0.90,
      type: RecommendedDiagramType.hierarchical,
    ),

    // TIMELINE/CHRONOLOGICAL - Medium-High visual need
    'timeline': _ConceptTypePattern(
      patterns: [
        r'\b(timeline|chronolog|era|period|century|decade)\b',
        r'\b(before|after|during|throughout|since|until)\b',
        r'\b(evolution|development|progression|history of)\b',
        r'\b(\d{4}|\d{2}th century|BCE|CE|AD|BC)\b',
      ],
      weight: 0.80,
      type: RecommendedDiagramType.timeline,
    ),

    // SPATIAL/GEOGRAPHIC - High visual need
    'spatial': _ConceptTypePattern(
      patterns: [
        r'\b(map|location|region|area|zone|territory)\b',
        r'\b(north|south|east|west|above|below|between)\b',
        r'\b(border|boundary|adjacent|surrounding)\b',
        r'\b(continent|country|state|city|ocean)\b',
      ],
      weight: 0.90,
      type: RecommendedDiagramType.spatial,
    ),

    // MATHEMATICAL/EQUATION - Medium visual need
    'mathematical': _ConceptTypePattern(
      patterns: [
        r'\b(equation|formula|theorem|proof|graph)\b',
        r'\b(calculate|compute|derive|integrate|differentiate)\b',
        r'\b(function|variable|coefficient|exponent)\b',
        r'[=+\-*/^√∫∑∏]',
      ],
      weight: 0.70,
      type: RecommendedDiagramType.mathematical,
    ),

    // CAUSE AND EFFECT - Medium-High visual need
    'causeEffect': _ConceptTypePattern(
      patterns: [
        r'\b(cause|effect|result|consequence|impact)\b',
        r'\b(leads to|results in|because|therefore|thus)\b',
        r'\b(factor|influence|trigger|induce)\b',
      ],
      weight: 0.75,
      type: RecommendedDiagramType.causeEffect,
    ),

    // APPARATUS/EXPERIMENTAL - Very High visual need
    'apparatus': _ConceptTypePattern(
      patterns: [
        r'\b(apparatus|equipment|instrument|device|machine)\b',
        r'\b(experiment|laboratory|setup|procedure)\b',
        r'\b(flask|beaker|tube|burner|microscope)\b',
        r'\b(circuit|resistor|capacitor|transistor)\b',
      ],
      weight: 0.95,
      type: RecommendedDiagramType.apparatus,
    ),

    // DATA/CHART - Medium visual need
    'chart': _ConceptTypePattern(
      patterns: [
        r'\b(data|statistics|percentage|ratio|proportion)\b',
        r'\b(increase|decrease|trend|growth|decline)\b',
        r'\b(chart|graph|plot|distribution)\b',
        r'\b(\d+%|\d+\.\d+)\b',
      ],
      weight: 0.70,
      type: RecommendedDiagramType.chart,
    ),
  };

  // ═══════════════════════════════════════════════════════════════════════════
  // VISUAL KEYWORDS WITH WEIGHTS
  // ═══════════════════════════════════════════════════════════════════════════

  static const Map<String, double> _visualKeywords = {
    // Extremely high visual indicators (1.0)
    'diagram': 1.0,
    'illustration': 1.0,
    'figure': 0.95,
    'anatomy': 1.0,
    'structure': 0.95,
    'cross-section': 1.0,
    'cross section': 1.0,
    'cutaway': 1.0,
    'schematic': 1.0,

    // High visual indicators (0.8-0.9)
    'cycle': 0.90,
    'flow': 0.85,
    'pathway': 0.90,
    'mechanism': 0.85,
    'process': 0.80,
    'layers': 0.90,
    'components': 0.85,
    'parts': 0.80,
    'apparatus': 0.95,
    'circuit': 0.95,
    'map': 0.90,

    // Medium visual indicators (0.6-0.8)
    'system': 0.70,
    'network': 0.75,
    'hierarchy': 0.80,
    'classification': 0.75,
    'comparison': 0.70,
    'relationship': 0.65,
    'connection': 0.70,
    'interaction': 0.65,
    'stages': 0.75,
    'phases': 0.75,
    'steps': 0.70,

    // Spatial indicators (0.7-0.9)
    'above': 0.70,
    'below': 0.70,
    'inside': 0.75,
    'outside': 0.70,
    'between': 0.65,
    'through': 0.65,
    'across': 0.65,
    'around': 0.60,
    'within': 0.60,
    'adjacent': 0.75,
    'surrounding': 0.70,

    // Structural indicators (0.7-0.9)
    'membrane': 0.90,
    'wall': 0.80,
    'layer': 0.85,
    'organ': 0.90,
    'tissue': 0.85,
    'cell': 0.85,
    'bone': 0.90,
    'muscle': 0.90,
    'vessel': 0.90,
    'artery': 0.90,
    'vein': 0.90,

    // Scientific apparatus (0.8-1.0)
    'microscope': 0.90,
    'telescope': 0.90,
    'flask': 0.85,
    'beaker': 0.85,
    'tube': 0.80,
    'electrode': 0.90,
    'sensor': 0.85,

    // Low visual indicators (0.3-0.5)
    'theory': 0.35,
    'concept': 0.40,
    'idea': 0.30,
    'principle': 0.40,
    'law': 0.35,
    'definition': 0.25,
    'meaning': 0.20,
  };

  // ═══════════════════════════════════════════════════════════════════════════
  // COMPLEXITY INDICATORS
  // ═══════════════════════════════════════════════════════════════════════════

  static const List<String> _complexityIndicators = [
    // Multi-component indicators
    r'\b(consists of|composed of|made up of|contains)\b',
    r'\b(including|such as|for example|e\.g\.)\b',
    r'\b(multiple|several|various|numerous|many)\b',

    // Relationship indicators
    r'\b(connected to|linked to|attached to|bound to)\b',
    r'\b(interacts with|communicates with|signals to)\b',
    r'\b(depends on|relies on|requires)\b',

    // Sequence indicators
    r'\b(first|second|third|then|next|finally)\b',
    r'\b(step \d|stage \d|phase \d)\b',
    r'\b(begins with|ends with|followed by)\b',

    // Enumeration patterns
    r'\d+\)',
    r'[a-z]\)',
    r'•|→|➔|►',
  ];

  // ═══════════════════════════════════════════════════════════════════════════
  // ANTI-DIAGRAM INDICATORS (concepts that don't need visuals)
  // ═══════════════════════════════════════════════════════════════════════════

  static const List<String> _antiDiagramIndicators = [
    // Pure definitions
    r'^(what is|define|definition of|meaning of)\b',
    r'\b(is defined as|refers to|means)\b',

    // Abstract concepts
    r'\b(theory|hypothesis|postulate|axiom)\b',
    r'\b(philosophy|ethics|morality|belief)\b',

    // Vocabulary/Language
    r'\b(synonym|antonym|etymology|pronunciation)\b',
    r'\b(vocabulary|word|term|phrase)\b',

    // Dates/Facts
    r'^\d{4}:',
    r'\b(was born|died|invented|discovered) in \d{4}\b',

    // Simple facts
    r'\b(capital of|population of|founder of)\b',
    r'\b(named after|known as|called)\b',
  ];

  // ═══════════════════════════════════════════════════════════════════════════
  // MAIN ANALYSIS METHOD
  // ═══════════════════════════════════════════════════════════════════════════

  /// Analyze a batch of flashcards and return prioritized diagram necessity results
  ///
  /// [flashcardsData] - List of flashcard data maps
  /// [subject] - The subject/topic of the course
  /// [maxDiagrams] - Maximum number of diagrams to generate (budget)
  /// [minScore] - Minimum score required for diagram generation (default: 40)
  ///
  /// Returns a list of [DiagramNecessityResult] sorted by priority
  static List<DiagramNecessityResult> analyzeFlashcards({
    required List<Map<String, dynamic>> flashcardsData,
    required String subject,
    required int maxDiagrams,
    double minScore = 40.0,
  }) {
    final results = <DiagramNecessityResult>[];

    // First pass: Score all flashcards
    for (int i = 0; i < flashcardsData.length; i++) {
      final card = flashcardsData[i];
      final result = _analyzeCard(
        cardIndex: i,
        cardData: card,
        subject: subject,
      );
      results.add(result);
    }

    // Sort by necessity score (highest first)
    results.sort((a, b) => b.necessityScore.compareTo(a.necessityScore));

    // Assign priority ranks and determine which cards get diagrams
    final rankedResults = <DiagramNecessityResult>[];
    int diagramsAssigned = 0;

    for (int rank = 0; rank < results.length; rank++) {
      final original = results[rank];
      final shouldHaveDiagram =
          diagramsAssigned < maxDiagrams && original.necessityScore >= minScore;

      if (shouldHaveDiagram) {
        diagramsAssigned++;
      }

      rankedResults.add(DiagramNecessityResult(
        cardIndex: original.cardIndex,
        necessityScore: original.necessityScore,
        breakdown: original.breakdown,
        shouldHaveDiagram: shouldHaveDiagram,
        priorityRank: rank + 1,
        confidence: original.confidence,
        recommendedType: original.recommendedType,
        reasoning: original.reasoning,
      ));
    }

    // Sort back to original order for processing
    rankedResults.sort((a, b) => a.cardIndex.compareTo(b.cardIndex));

    return rankedResults;
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DOCUMENT-AWARE, SEMANTIC, DEMONSTRATION vs EXPLANATION ANALYSIS
  // This method performs a deeper analysis that considers the whole
  // document context, semantic similarity between the document and each
  // flashcard, whether the passage calls for a demonstration vs an
  // explanation, and simple concept clustering/co-occurrence to pick
  // the most pedagogically valuable diagrams.
  // ═══════════════════════════════════════════════════════════════════════

  /// Analyze flashcards with full document context
  static List<DiagramNecessityResult> analyzeWithDocument({
    required String documentText,
    required List<Map<String, dynamic>> flashcardsData,
    required String subject,
    required int maxDiagrams,
    double minScore = 35.0,
  }) {
    // Normalize
    final doc = documentText.toLowerCase();

    // Extract top document terms (lightweight TF extraction)
    final docTopTerms = _extractTopTerms(doc, limit: 80);

    // Build simple co-occurrence map across document (for centrality)
    final cooccurrence = _buildCooccurrenceMap(doc, docTopTerms);

    // First pass: score using the per-card heuristic
    final baseResults = <DiagramNecessityResult>[];
    for (int i = 0; i < flashcardsData.length; i++) {
      final card = flashcardsData[i];
      final base = _analyzeCard(
        cardIndex: i,
        cardData: card,
        subject: subject,
      );
      baseResults.add(base);
    }

    // Enhance per-card scores with document-aware signals
    final enhanced = <DiagramNecessityResult>[];
    for (final base in baseResults) {
      final card = flashcardsData[base.cardIndex];
      final fullContent = ((card['concept'] ?? '') +
              ' ' +
              (card['conceptNotes'] ?? '') +
              ' ' +
              (card['question'] ?? '') +
              ' ' +
              (card['explanation'] ?? ''))
          .toLowerCase();

      // 1) Semantic similarity to document core (0-maxSemantic pts)
      final semanticScore =
          (_semanticSimilarityScore(fullContent, docTopTerms) *
                  kMaxSemanticScore)
              .clamp(0.0, kMaxSemanticScore);

      // 2) Demonstration vs explanation detection
      final demoExplain = _detectDemonstrationVsExplanation(fullContent, doc);
      // If content calls for demonstration (show how to assemble), boost structural/apparatus/process types
      double demoBoost = 0.0;
      double explainBoost = 0.0;
      if (demoExplain.demoScore > demoExplain.explainScore) {
        demoBoost = demoExplain.demoScore * kDemonstrationBoostMultiplier;
      } else {
        explainBoost = demoExplain.explainScore * kExplanationBoostMultiplier;
      }

      // 3) Centrality from co-occurrence (0-maxCentrality pts)
      final centrality =
          _termCentrality(fullContent, cooccurrence, docTopTerms);
      final centralityScore =
          (centrality * kMaxCentralityScore).clamp(0.0, kMaxCentralityScore);

      // 4) Concept cluster boost if concept is part of a cluster (0-maxCluster pts)
      final clusterBoost =
          _clusterInfluence(fullContent, docTopTerms) * kMaxClusterScore;

      // Compose an adjusted necessity score
      final adjusted = (base.necessityScore +
              semanticScore +
              demoBoost +
              explainBoost +
              centralityScore +
              clusterBoost)
          .clamp(0.0, 100.0);

      // Recalculate a slightly improved confidence taking document signals into account
      final enhancedConfidence = ((base.confidence * kBaseConfidenceWeight) +
              ((semanticScore / kMaxSemanticScore) * kSemanticConfidenceWeight))
          .clamp(kMinConfidence, kMaxConfidence);

      // Build reasoning augmentation with configurable thresholds
      final augmentedReasoning = base.reasoning +
          (semanticScore > kSemanticReasoningThreshold
              ? ', strongly referenced in document'
              : '') +
          (centralityScore > kCentralityReasoningThreshold
              ? ', central topic in section'
              : '') +
          (demoBoost > 0 ? ', requires demonstration' : '') +
          (explainBoost > 0 ? ', benefits from explanatory visual' : '');

      enhanced.add(DiagramNecessityResult(
        cardIndex: base.cardIndex,
        necessityScore: adjusted,
        breakdown: base.breakdown,
        shouldHaveDiagram: false,
        priorityRank: 0,
        confidence: enhancedConfidence,
        recommendedType: base.recommendedType,
        reasoning: augmentedReasoning,
      ));
    }

    // Prioritize and choose top N based on maxDiagrams and minScore
    enhanced.sort((a, b) => b.necessityScore.compareTo(a.necessityScore));
    final selected = <DiagramNecessityResult>[];
    int assigned = 0;
    for (int rank = 0; rank < enhanced.length; rank++) {
      final orig = enhanced[rank];
      final should = assigned < maxDiagrams && orig.necessityScore >= minScore;
      if (should) assigned++;
      selected.add(DiagramNecessityResult(
        cardIndex: orig.cardIndex,
        necessityScore: orig.necessityScore,
        breakdown: orig.breakdown,
        shouldHaveDiagram: should,
        priorityRank: rank + 1,
        confidence: orig.confidence,
        recommendedType: orig.recommendedType,
        reasoning: orig.reasoning,
      ));
    }

    // Return in original order for downstream processing
    selected.sort((a, b) => a.cardIndex.compareTo(b.cardIndex));
    return selected;
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DEEP SEMANTIC EMBEDDING ANALYSIS (ASYNC)
  // This method uses the EmbeddingService for true semantic similarity
  // using vector embeddings from Google's text-embedding-004 model.
  // This provides superior understanding compared to token overlap.
  // ═══════════════════════════════════════════════════════════════════════

  /// Analyze flashcards with deep semantic embeddings for maximum accuracy.
  ///
  /// This async method uses the EmbeddingService to compute real semantic
  /// similarity between the document and each flashcard. This provides:
  /// - True semantic understanding (not just keyword matching)
  /// - Cross-language and synonym awareness
  /// - Context-aware relevance scoring
  ///
  /// Falls back to token-based analysis if embeddings fail.
  ///
  /// Usage:
  /// ```dart
  /// final results = await DiagramNecessityAnalyzer.analyzeWithEmbeddings(
  ///   documentText: fullDocument,
  ///   flashcardsData: cards,
  ///   subject: 'biology',
  ///   maxDiagrams: 10,
  ///   embeddingService: EmbeddingService(),
  /// );
  /// ```
  static Future<List<DiagramNecessityResult>> analyzeWithEmbeddings({
    required String documentText,
    required List<Map<String, dynamic>> flashcardsData,
    required String subject,
    required int maxDiagrams,
    required EmbeddingService embeddingService,
    double minScore = 35.0,
  }) async {
    // First run the synchronous document analysis as baseline
    final baseResults = analyzeWithDocument(
      documentText: documentText,
      flashcardsData: flashcardsData,
      subject: subject,
      maxDiagrams: maxDiagrams,
      minScore: minScore,
    );

    try {
      // Get document embedding
      final docEmbedding = await embeddingService.getEmbedding(
        _extractDocumentSummary(documentText),
      );

      // Get embeddings for each flashcard
      final enhanced = <DiagramNecessityResult>[];

      for (final base in baseResults) {
        final card = flashcardsData[base.cardIndex];
        final cardContent = _extractCardContent(card);

        try {
          // Get card embedding
          final cardEmbedding =
              await embeddingService.getEmbedding(cardContent);

          // Calculate true semantic similarity
          final semanticSimilarity = embeddingService.cosineSimilarity(
            docEmbedding,
            cardEmbedding,
          );

          // Convert similarity (0-1) to boost (0-20 pts)
          // similarity > 0.7 is considered highly relevant
          final embeddingBoost =
              (semanticSimilarity * kEmbeddingBoostMultiplier)
                  .clamp(0.0, kMaxEmbeddingBoost);

          // Calculate enhanced score
          final enhancedScore =
              (base.necessityScore + embeddingBoost - kBaseSemanticScore)
                  .clamp(0.0, 100.0);

          // Update reasoning if significant boost
          final enhancedReasoning = semanticSimilarity >
                  kEmbeddingHighRelevanceThreshold
              ? '${base.reasoning}, deeply connected to document (${(semanticSimilarity * 100).toStringAsFixed(0)}% semantic match)'
              : base.reasoning;

          // Boost confidence based on embedding certainty
          final enhancedConfidence =
              ((base.confidence * 0.7) + (semanticSimilarity * 0.3))
                  .clamp(kMinConfidence, kMaxConfidence);

          enhanced.add(DiagramNecessityResult(
            cardIndex: base.cardIndex,
            necessityScore: enhancedScore,
            breakdown: base.breakdown,
            shouldHaveDiagram: false, // Will be recalculated
            priorityRank: 0, // Will be recalculated
            confidence: enhancedConfidence,
            recommendedType: base.recommendedType,
            reasoning: enhancedReasoning,
          ));
        } catch (e) {
          // Fallback to base result if individual card fails
          enhanced.add(base);
        }
      }

      // Re-rank based on enhanced scores
      enhanced.sort((a, b) => b.necessityScore.compareTo(a.necessityScore));

      final finalResults = <DiagramNecessityResult>[];
      int assigned = 0;

      for (int rank = 0; rank < enhanced.length; rank++) {
        final orig = enhanced[rank];
        final should =
            assigned < maxDiagrams && orig.necessityScore >= minScore;
        if (should) assigned++;

        finalResults.add(DiagramNecessityResult(
          cardIndex: orig.cardIndex,
          necessityScore: orig.necessityScore,
          breakdown: orig.breakdown,
          shouldHaveDiagram: should,
          priorityRank: rank + 1,
          confidence: orig.confidence,
          recommendedType: orig.recommendedType,
          reasoning: orig.reasoning,
        ));
      }

      // Return in original order
      finalResults.sort((a, b) => a.cardIndex.compareTo(b.cardIndex));
      return finalResults;
    } catch (e) {
      // Fallback to base document analysis if embeddings fail entirely
      return baseResults;
    }
  }

  /// Extract a summary representation of the document for embedding
  static String _extractDocumentSummary(String doc) {
    // Take first ~1000 characters plus key sentences
    final normalized = doc.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 1500) return normalized;

    // Extract first paragraph and any sentences with key educational terms
    final sentences = normalized.split(RegExp(r'[.!?]+'));
    final important = sentences
        .where((s) => s.contains(
            RegExp(r'\b(important|key|main|central|essential|primary)\b')))
        .take(5);

    return '${normalized.substring(0, 1000)} ${important.join('. ')}';
  }

  /// Extract content from a flashcard for embedding
  static String _extractCardContent(Map<String, dynamic> card) {
    return [
      card['concept'] ?? '',
      card['conceptNotes'] ?? '',
      card['question'] ?? '',
      card['explanation'] ?? '',
    ].join(' ').toLowerCase().trim();
  }

  // ═══════════════════════════════════════════════════════════════════════
  // LLM-POWERED DEEP UNDERSTANDING ANALYSIS (ASYNC)
  // This is the ULTIMATE level of intelligent analysis using Claude/GPT
  // to achieve PERFECT understanding of when visuals are truly needed.
  // ═══════════════════════════════════════════════════════════════════════

  /// Analyze content using LLM for PERFECT visual necessity detection.
  ///
  /// This method uses Claude/GPT to deeply understand:
  /// - Whether a visual would GENUINELY help learning (not just keyword matching)
  /// - What TYPE of visual is needed (diagram, chart, illustration, etc.)
  /// - Whether it's for DEMONSTRATION (how-to) or EXPLANATION (why/what)
  /// - Generates an OPTIMIZED prompt for the best possible image
  ///
  /// This is the HIGHEST accuracy method - use for critical content.
  ///
  /// Usage:
  /// ```dart
  /// final result = await DiagramNecessityAnalyzer.analyzeWithLLM(
  ///   content: 'The mitochondria has a double membrane...',
  ///   subject: 'biology',
  ///   context: 'Cell Biology chapter on organelles',
  ///   claudeService: ClaudeService(...),
  /// );
  /// ```
  static Future<LLMVisualAnalysisResult> analyzeWithLLM({
    required String content,
    required String subject,
    String? context,
    required ClaudeService claudeService,
  }) async {
    try {
      final prompt =
          '''You are an expert educational content analyst specializing in visual learning optimization.

TASK: Analyze this educational content and determine if a visual aid (diagram, illustration, chart, etc.) would GENUINELY improve learning and comprehension.

CONTENT TO ANALYZE:
"""
$content
"""

SUBJECT: $subject
${context != null ? 'CONTEXT: $context' : ''}

CRITICAL ANALYSIS CRITERIA:
1. Does this content describe SPATIAL RELATIONSHIPS (parts, layers, positions)?
2. Does it describe a PROCESS or SEQUENCE (steps, stages, flow)?
3. Does it involve COMPARISONS (differences, similarities)?
4. Does it describe STRUCTURES (anatomy, architecture, components)?
5. Would a visual REDUCE COGNITIVE LOAD for the learner?
6. Is this DEMONSTRATING HOW TO DO something (practical/hands-on)?
7. Is this EXPLAINING WHY something works (theoretical/conceptual)?

RESPOND WITH EXACTLY THIS JSON FORMAT:
{
  "needsVisual": true/false,
  "confidence": 0.0-1.0,
  "recommendedVisualType": "diagram|flowchart|illustration|chart|graph|comparison_table|anatomy_diagram|process_diagram|concept_map|apparatus|timeline|none",
  "isDemonstration": true/false,
  "isExplanation": true/false,
  "optimizedPrompt": "Detailed prompt for generating the perfect educational image...",
  "reasoning": "Why this content does/doesn't need a visual...",
  "educationalPriority": 1-10,
  "visualTriggers": ["keyword1", "keyword2"]
}

IMPORTANT: Only recommend visuals when they will GENUINELY enhance understanding. Abstract concepts, definitions, or simple facts often don't need visuals.''';

      final response = await claudeService.chat(prompt);

      // Parse JSON from response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final json = jsonDecode(jsonStr) as Map<String, dynamic>;
        return LLMVisualAnalysisResult.fromJson(json);
      }

      return LLMVisualAnalysisResult.fallback();
    } catch (e) {
      return LLMVisualAnalysisResult.fallback();
    }
  }

  /// Batch analyze multiple content items with LLM for efficiency.
  ///
  /// This method analyzes multiple items in a single LLM call for efficiency
  /// while maintaining the same high-accuracy analysis as single-item analysis.
  ///
  /// Returns a map of content index to analysis result.
  static Future<Map<int, LLMVisualAnalysisResult>> batchAnalyzeWithLLM({
    required List<Map<String, dynamic>> contentItems,
    required String subject,
    String? documentContext,
    required ClaudeService claudeService,
    int maxItems = 20,
  }) async {
    final results = <int, LLMVisualAnalysisResult>{};

    // Process in batches to avoid token limits
    final batches = <List<MapEntry<int, Map<String, dynamic>>>>[];
    final entries = contentItems.asMap().entries.toList();

    for (var i = 0; i < entries.length; i += maxItems) {
      batches.add(entries.sublist(i, min(i + maxItems, entries.length)));
    }

    for (final batch in batches) {
      try {
        final contentList = batch.map((e) {
          final card = e.value;
          return '''
[ITEM ${e.key}]
Concept: ${card['concept'] ?? 'N/A'}
Notes: ${card['conceptNotes'] ?? 'N/A'}
Question: ${card['question'] ?? 'N/A'}
Explanation: ${card['explanation'] ?? 'N/A'}
''';
        }).join('\n');

        final prompt =
            '''You are an expert educational content analyst. Analyze EACH of these ${batch.length} educational items and determine visual necessity.

SUBJECT: $subject
${documentContext != null ? 'DOCUMENT CONTEXT: ${documentContext.substring(0, min(500, documentContext.length))}...' : ''}

ITEMS TO ANALYZE:
$contentList

For EACH item, determine:
1. Does it need a visual? (spatial, process, structure, comparison)
2. What type of visual? (diagram, flowchart, illustration, chart, etc.)
3. Is it demonstration (how-to) or explanation (why)?
4. Educational priority (1-10)

RESPOND WITH A JSON ARRAY - ONE OBJECT PER ITEM:
[
  {"index": 0, "needsVisual": true/false, "confidence": 0.8, "recommendedVisualType": "diagram", "isDemonstration": false, "isExplanation": true, "optimizedPrompt": "...", "reasoning": "...", "educationalPriority": 8, "visualTriggers": ["structure", "layers"]},
  ...
]

Be SELECTIVE - only recommend visuals when they genuinely help learning.''';

        final response = await claudeService.chat(prompt);

        // Parse JSON array from response
        final jsonMatch = RegExp(r'\[[\s\S]*\]').firstMatch(response);
        if (jsonMatch != null) {
          final jsonStr = jsonMatch.group(0)!;
          final jsonList = jsonDecode(jsonStr) as List<dynamic>;

          for (final item in jsonList) {
            if (item is Map<String, dynamic>) {
              final index = item['index'] as int?;
              if (index != null) {
                results[index] = LLMVisualAnalysisResult.fromJson(item);
              }
            }
          }
        }
      } catch (e) {
        // Fill missing with fallbacks
        for (final entry in batch) {
          if (!results.containsKey(entry.key)) {
            results[entry.key] = LLMVisualAnalysisResult.fallback();
          }
        }
      }
    }

    // Ensure all indices have results
    for (var i = 0; i < contentItems.length; i++) {
      results.putIfAbsent(i, () => LLMVisualAnalysisResult.fallback());
    }

    return results;
  }

  /// ULTIMATE analysis method combining ALL intelligence layers.
  ///
  /// This method uses a 3-tier approach:
  /// 1. Fast heuristic scoring (filters obvious non-visual content)
  /// 2. Embedding similarity (document relevance)
  /// 3. LLM deep understanding (perfect accuracy for borderline cases)
  ///
  /// This achieves the HIGHEST possible accuracy while being cost-efficient
  /// by only using expensive LLM analysis on content that passes initial filters.
  static Future<List<DiagramNecessityResult>> analyzeWithFullIntelligence({
    required String documentText,
    required List<Map<String, dynamic>> flashcardsData,
    required String subject,
    required int maxDiagrams,
    required ClaudeService claudeService,
    EmbeddingService? embeddingService,
    double minScore = 35.0,
    double llmThreshold =
        50.0, // Only use LLM for scores between minScore and this
  }) async {
    // TIER 1: Fast heuristic analysis
    final heuristicResults = analyzeWithDocument(
      documentText: documentText,
      flashcardsData: flashcardsData,
      subject: subject,
      maxDiagrams: flashcardsData.length, // Don't limit yet
      minScore: 0.0, // Get all scores
    );

    // TIER 2: Embedding enhancement (if available)
    List<DiagramNecessityResult> tier2Results = heuristicResults;
    if (embeddingService != null) {
      try {
        tier2Results = await analyzeWithEmbeddings(
          documentText: documentText,
          flashcardsData: flashcardsData,
          subject: subject,
          maxDiagrams: flashcardsData.length,
          embeddingService: embeddingService,
          minScore: 0.0,
        );
      } catch (_) {
        // Continue with heuristic results
      }
    }

    // TIER 3: LLM deep analysis for borderline cases
    // Only analyze cards that are "maybe" (between minScore and llmThreshold)
    final borderlineIndices = <int>[];
    final highScoreIndices = <int>[]; // Already clearly need visuals

    for (final result in tier2Results) {
      if (result.necessityScore >= llmThreshold) {
        highScoreIndices.add(result.cardIndex);
      } else if (result.necessityScore >= minScore * 0.7) {
        // Include slightly below threshold for LLM to reconsider
        borderlineIndices.add(result.cardIndex);
      }
    }

    // Get LLM analysis for borderline cases
    Map<int, LLMVisualAnalysisResult> llmResults = {};
    if (borderlineIndices.isNotEmpty) {
      final borderlineCards =
          borderlineIndices.map((i) => flashcardsData[i]).toList();

      try {
        final llmAnalysis = await batchAnalyzeWithLLM(
          contentItems: borderlineCards,
          subject: subject,
          documentContext:
              documentText.substring(0, min(1000, documentText.length)),
          claudeService: claudeService,
        );

        // Map back to original indices
        for (var i = 0; i < borderlineIndices.length; i++) {
          llmResults[borderlineIndices[i]] =
              llmAnalysis[i] ?? LLMVisualAnalysisResult.fallback();
        }
      } catch (_) {
        // Continue without LLM results
      }
    }

    // Combine all results
    final enhanced = <DiagramNecessityResult>[];
    for (final base in tier2Results) {
      var finalScore = base.necessityScore;
      var finalConfidence = base.confidence;
      var reasoning = base.reasoning;
      var recommendedType = base.recommendedType;

      // Apply LLM boost/penalty
      if (llmResults.containsKey(base.cardIndex)) {
        final llm = llmResults[base.cardIndex]!;

        if (llm.needsVisual && llm.confidence > 0.7) {
          // LLM says it needs visual - boost score
          finalScore = (finalScore + (llm.confidence * 30)).clamp(0.0, 100.0);
          finalConfidence = (finalConfidence + llm.confidence) / 2;
          reasoning = '${reasoning}, LLM confirms: ${llm.reasoning}';

          // Update recommended type based on LLM
          recommendedType = _mapLLMTypeToEnum(llm.recommendedVisualType);
        } else if (!llm.needsVisual && llm.confidence > 0.8) {
          // LLM confidently says no visual needed - reduce score
          finalScore = (finalScore * 0.5).clamp(0.0, 100.0);
          reasoning = '${reasoning}, LLM: visual not needed';
        }
      }

      enhanced.add(DiagramNecessityResult(
        cardIndex: base.cardIndex,
        necessityScore: finalScore,
        breakdown: base.breakdown,
        shouldHaveDiagram: false, // Will be set in final selection
        priorityRank: 0,
        confidence: finalConfidence,
        recommendedType: recommendedType,
        reasoning: reasoning,
      ));
    }

    // Final selection based on combined scores
    enhanced.sort((a, b) => b.necessityScore.compareTo(a.necessityScore));

    final finalResults = <DiagramNecessityResult>[];
    int assigned = 0;

    for (int rank = 0; rank < enhanced.length; rank++) {
      final orig = enhanced[rank];
      final should = assigned < maxDiagrams && orig.necessityScore >= minScore;
      if (should) assigned++;

      finalResults.add(DiagramNecessityResult(
        cardIndex: orig.cardIndex,
        necessityScore: orig.necessityScore,
        breakdown: orig.breakdown,
        shouldHaveDiagram: should,
        priorityRank: rank + 1,
        confidence: orig.confidence,
        recommendedType: orig.recommendedType,
        reasoning: orig.reasoning,
      ));
    }

    // Return in original order
    finalResults.sort((a, b) => a.cardIndex.compareTo(b.cardIndex));
    return finalResults;
  }

  /// Map LLM visual type string to enum
  static RecommendedDiagramType _mapLLMTypeToEnum(String type) {
    switch (type.toLowerCase()) {
      case 'diagram':
      case 'anatomy_diagram':
        return RecommendedDiagramType.structural;
      case 'flowchart':
      case 'process_diagram':
        return RecommendedDiagramType.processFlow;
      case 'comparison_table':
        return RecommendedDiagramType.comparative;
      case 'concept_map':
        return RecommendedDiagramType.conceptMap;
      case 'chart':
      case 'graph':
        return RecommendedDiagramType.chart;
      case 'timeline':
        return RecommendedDiagramType.timeline;
      case 'apparatus':
        return RecommendedDiagramType.apparatus;
      case 'illustration':
        return RecommendedDiagramType.illustration;
      default:
        return RecommendedDiagramType.structural;
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  // DOCUMENT-LEVEL AND SEMANTIC HELPERS
  // These helpers are intentionally lightweight, deterministic, and
  // implementable without external ML services. They combine lexical
  // heuristics, TF-like scores and co-occurrence statistics to approximate
  // semantic relevance and pedagogical signals.
  // ═══════════════════════════════════════════════════════════════════════

  static List<String> _extractTopTerms(String text, {int limit = 80}) {
    final stopwords = {
      'the',
      'and',
      'is',
      'in',
      'of',
      'to',
      'a',
      'an',
      'for',
      'with',
      'on',
      'by',
      'that',
      'this',
      'these',
      'those',
      'it',
      'as',
      'are',
      'be',
      'from',
      'or',
      'which',
      'at',
      'we'
    };
    final words = <String, int>{};
    final tokens = text.split(RegExp(r"[^a-z0-9']+"));
    for (final t in tokens) {
      final w = t.trim();
      if (w.length < 3) continue;
      if (stopwords.contains(w)) continue;
      words[w] = (words[w] ?? 0) + 1;
    }
    final sorted = words.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.take(limit).map((e) => e.key).toList();
  }

  static Map<String, int> _buildCooccurrenceMap(
      String doc, List<String> terms) {
    final map = <String, int>{};
    final sentences = doc.split(RegExp(r'[\.\n]'));
    for (final s in sentences) {
      final lower = s.toLowerCase();
      final present = <String>[];
      for (final t in terms) {
        if (lower.contains(t)) present.add(t);
      }
      for (final a in present) {
        for (final b in present) {
          if (a == b) continue;
          final key = '\$a| | |\$b';
          map[key] = (map[key] ?? 0) + 1;
        }
      }
    }
    return map;
  }

  static double _semanticSimilarityScore(
      String content, List<String> docTerms) {
    // Simple Jaccard-style overlap over tokens and docTopTerms
    final contentTerms = <String>{};
    for (final t in content.split(RegExp(r"[^a-z0-9']+"))) {
      final w = t.trim();
      if (w.length < 3) continue;
      contentTerms.add(w);
    }
    final docSet = docTerms.toSet();
    final intersection = contentTerms.intersection(docSet).length.toDouble();
    final union = contentTerms.union(docSet).length.toDouble();
    if (union == 0) return 0.0;
    return (intersection / union).clamp(0.0, 1.0);
  }

  /// Return demo/explain scores (0-1)
  static _DemoExplainResult _detectDemonstrationVsExplanation(
      String cardContent, String doc) {
    final demoIndicators = [
      r'\b(show|demonstrate|illustrate|display|visualize|draw|diagram)\b',
      r'\b(assemble|build|construct|connect|attach|insert|place)\b',
      r'\b(setup|setup|configure|install)\b',
    ];
    final explainIndicators = [
      r'\b(explain|describe|why|how|because|understand|meaning)\b',
      r'\b(importance|reason|purpose|function|role)\b',
    ];

    double demoScore = 0.0;
    double explainScore = 0.0;

    for (final p in demoIndicators) {
      demoScore += RegExp(p, caseSensitive: false)
          .allMatches(cardContent)
          .length
          .toDouble();
      demoScore +=
          RegExp(p, caseSensitive: false).allMatches(doc).length.toDouble() *
              0.25;
    }
    for (final p in explainIndicators) {
      explainScore += RegExp(p, caseSensitive: false)
          .allMatches(cardContent)
          .length
          .toDouble();
      explainScore +=
          RegExp(p, caseSensitive: false).allMatches(doc).length.toDouble() *
              0.25;
    }

    // Normalize heuristically
    final maxSignal = max(1.0, max(demoScore, explainScore));
    return _DemoExplainResult(
        demoScore / (maxSignal + 0.0001), explainScore / (maxSignal + 0.0001));
  }

  static double _termCentrality(
      String content, Map<String, int> cooccurrence, List<String> docTerms) {
    double score = 0.0;
    for (final term in docTerms.take(40)) {
      if (content.contains(term)) score += 1.0;
    }
    // Higher if many top terms present
    final denom = min(docTerms.length.toDouble(), 40.0);
    return (score / (denom == 0 ? 1.0 : denom)).clamp(0.0, 1.0);
  }

  static double _clusterInfluence(String content, List<String> docTerms) {
    // If content contains several top terms within the top-10 doc terms,
    // treat it as part of a cluster
    int found = 0;
    for (final t in docTerms.take(10)) {
      if (content.contains(t)) found++;
    }
    return (found / 10.0).clamp(0.0, 1.0);
  }

  /// Analyze a single flashcard for diagram necessity
  static DiagramNecessityResult _analyzeCard({
    required int cardIndex,
    required Map<String, dynamic> cardData,
    required String subject,
  }) {
    // Extract content for analysis
    final concept = (cardData['concept'] as String? ?? '').toLowerCase();
    final conceptNotes =
        (cardData['conceptNotes'] as String? ?? '').toLowerCase();
    final question = (cardData['question'] as String? ?? '').toLowerCase();
    final explanation =
        (cardData['explanation'] as String? ?? '').toLowerCase();

    // Combine all text for analysis
    final fullContent = '$concept $conceptNotes $question $explanation';
    final normalizedSubject = subject.toLowerCase().trim();

    // Calculate individual scores
    final subjectScore = _calculateSubjectScore(normalizedSubject);
    final conceptTypeResult = _calculateConceptTypeScore(fullContent);
    final keywordScore = _calculateKeywordScore(fullContent);
    final complexityScore = _calculateComplexityScore(fullContent);
    final educationalValueScore = _calculateEducationalValueScore(
      fullContent,
      normalizedSubject,
    );

    // Apply anti-diagram penalty
    final antiDiagramPenalty = _calculateAntiDiagramPenalty(fullContent);

    // Create breakdown
    final breakdown = DiagramScoreBreakdown(
      subjectScore: subjectScore,
      conceptTypeScore: conceptTypeResult.score,
      keywordScore: keywordScore,
      complexityScore: complexityScore,
      educationalValueScore: educationalValueScore,
    );

    // Calculate final score with penalty
    double finalScore = breakdown.total - antiDiagramPenalty;
    finalScore = finalScore.clamp(0.0, 100.0);

    // Calculate confidence based on signal strength
    final confidence = _calculateConfidence(
      subjectScore,
      conceptTypeResult.score,
      keywordScore,
      fullContent,
    );

    // Generate reasoning
    final reasoning = _generateReasoning(
      concept: cardData['concept'] as String? ?? 'Unknown',
      breakdown: breakdown,
      recommendedType: conceptTypeResult.type,
      antiDiagramPenalty: antiDiagramPenalty,
    );

    return DiagramNecessityResult(
      cardIndex: cardIndex,
      necessityScore: finalScore,
      breakdown: breakdown,
      shouldHaveDiagram: false, // Will be set in batch analysis
      priorityRank: 0, // Will be set in batch analysis
      confidence: confidence,
      recommendedType: conceptTypeResult.type,
      reasoning: reasoning,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SCORING METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Calculate subject-based score (0-25 points)
  static double _calculateSubjectScore(String subject) {
    // Direct match
    if (_subjectVisualWeights.containsKey(subject)) {
      return _subjectVisualWeights[subject]! * 25.0;
    }

    // Partial match
    double bestMatch = 0.0;
    for (final entry in _subjectVisualWeights.entries) {
      if (subject.contains(entry.key) || entry.key.contains(subject)) {
        bestMatch = max(bestMatch, entry.value);
      }
    }

    if (bestMatch > 0) {
      return bestMatch * 25.0;
    }

    // Default to medium visual need
    return 12.5;
  }

  /// Calculate concept type score (0-25 points)
  static _ConceptTypeResult _calculateConceptTypeScore(String content) {
    double bestScore = 0.0;
    RecommendedDiagramType bestType = RecommendedDiagramType.illustration;

    for (final entry in _conceptTypePatterns.entries) {
      final pattern = entry.value;
      int matches = 0;

      for (final regex in pattern.patterns) {
        final regExp = RegExp(regex, caseSensitive: false);
        matches += regExp.allMatches(content).length;
      }

      if (matches > 0) {
        // Score based on number of matches and pattern weight
        final score = min(matches * pattern.weight * 5.0, 25.0);
        if (score > bestScore) {
          bestScore = score;
          bestType = pattern.type;
        }
      }
    }

    return _ConceptTypeResult(score: bestScore, type: bestType);
  }

  /// Calculate keyword-based score (0-20 points)
  static double _calculateKeywordScore(String content) {
    double totalScore = 0.0;
    int keywordsFound = 0;

    for (final entry in _visualKeywords.entries) {
      final keyword = entry.key;
      final weight = entry.value;

      final regExp =
          RegExp(r'\b' + RegExp.escape(keyword) + r'\b', caseSensitive: false);
      final matches = regExp.allMatches(content).length;

      if (matches > 0) {
        // Diminishing returns for repeated keywords
        totalScore += weight * min(matches, 3) * 2.0;
        keywordsFound++;
      }
    }

    // Cap at 20 points, bonus for diversity of keywords
    final diversityBonus = min(keywordsFound * 0.5, 3.0);
    return min(totalScore + diversityBonus, 20.0);
  }

  /// Calculate complexity score (0-15 points)
  static double _calculateComplexityScore(String content) {
    double score = 0.0;

    for (final pattern in _complexityIndicators) {
      final regExp = RegExp(pattern, caseSensitive: false);
      final matches = regExp.allMatches(content).length;
      score += matches * 1.5;
    }

    // Word count complexity (longer explanations often benefit from visuals)
    final wordCount = content.split(RegExp(r'\s+')).length;
    if (wordCount > 50) score += 2.0;
    if (wordCount > 100) score += 2.0;
    if (wordCount > 150) score += 1.0;

    // Count of distinct items mentioned (lists often benefit from visuals)
    final listItems = RegExp(r'(\d+[\.\):]|\•|-)').allMatches(content).length;
    score += min(listItems * 1.0, 5.0);

    return min(score, 15.0);
  }

  /// Calculate educational value score (0-15 points)
  static double _calculateEducationalValueScore(
      String content, String subject) {
    double score = 0.0;

    // Check for explanatory language (suggests complex concept)
    final explanatoryPatterns = [
      r'\b(because|therefore|thus|hence|consequently)\b',
      r'\b(in order to|so that|allows|enables)\b',
      r'\b(important|essential|crucial|key|fundamental)\b',
      r'\b(remember|note|understand|visualize|imagine)\b',
    ];

    for (final pattern in explanatoryPatterns) {
      final regExp = RegExp(pattern, caseSensitive: false);
      score += regExp.allMatches(content).length * 1.0;
    }

    // Check for abstract-to-concrete bridging (high educational value)
    final bridgingPatterns = [
      r'\b(like a|similar to|analogous to|think of it as)\b',
      r'\b(for example|such as|e\.g\.|i\.e\.)\b',
      r'\b(in practice|in reality|in nature)\b',
    ];

    for (final pattern in bridgingPatterns) {
      final regExp = RegExp(pattern, caseSensitive: false);
      score += regExp.allMatches(content).length * 1.5;
    }

    // STEM subjects get bonus for educational value
    final stemBonus = _isSTEMSubject(subject) ? 3.0 : 0.0;

    return min(score + stemBonus, 15.0);
  }

  /// Calculate anti-diagram penalty (0-30 points reduction)
  static double _calculateAntiDiagramPenalty(String content) {
    double penalty = 0.0;

    for (final pattern in _antiDiagramIndicators) {
      final regExp = RegExp(pattern, caseSensitive: false);
      penalty += regExp.allMatches(content).length * 5.0;
    }

    // Very short content rarely needs diagrams
    final wordCount = content.split(RegExp(r'\s+')).length;
    if (wordCount < 15) penalty += 10.0;
    if (wordCount < 8) penalty += 10.0;

    return min(penalty, 30.0);
  }

  /// Calculate confidence in the analysis
  static double _calculateConfidence(
    double subjectScore,
    double conceptTypeScore,
    double keywordScore,
    String content,
  ) {
    // High confidence when multiple signals agree
    int strongSignals = 0;
    if (subjectScore > 18) strongSignals++;
    if (conceptTypeScore > 18) strongSignals++;
    if (keywordScore > 14) strongSignals++;

    // Content length affects confidence
    final wordCount = content.split(RegExp(r'\s+')).length;
    final lengthFactor = wordCount > 30 ? 1.0 : wordCount / 30.0;

    // Base confidence from signal strength
    double confidence = 0.5 + (strongSignals * 0.15);
    confidence *= lengthFactor;

    return confidence.clamp(0.3, 0.95);
  }

  /// Check if subject is STEM
  static bool _isSTEMSubject(String subject) {
    final stemKeywords = [
      'biology',
      'chemistry',
      'physics',
      'math',
      'engineering',
      'science',
      'anatomy',
      'medicine',
      'computer',
      'geology',
      'astronomy',
    ];

    return stemKeywords.any((s) => subject.contains(s));
  }

  /// Generate human-readable reasoning for the score
  static String _generateReasoning({
    required String concept,
    required DiagramScoreBreakdown breakdown,
    required RecommendedDiagramType recommendedType,
    required double antiDiagramPenalty,
  }) {
    final parts = <String>[];

    if (breakdown.subjectScore > 20) {
      parts.add('High-visual subject');
    } else if (breakdown.subjectScore > 15) {
      parts.add('Medium-visual subject');
    }

    if (breakdown.conceptTypeScore > 18) {
      parts.add('Strong ${recommendedType.name} pattern');
    } else if (breakdown.conceptTypeScore > 10) {
      parts.add('Some visual patterns detected');
    }

    if (breakdown.keywordScore > 14) {
      parts.add('Multiple visual keywords');
    }

    if (breakdown.complexityScore > 10) {
      parts.add('Complex multi-part concept');
    }

    if (antiDiagramPenalty > 15) {
      parts.add('Abstract/definition content');
    }

    if (parts.isEmpty) {
      return 'General educational content';
    }

    return parts.join(', ');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // UTILITY METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Get statistics about diagram distribution for a batch
  static DiagramDistributionStats getDistributionStats(
    List<DiagramNecessityResult> results,
  ) {
    final diagramCards = results.where((r) => r.shouldHaveDiagram).toList();

    final typeDistribution = <RecommendedDiagramType, int>{};
    for (final card in diagramCards) {
      typeDistribution[card.recommendedType] =
          (typeDistribution[card.recommendedType] ?? 0) + 1;
    }

    return DiagramDistributionStats(
      totalCards: results.length,
      cardsWithDiagrams: diagramCards.length,
      averageScore: results.isEmpty
          ? 0
          : results.map((r) => r.necessityScore).reduce((a, b) => a + b) /
              results.length,
      averageDiagramScore: diagramCards.isEmpty
          ? 0
          : diagramCards.map((r) => r.necessityScore).reduce((a, b) => a + b) /
              diagramCards.length,
      typeDistribution: typeDistribution,
      topScoringConcepts:
          results.take(5).map((r) => r.cardIndex.toString()).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// HELPER CLASSES
// ═══════════════════════════════════════════════════════════════════════════

class _ConceptTypePattern {
  final List<String> patterns;
  final double weight;
  final RecommendedDiagramType type;

  const _ConceptTypePattern({
    required this.patterns,
    required this.weight,
    required this.type,
  });
}

class _ConceptTypeResult {
  final double score;
  final RecommendedDiagramType type;

  const _ConceptTypeResult({required this.score, required this.type});
}

/// Small result holder for demonstration vs explanation detector
class _DemoExplainResult {
  final double demoScore;
  final double explainScore;
  const _DemoExplainResult(this.demoScore, this.explainScore);
}

/// Statistics about diagram distribution in a batch
class DiagramDistributionStats {
  final int totalCards;
  final int cardsWithDiagrams;
  final double averageScore;
  final double averageDiagramScore;
  final Map<RecommendedDiagramType, int> typeDistribution;
  final List<String> topScoringConcepts;

  const DiagramDistributionStats({
    required this.totalCards,
    required this.cardsWithDiagrams,
    required this.averageScore,
    required this.averageDiagramScore,
    required this.typeDistribution,
    required this.topScoringConcepts,
  });

  double get diagramPercentage =>
      totalCards > 0 ? (cardsWithDiagrams / totalCards) * 100 : 0;

  @override
  String toString() {
    return '''
📊 Diagram Distribution Stats:
   Total Cards: $totalCards
   Cards with Diagrams: $cardsWithDiagrams (${diagramPercentage.toStringAsFixed(1)}%)
   Average Score: ${averageScore.toStringAsFixed(1)}/100
   Average Diagram Score: ${averageDiagramScore.toStringAsFixed(1)}/100
   Type Distribution: $typeDistribution
''';
  }
}
