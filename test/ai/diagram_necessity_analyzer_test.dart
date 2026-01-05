import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/services/ai/diagram_necessity_analyzer.dart';

/// Comprehensive test suite for the DiagramNecessityAnalyzer
///
/// Tests cover:
/// - Basic scoring functionality
/// - Subject-based visual needs
/// - Concept type detection (structural, process, comparative, etc.)
/// - Document-aware semantic analysis
/// - Demonstration vs explanation detection
/// - Anti-diagram penalty application
/// - Edge cases and boundary conditions

void main() {
  group('DiagramNecessityAnalyzer - Basic Scoring', () {
    test('scores higher for concepts with visual keywords', () {
      final flashcards = [
        {
          'concept': 'Cell Structure',
          'conceptNotes': 'The cell has a membrane, nucleus, and organelles',
          'question': 'Describe the parts of a cell',
          'explanation': 'Cells contain multiple components arranged in layers',
        },
        {
          'concept': 'Democracy Definition',
          'conceptNotes': 'A form of government by the people',
          'question': 'What is democracy?',
          'explanation': 'Democracy means rule by the people',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'biology',
        maxDiagrams: 2,
        minScore: 20.0,
      );

      // Cell structure should score higher than democracy definition
      final cellResult = results.firstWhere((r) => r.cardIndex == 0);
      final democracyResult = results.firstWhere((r) => r.cardIndex == 1);

      expect(cellResult.necessityScore,
          greaterThan(democracyResult.necessityScore));
      expect(cellResult.shouldHaveDiagram, isTrue);
    });

    test('limits diagrams to maxDiagrams parameter', () {
      final flashcards = List<Map<String, dynamic>>.generate(10, (i) {
        return <String, dynamic>{
          'concept': 'Concept $i',
          'conceptNotes': 'Notes for concept $i with diagram structure',
          'question': 'Question $i about structure',
          'explanation': 'Explanation $i with visual components',
        };
      });

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'science',
        maxDiagrams: 3,
        minScore: 10.0,
      );

      final diagramCount = results.where((r) => r.shouldHaveDiagram).length;
      expect(diagramCount, lessThanOrEqualTo(3));
    });

    test('respects minScore threshold', () {
      final flashcards = [
        {
          'concept': 'Abstract Theory',
          'conceptNotes': 'A philosophical concept about existence',
          'question': 'Define the theory',
          'explanation': 'This theory explains abstract ideas',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'philosophy',
        maxDiagrams: 10,
        minScore: 80.0, // Very high threshold
      );

      // Abstract philosophy content shouldn't exceed high threshold
      final diagramCount = results.where((r) => r.shouldHaveDiagram).length;
      expect(diagramCount, equals(0));
    });
  });

  group('DiagramNecessityAnalyzer - Subject Visual Needs', () {
    test('biology scores higher than literature', () {
      final concept = {
        'concept': 'Test Concept',
        'conceptNotes': 'Generic notes about a topic',
        'question': 'What is this?',
        'explanation': 'An explanation of the concept',
      };

      final biologyResults = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: [concept],
        subject: 'biology',
        maxDiagrams: 1,
      );

      final literatureResults = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: [concept],
        subject: 'literature',
        maxDiagrams: 1,
      );

      expect(
        biologyResults[0].breakdown.subjectScore,
        greaterThan(literatureResults[0].breakdown.subjectScore),
      );
    });

    test('STEM subjects get higher visual weights', () {
      final concept = {
        'concept': 'Generic Concept',
        'conceptNotes': 'Notes',
        'question': 'Question',
        'explanation': 'Explanation',
      };

      final subjects = ['physics', 'chemistry', 'biology', 'anatomy'];
      final scores = <String, double>{};

      for (final subject in subjects) {
        final results = DiagramNecessityAnalyzer.analyzeFlashcards(
          flashcardsData: [concept],
          subject: subject,
          maxDiagrams: 1,
        );
        scores[subject] = results[0].breakdown.subjectScore;
      }

      // All STEM subjects should have positive subject scores
      for (final score in scores.values) {
        expect(score, greaterThan(0));
      }
    });
  });

  group('DiagramNecessityAnalyzer - Concept Type Detection', () {
    test('identifies structural concepts', () {
      final flashcards = [
        {
          'concept': 'Heart Anatomy',
          'conceptNotes':
              'The heart consists of four chambers: atria and ventricles',
          'question': 'Describe the structure of the heart',
          'explanation': 'The heart is composed of layers including myocardium',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'anatomy',
        maxDiagrams: 1,
      );

      expect(results[0].recommendedType,
          equals(RecommendedDiagramType.structural));
    });

    test('identifies process/flow concepts', () {
      final flashcards = [
        {
          'concept': 'Photosynthesis Process',
          'conceptNotes':
              'First light is absorbed, then carbon dioxide is converted',
          'question': 'Explain the steps of photosynthesis',
          'explanation':
              'The process flows through light reactions then dark reactions',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'biology',
        maxDiagrams: 1,
      );

      expect(results[0].recommendedType,
          equals(RecommendedDiagramType.processFlow));
    });

    test('identifies comparative concepts', () {
      final flashcards = [
        {
          'concept': 'Prokaryotes vs Eukaryotes',
          'conceptNotes': 'Compare the differences between these cell types',
          'question': 'What are the key differences?',
          'explanation': 'Unlike prokaryotes, eukaryotes have a nucleus',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'biology',
        maxDiagrams: 1,
      );

      expect(results[0].recommendedType,
          equals(RecommendedDiagramType.comparative));
    });

    test('identifies hierarchical concepts', () {
      final flashcards = [
        {
          'concept': 'Taxonomy of Living Things',
          'conceptNotes': 'Classification from kingdom to species',
          'question': 'Describe the taxonomic hierarchy',
          'explanation':
              'Organisms are classified into kingdom, phylum, class, order',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'biology',
        maxDiagrams: 1,
      );

      expect(results[0].recommendedType,
          equals(RecommendedDiagramType.hierarchical));
    });

    test('identifies apparatus/experimental concepts', () {
      final flashcards = [
        {
          'concept': 'Distillation Setup',
          'conceptNotes': 'Laboratory apparatus for separating liquids',
          'question': 'Describe the distillation equipment',
          'explanation':
              'The apparatus includes a flask, condenser tube, and beaker',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'chemistry',
        maxDiagrams: 1,
      );

      expect(
          results[0].recommendedType, equals(RecommendedDiagramType.apparatus));
    });
  });

  group('DiagramNecessityAnalyzer - Document-Aware Analysis', () {
    test('boosts score for concepts central to document', () {
      const document = '''
        Photosynthesis is the process by which plants convert sunlight into energy.
        The chloroplast is the key organelle where photosynthesis occurs.
        Chlorophyll absorbs light energy which drives the process.
        The light reactions occur in the thylakoid membranes.
        The dark reactions occur in the stroma and produce glucose.
        Photosynthesis is essential for life on Earth.
      ''';

      final flashcards = [
        {
          'concept': 'Photosynthesis',
          'conceptNotes': 'How plants convert light to energy',
          'question': 'What is photosynthesis?',
          'explanation': 'The process in chloroplasts',
        },
        {
          'concept': 'Mitosis',
          'conceptNotes': 'Cell division process',
          'question': 'What is mitosis?',
          'explanation': 'How cells divide',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeWithDocument(
        documentText: document,
        flashcardsData: flashcards,
        subject: 'biology',
        maxDiagrams: 2,
      );

      final photosynthesisResult = results.firstWhere((r) => r.cardIndex == 0);
      final mitosisResult = results.firstWhere((r) => r.cardIndex == 1);

      // Photosynthesis is central to the document and should score higher
      expect(
        photosynthesisResult.necessityScore,
        greaterThan(mitosisResult.necessityScore),
      );
    });

    test('adds document-aware reasoning for central concepts', () {
      const document = '''
        The human heart is a muscular organ that pumps blood.
        The heart has four chambers: two atria and two ventricles.
        Blood flows through the heart in a specific pattern.
        The heart is located in the chest cavity.
      ''';

      final flashcards = [
        {
          'concept': 'Heart Structure',
          'conceptNotes': 'The heart has chambers and valves',
          'question': 'Describe the heart',
          'explanation': 'Four chambers pump blood',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeWithDocument(
        documentText: document,
        flashcardsData: flashcards,
        subject: 'anatomy',
        maxDiagrams: 1,
      );

      // Document-aware analysis should produce reasoning
      expect(results[0].reasoning, isNotEmpty);
      // Score should be boosted due to document relevance
      expect(results[0].necessityScore, greaterThan(40));
    });
  });

  group('DiagramNecessityAnalyzer - Demonstration vs Explanation', () {
    test('detects demonstration requirements', () {
      const document = '''
        To assemble the microscope, first attach the base.
        Then mount the stage and adjust the focus knob.
        Insert the objective lens and secure it.
        Finally, calibrate the eyepiece.
      ''';

      final flashcards = [
        {
          'concept': 'Microscope Assembly',
          'conceptNotes': 'How to assemble a microscope step by step',
          'question': 'Demonstrate how to set up the microscope',
          'explanation': 'Follow these steps to assemble correctly',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeWithDocument(
        documentText: document,
        flashcardsData: flashcards,
        subject: 'biology',
        maxDiagrams: 1,
      );

      // Should detect demonstration need and include in reasoning
      expect(results[0].reasoning.toLowerCase(), contains('demonstration'));
    });

    test('detects explanation requirements', () {
      const document = '''
        Gravity is a fundamental force that explains why objects fall.
        The reason for gravitational attraction is mass.
        Understanding why planets orbit requires knowledge of gravity.
        This explains the motion of celestial bodies.
      ''';

      final flashcards = [
        {
          'concept': 'Gravity',
          'conceptNotes': 'Explains why objects attract each other',
          'question': 'Why do objects fall?',
          'explanation': 'Because of gravitational force between masses',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeWithDocument(
        documentText: document,
        flashcardsData: flashcards,
        subject: 'physics',
        maxDiagrams: 1,
      );

      // Should have some reasoning about visual benefit
      expect(results[0].reasoning.isNotEmpty, isTrue);
    });
  });

  group('DiagramNecessityAnalyzer - Anti-Diagram Penalty', () {
    test('applies penalty for pure definitions', () {
      final flashcards = [
        {
          'concept': 'Definition of Force',
          'conceptNotes': 'Force is defined as push or pull',
          'question': 'What is force?',
          'explanation': 'Force refers to interaction that changes motion',
        },
        {
          'concept': 'Types of Forces',
          'conceptNotes': 'Forces include gravity, friction, and normal force',
          'question': 'What are the types of forces?',
          'explanation': 'Forces are classified into contact and non-contact',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'physics',
        maxDiagrams: 2,
      );

      final definitionResult = results.firstWhere((r) => r.cardIndex == 0);
      final typesResult = results.firstWhere((r) => r.cardIndex == 1);

      // Pure definition should score lower due to penalty
      expect(definitionResult.necessityScore,
          lessThan(typesResult.necessityScore));
    });

    test('applies penalty for abstract philosophy concepts', () {
      final flashcards = [
        {
          'concept': 'Ethics Theory',
          'conceptNotes': 'A philosophy about moral beliefs',
          'question': 'What is ethics?',
          'explanation': 'The study of morality and belief systems',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'philosophy',
        maxDiagrams: 1,
        minScore: 10.0,
      );

      // Abstract philosophy should have lower score
      expect(results[0].necessityScore, lessThan(50));
    });
  });

  group('DiagramNecessityAnalyzer - Priority Ranking', () {
    test('assigns correct priority ranks based on score', () {
      final visualIntensities = [
        'minimal',
        'low',
        'medium',
        'high',
        'very high'
      ];
      final structureDescriptions = [
        '',
        'one',
        'two parts',
        'multiple layers',
        'complex arrangement with many components'
      ];

      final flashcards = List<Map<String, dynamic>>.generate(5, (i) {
        return <String, dynamic>{
          'concept': 'Concept $i',
          'conceptNotes': 'Notes with ${visualIntensities[i]} visual content',
          'question': 'About ${structureDescriptions[i]}',
          'explanation': 'Has ${structureDescriptions[i]} in its structure',
        };
      });

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'science',
        maxDiagrams: 3,
      );

      // Check that priority ranks are assigned (1 = highest)
      final rankedResults = [...results]
        ..sort((a, b) => a.priorityRank.compareTo(b.priorityRank));

      for (int i = 0; i < rankedResults.length; i++) {
        expect(rankedResults[i].priorityRank, equals(i + 1));
      }
    });

    test('returns results in original card order', () {
      final flashcards = List<Map<String, dynamic>>.generate(10, (i) {
        return <String, dynamic>{
          'concept': 'Concept $i',
          'conceptNotes': 'Notes $i',
          'question': 'Question $i',
          'explanation': 'Explanation $i',
        };
      });

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'science',
        maxDiagrams: 5,
      );

      // Results should be in original card order
      for (int i = 0; i < results.length; i++) {
        expect(results[i].cardIndex, equals(i));
      }
    });
  });

  group('DiagramNecessityAnalyzer - Confidence Scores', () {
    test('high visual content produces higher confidence', () {
      final highVisualCard = {
        'concept': 'Cell Membrane Structure',
        'conceptNotes': 'The membrane has a phospholipid bilayer with proteins',
        'question': 'Describe the cell membrane structure',
        'explanation': 'Multiple layers form the membrane barrier',
      };

      final lowVisualCard = {
        'concept': 'Abstract Idea',
        'conceptNotes': 'A theoretical concept',
        'question': 'What is the idea?',
        'explanation': 'An abstract notion',
      };

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: [highVisualCard, lowVisualCard],
        subject: 'biology',
        maxDiagrams: 2,
      );

      final highVisualResult = results.firstWhere((r) => r.cardIndex == 0);
      final lowVisualResult = results.firstWhere((r) => r.cardIndex == 1);

      expect(
          highVisualResult.confidence, greaterThan(lowVisualResult.confidence));
    });

    test('confidence is bounded between 0.3 and 0.99', () {
      final flashcards = [
        {
          'concept': 'Test',
          'conceptNotes': 'Notes',
          'question': 'Question',
          'explanation': 'Explanation',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'science',
        maxDiagrams: 1,
      );

      expect(results[0].confidence, greaterThanOrEqualTo(0.3));
      expect(results[0].confidence, lessThanOrEqualTo(0.99));
    });
  });

  group('DiagramNecessityAnalyzer - Edge Cases', () {
    test('handles empty flashcard list', () {
      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: [],
        subject: 'science',
        maxDiagrams: 5,
      );

      expect(results, isEmpty);
    });

    test('handles flashcards with missing fields', () {
      final flashcards = <Map<String, dynamic>>[
        <String, dynamic>{'concept': 'Only Concept'},
        <String, dynamic>{'conceptNotes': 'Only Notes'},
        <String, dynamic>{},
      ];

      // Should not throw
      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'science',
        maxDiagrams: 3,
      );

      expect(results.length, equals(3));
    });

    test('handles empty document in analyzeWithDocument', () {
      final flashcards = [
        {
          'concept': 'Test',
          'conceptNotes': 'Notes',
          'question': 'Question',
          'explanation': 'Explanation',
        },
      ];

      // Should not throw
      final results = DiagramNecessityAnalyzer.analyzeWithDocument(
        documentText: '',
        flashcardsData: flashcards,
        subject: 'science',
        maxDiagrams: 1,
      );

      expect(results.length, equals(1));
    });

    test('handles maxDiagrams of zero', () {
      final flashcards = [
        {
          'concept': 'Test',
          'conceptNotes': 'Notes with structure and diagram',
          'question': 'Question',
          'explanation': 'Explanation',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'science',
        maxDiagrams: 0,
      );

      final diagramCount = results.where((r) => r.shouldHaveDiagram).length;
      expect(diagramCount, equals(0));
    });

    test('handles unknown subject gracefully', () {
      final flashcards = [
        {
          'concept': 'Test',
          'conceptNotes': 'Notes',
          'question': 'Question',
          'explanation': 'Explanation',
        },
      ];

      // Should not throw for unknown subject
      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'unknown_subject_xyz',
        maxDiagrams: 1,
      );

      expect(results.length, equals(1));
      // Should still have a score (using general/unknown weight)
      expect(results[0].breakdown.subjectScore, greaterThanOrEqualTo(0));
    });
  });

  group('DiagramNecessityAnalyzer - Score Breakdown', () {
    test('breakdown components sum correctly', () {
      final flashcards = [
        {
          'concept': 'Cell Division',
          'conceptNotes': 'Process of cell reproduction through stages',
          'question': 'Explain mitosis stages',
          'explanation': 'First prophase, then metaphase, anaphase, telophase',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'biology',
        maxDiagrams: 1,
      );

      final breakdown = results[0].breakdown;

      // Each component should be non-negative
      expect(breakdown.subjectScore, greaterThanOrEqualTo(0));
      expect(breakdown.conceptTypeScore, greaterThanOrEqualTo(0));
      expect(breakdown.keywordScore, greaterThanOrEqualTo(0));
      expect(breakdown.complexityScore, greaterThanOrEqualTo(0));
      expect(breakdown.educationalValueScore, greaterThanOrEqualTo(0));

      // Total should match sum
      expect(
        breakdown.total,
        equals(
          breakdown.subjectScore +
              breakdown.conceptTypeScore +
              breakdown.keywordScore +
              breakdown.complexityScore +
              breakdown.educationalValueScore,
        ),
      );
    });

    test('reasoning is generated for each card', () {
      final flashcards = [
        {
          'concept': 'Heart Anatomy',
          'conceptNotes': 'The structure of the human heart',
          'question': 'Describe the heart',
          'explanation': 'Four chambers with valves',
        },
      ];

      final results = DiagramNecessityAnalyzer.analyzeFlashcards(
        flashcardsData: flashcards,
        subject: 'anatomy',
        maxDiagrams: 1,
      );

      // Reasoning should be generated and non-empty
      expect(results[0].reasoning, isNotEmpty);
      // High-visual subject (anatomy) should be mentioned in reasoning
      expect(results[0].reasoning.toLowerCase(), contains('subject'));
    });
  });

  group('DiagramAnalyzerConfig', () {
    test('default config has expected values', () {
      const config = DiagramAnalyzerConfig();

      expect(config.maxSemanticScore, equals(15.0));
      expect(config.maxDemoBoost, equals(10.0));
      expect(config.maxExplainBoost, equals(8.0));
      expect(config.minScoreThreshold, equals(35.0));
    });

    test('STEM config has higher visual weights', () {
      const stem = DiagramAnalyzerConfig.stem;
      const humanities = DiagramAnalyzerConfig.humanities;

      expect(stem.maxSemanticScore, greaterThan(humanities.maxSemanticScore));
      expect(stem.maxDemoBoost, greaterThan(humanities.maxDemoBoost));
      expect(stem.minScoreThreshold, lessThan(humanities.minScoreThreshold));
    });

    test('custom config values are preserved', () {
      const custom = DiagramAnalyzerConfig(
        maxSemanticScore: 20.0,
        minScoreThreshold: 50.0,
      );

      expect(custom.maxSemanticScore, equals(20.0));
      expect(custom.minScoreThreshold, equals(50.0));
    });
  });

  group('DiagramNecessityAnalyzer - Embedding Constants', () {
    test('embedding boost constants have expected values', () {
      // These constants are used by analyzeWithEmbeddings
      expect(kEmbeddingBoostMultiplier, equals(25.0));
      expect(kMaxEmbeddingBoost, equals(20.0));
      expect(kBaseSemanticScore, equals(12.0));
      expect(kEmbeddingHighRelevanceThreshold, equals(0.70));
    });

    test('embedding constants allow meaningful boost range', () {
      // High similarity (0.9) should give near-max boost
      final highBoost =
          (0.9 * kEmbeddingBoostMultiplier).clamp(0.0, kMaxEmbeddingBoost);
      expect(highBoost, equals(kMaxEmbeddingBoost));

      // Medium similarity (0.6) should give partial boost
      final mediumBoost =
          (0.6 * kEmbeddingBoostMultiplier).clamp(0.0, kMaxEmbeddingBoost);
      expect(mediumBoost, greaterThan(10.0));
      expect(mediumBoost, lessThan(kMaxEmbeddingBoost));

      // Low similarity (0.3) should give small boost
      final lowBoost =
          (0.3 * kEmbeddingBoostMultiplier).clamp(0.0, kMaxEmbeddingBoost);
      expect(lowBoost, lessThan(10.0));
    });
  });
}
