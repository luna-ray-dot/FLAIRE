import 'dart:io';
import 'dart:convert';
import 'dart:math';
import 'package:path_provider/path_provider.dart';

import 'gemini_service.dart';
import 'flashcard_import_export_service.dart'; // For ImportedCard
import '../utils/logger.dart';

/// Service that synthesizes full course content from imported flashcards
///
/// This enables Quizlet/Anki/CSV imports to use the unified pipeline by:
/// 1. Analyzing flashcard topics and clustering related cards
/// 2. Generating structured course outline from clusters
/// 3. Creating lesson summaries for each topic group
/// 4. Producing synthetic document that can be processed by pipeline
/// 5. Maintaining links between original flashcards and generated lessons
///
/// The generated content ENHANCES rather than replaces flashcards
class FlashcardToCourseSynthesizer {
  final GeminiService _geminiService;

  FlashcardToCourseSynthesizer({
    GeminiService? geminiService,
  }) : _geminiService = geminiService ?? GeminiService();

  /// Main method: Synthesize course from flashcards
  /// Returns a File containing the generated course content
  Future<SynthesizedCourse> synthesizeCourseFromFlashcards({
    required List<ImportedCard> flashcards,
    required String subjectName,
    String? sourceName,
  }) async {
    Logger.info('🧬 Starting flashcard-to-course synthesis');
    Logger.info('   Flashcards: ${flashcards.length}');
    Logger.info('   Subject: $subjectName');

    if (flashcards.isEmpty) {
      throw Exception('Cannot synthesize course from empty flashcard set');
    }

    if (flashcards.length < 5) {
      throw Exception(
          'Need at least 5 flashcards to generate meaningful course structure');
    }

    // Step 1: Analyze flashcards and extract topics
    Logger.info('📊 Step 1: Analyzing flashcard content...');
    final analysis = await _analyzeFlashcardContent(flashcards);

    // Step 2: Cluster flashcards by topic similarity
    Logger.info('🗂️ Step 2: Clustering flashcards by topic...');
    final clusters = _clusterFlashcardsByTopic(flashcards, analysis);

    // Step 3: Generate course structure from clusters
    Logger.info('📚 Step 3: Generating course structure...');
    final courseStructure = await _generateCourseStructure(
      clusters: clusters,
      subjectName: subjectName,
      analysis: analysis,
    );

    // Step 4: Generate lesson summaries for each cluster
    Logger.info('✍️ Step 4: Creating lesson summaries...');
    final lessonSummaries = await _generateLessonSummaries(
      clusters: clusters,
      courseStructure: courseStructure,
    );

    // Step 5: Generate diagram prompts for imported cards
    Logger.info('🎨 Step 5: Generating diagram prompts for flashcards...');
    await _generateDiagramPromptsForFlashcards(
      flashcards: flashcards,
      analysis: analysis,
    );

    // Step 6: Compile into synthetic document
    Logger.info('📄 Step 6: Compiling synthetic document...');
    final document = _compileSyntheticDocument(
      courseStructure: courseStructure,
      lessonSummaries: lessonSummaries,
      clusters: clusters,
      analysis: analysis,
    );

    // Step 7: Save to temporary file
    Logger.info('💾 Step 7: Saving to temp file...');
    final file = await _saveSyntheticDocument(document);

    Logger.info('✅ Course synthesis complete!');
    Logger.info('   Course Title: ${courseStructure['title']}');
    Logger.info('   Chapters: ${courseStructure['chapters'].length}');
    Logger.info('   Total Cards: ${flashcards.length}');
    Logger.info('   File: ${file.path}');

    return SynthesizedCourse(
      documentFile: file,
      courseTitle: courseStructure['title'] as String,
      chapterCount: (courseStructure['chapters'] as List).length,
      flashcardClusters: clusters,
      originalFlashcards: flashcards,
      diagramPrompts: Map.from(_diagramPrompts), // Include diagram prompts
      metadata: {
        'source': sourceName ?? 'Flashcard Import',
        'flashcard_count': flashcards.length,
        'cluster_count': clusters.length,
        'diagram_count': _diagramPrompts.length,
        'synthesized_at': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Analyze flashcard content to extract topics, keywords, and patterns
  Future<FlashcardAnalysis> _analyzeFlashcardContent(
      List<ImportedCard> flashcards) async {
    // Combine all flashcard content for analysis
    final allText =
        flashcards.map((card) => '${card.front}\n${card.back}').join('\n\n');

    // Use AI to analyze content
    final prompt = '''Analyze this flashcard set and extract key information:

Flashcard Content:
${allText.substring(0, min(allText.length, 8000))}${allText.length > 8000 ? '\n...[truncated]' : ''}

Total Flashcards: ${flashcards.length}

Provide a JSON analysis with:
1. "dominant_topics": List of 3-8 main topics/themes (e.g., ["Biology: Cell Structure", "Chemistry: Organic Compounds"])
2. "subject_area": Overall subject area (e.g., "Biology", "History", "Computer Science")
3. "difficulty_level": "beginner", "intermediate", or "advanced"
4. "suggested_title": A course title that captures the content
5. "key_concepts": List of 10-15 key concepts/terms
6. "estimated_study_hours": Estimated hours needed to master this content

Format as valid JSON only, no additional text.''';

    try {
      final response = await _geminiService.generateText(
        prompt: prompt,
        temperature: 0.3,
        maxTokens: 2000,
      );

      // Parse JSON response
      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;
      final jsonStr = response.substring(jsonStart, jsonEnd);
      final data = _parseJson(jsonStr);

      return FlashcardAnalysis(
        dominantTopics: List<String>.from(data['dominant_topics'] ?? []),
        subjectArea: data['subject_area'] as String? ?? 'General Studies',
        difficultyLevel: data['difficulty_level'] as String? ?? 'intermediate',
        suggestedTitle:
            data['suggested_title'] as String? ?? 'Flashcard Course',
        keyConcepts: List<String>.from(data['key_concepts'] ?? []),
        estimatedStudyHours: data['estimated_study_hours'] as int? ?? 10,
      );
    } catch (e) {
      Logger.error('Failed to analyze flashcard content', null, e);
      // Fallback to basic analysis
      return _fallbackAnalysis(flashcards);
    }
  }

  /// Cluster flashcards by topic similarity
  List<FlashcardCluster> _clusterFlashcardsByTopic(
    List<ImportedCard> flashcards,
    FlashcardAnalysis analysis,
  ) {
    // Simple clustering algorithm based on keyword matching
    // For production, consider using more sophisticated NLP clustering

    final clusters = <FlashcardCluster>[];
    final remainingCards = List<ImportedCard>.from(flashcards);

    // Create clusters based on dominant topics
    for (int i = 0; i < analysis.dominantTopics.length; i++) {
      final topic = analysis.dominantTopics[i];
      final topicKeywords = _extractKeywords(topic);

      final clusterCards = remainingCards.where((card) {
        final cardText =
            '${card.front} ${card.back} ${card.topic} ${card.tags.join(' ')}'
                .toLowerCase();
        return topicKeywords
            .any((keyword) => cardText.contains(keyword.toLowerCase()));
      }).toList();

      if (clusterCards.isNotEmpty) {
        clusters.add(FlashcardCluster(
          topic: topic,
          cards: clusterCards,
          chapterNumber: i + 1,
        ));

        // Remove clustered cards
        remainingCards.removeWhere((card) => clusterCards.contains(card));
      }
    }

    // Add remaining cards to "Miscellaneous" cluster
    if (remainingCards.isNotEmpty) {
      clusters.add(FlashcardCluster(
        topic: 'Additional Concepts',
        cards: remainingCards,
        chapterNumber: clusters.length + 1,
      ));
    }

    // If no clusters were created, create one big cluster
    if (clusters.isEmpty) {
      clusters.add(FlashcardCluster(
        topic: analysis.subjectArea,
        cards: flashcards,
        chapterNumber: 1,
      ));
    }

    return clusters;
  }

  /// Generate course structure (title, chapters, outline)
  Future<Map<String, dynamic>> _generateCourseStructure({
    required List<FlashcardCluster> clusters,
    required String subjectName,
    required FlashcardAnalysis analysis,
  }) async {
    // Build cluster summary for AI
    final clusterSummary = clusters
        .map((c) =>
            '- Chapter ${c.chapterNumber}: ${c.topic} (${c.cards.length} cards)')
        .join('\n');

    final prompt =
        '''Create a structured course outline from these flashcard clusters:

Subject: $subjectName
Suggested Title: ${analysis.suggestedTitle}
Difficulty: ${analysis.difficultyLevel}

Flashcard Clusters:
$clusterSummary

Key Concepts: ${analysis.keyConcepts.take(10).join(', ')}

Generate a JSON course structure with:
1. "title": Professional course title
2. "description": 2-3 sentence course description
3. "chapters": Array of chapter objects, each with:
   - "number": Chapter number
   - "title": Chapter title (based on cluster topic)
   - "description": 1-2 sentence chapter description
   - "learning_objectives": Array of 3-5 learning objectives
   - "estimated_hours": Hours to complete this chapter

Format as valid JSON only.''';

    try {
      final response = await _geminiService.generateText(
        prompt: prompt,
        temperature: 0.4,
        maxTokens: 3000,
      );

      final jsonStart = response.indexOf('{');
      final jsonEnd = response.lastIndexOf('}') + 1;
      final jsonStr = response.substring(jsonStart, jsonEnd);
      return _parseJson(jsonStr);
    } catch (e) {
      Logger.error('Failed to generate course structure', null, e);
      // Fallback structure
      return _fallbackCourseStructure(clusters, analysis);
    }
  }

  /// Generate lesson summaries for each cluster
  Future<Map<int, String>> _generateLessonSummaries({
    required List<FlashcardCluster> clusters,
    required Map<String, dynamic> courseStructure,
  }) async {
    final summaries = <int, String>{};

    for (int i = 0; i < clusters.length; i++) {
      final cluster = clusters[i];
      final chapter = (courseStructure['chapters'] as List)[i];

      // Sample flashcards from cluster
      final sampleCards = cluster.cards.take(10).toList();
      final cardExamples = sampleCards
          .map((card) => 'Q: ${card.front}\nA: ${card.back}')
          .join('\n\n');

      final prompt = '''Write a comprehensive lesson summary for this chapter:

Chapter: ${chapter['title']}
Description: ${chapter['description']}
Learning Objectives:
${(chapter['learning_objectives'] as List).map((obj) => '- $obj').join('\n')}

Sample Flashcards (${cluster.cards.length} total):
$cardExamples

Create a 300-500 word lesson summary that:
1. Introduces the chapter topic
2. Explains key concepts (based on flashcard content)
3. Provides context and connections between concepts
4. Highlights important points to remember
5. Concludes with chapter significance

Write in clear, educational prose. Focus on explaining concepts, not just listing flashcards.''';

      try {
        final summary = await _geminiService.generateText(
          prompt: prompt,
          temperature: 0.5,
          maxTokens: 1500,
        );
        summaries[i] = summary.trim();
      } catch (e) {
        Logger.error(
            'Failed to generate lesson summary for cluster $i', null, e);
        summaries[i] = _fallbackLessonSummary(cluster, chapter);
      }

      // Small delay to avoid rate limiting
      await Future.delayed(const Duration(milliseconds: 500));
    }

    return summaries;
  }

  /// Compile everything into a synthetic document
  String _compileSyntheticDocument({
    required Map<String, dynamic> courseStructure,
    required Map<int, String> lessonSummaries,
    required List<FlashcardCluster> clusters,
    required FlashcardAnalysis analysis,
  }) {
    final buffer = StringBuffer();

    // Title and metadata
    buffer.writeln('# ${courseStructure['title']}');
    buffer.writeln();
    buffer.writeln('**Course Type:** Flashcard-Based Learning');
    buffer.writeln(
        '**Difficulty:** ${analysis.difficultyLevel[0].toUpperCase()}${analysis.difficultyLevel.substring(1)}');
    buffer.writeln(
        '**Total Flashcards:** ${clusters.fold<int>(0, (sum, c) => sum + c.cards.length)}');
    buffer.writeln(
        '**Estimated Study Time:** ${analysis.estimatedStudyHours} hours');
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    // Course description
    buffer.writeln('## Course Overview');
    buffer.writeln();
    buffer.writeln(courseStructure['description']);
    buffer.writeln();
    buffer.writeln(
        'This course is structured around a curated set of flashcards, organized into thematic chapters. ');
    buffer.writeln(
        'Each chapter includes comprehensive explanations of the concepts covered by the flashcards, ');
    buffer.writeln(
        'providing context and deeper understanding beyond simple memorization.');
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    // Chapters and lesson summaries
    final chapters = courseStructure['chapters'] as List;
    for (int i = 0; i < chapters.length; i++) {
      final chapter = chapters[i];
      final cluster = clusters[i];
      final summary = lessonSummaries[i] ?? '';

      buffer.writeln('## Chapter ${chapter['number']}: ${chapter['title']}');
      buffer.writeln();
      buffer.writeln('**Flashcards in this chapter:** ${cluster.cards.length}');
      buffer.writeln('**Estimated time:** ${chapter['estimated_hours']} hours');
      buffer.writeln();

      // Chapter description
      buffer.writeln('### Overview');
      buffer.writeln(chapter['description']);
      buffer.writeln();

      // Learning objectives
      buffer.writeln('### Learning Objectives');
      for (final objective in chapter['learning_objectives']) {
        buffer.writeln('- $objective');
      }
      buffer.writeln();

      // Lesson summary
      buffer.writeln('### Lesson Content');
      buffer.writeln(summary);
      buffer.writeln();

      // Sample flashcard concepts
      buffer.writeln('### Key Concepts (from flashcards)');
      final sampleCards = cluster.cards.take(5).toList();
      for (final card in sampleCards) {
        buffer.writeln('- **${card.front}**: ${card.back}');
      }
      if (cluster.cards.length > 5) {
        buffer.writeln('- *...and ${cluster.cards.length - 5} more concepts*');
      }
      buffer.writeln();
      buffer.writeln('---');
      buffer.writeln();
    }

    // Conclusion
    buffer.writeln('## Study Recommendations');
    buffer.writeln();
    buffer.writeln(
        '1. **Review the lesson content** for each chapter to understand the context');
    buffer.writeln(
        '2. **Study the flashcards** actively, testing yourself on each concept');
    buffer
        .writeln('3. **Use spaced repetition** to reinforce memory over time');
    buffer.writeln(
        '4. **Identify weak spots** and focus extra practice on challenging cards');
    buffer.writeln(
        '5. **Review the entire course** periodically to maintain long-term retention');
    buffer.writeln();

    return buffer.toString();
  }

  /// Generate diagram prompts for imported flashcards
  ///
  /// This ensures imported cards get visual diagrams just like AI-generated ones.
  /// STRICT POLICY: targets ~1% of cards, and only when a visual is genuinely necessary.
  Future<void> _generateDiagramPromptsForFlashcards({
    required List<ImportedCard> flashcards,
    required FlashcardAnalysis analysis,
  }) async {
    try {
      // STRICT POLICY: ~1% of flashcards should have diagrams (usually 0, occasionally 1)
      final targetDiagramCount = (flashcards.length * 0.01).floor();

      if (targetDiagramCount == 0) {
        Logger.info(
            'Skipping diagram prompt generation (budget is 0 for ${flashcards.length} cards)');
        return;
      }

      // Build a batch prompt to generate diagram prompts for multiple cards at once
      // This is more efficient than individual API calls
      final cardsForDiagrams =
          flashcards.take(min(targetDiagramCount, flashcards.length)).toList();

      final cardsContext = cardsForDiagrams.map((card) {
        return 'Card ${flashcards.indexOf(card) + 1}:\nFront: ${card.front}\nBack: ${card.back}\nTopic: ${card.topic}';
      }).join('\n\n');

      final prompt =
          '''Analyze these flashcards from a ${analysis.subjectArea} course and generate diagram prompts ONLY when a visual is absolutely necessary.

For each card that would benefit from a visual diagram, provide an EXTREMELY detailed description suitable for AI image generation (Gemini Imagen 3).

Flashcards:
${cardsContext.substring(0, min(cardsContext.length, 8000))}${cardsContext.length > 8000 ? '\n...[truncated]' : ''}

Focus on cards that involve:
- Processes or cycles (e.g., "water cycle", "cell division")
- Structures or anatomy (e.g., "heart chambers", "plant cell")
- Comparisons or relationships (e.g., "mitosis vs meiosis")
- Step-by-step procedures (e.g., "solving quadratic equations")
- Spatial relationships (e.g., "geographic locations", "molecular bonds")

For each card that needs a diagram, provide:
{
  "card_index": number (1-${cardsForDiagrams.length}),
  "diagram_prompt": "Educational diagram showing [extremely detailed description with labels, arrows, colors, stages, and visual elements for AI generation]"
}

CRITICAL RULES:
- Produce diagram prompts for AT MOST $targetDiagramCount cards (this is a strict cap).
- Default to NO diagram unless the concept is structural/process/spatial/comparative and meaningfully benefits from a visual.
- If unsure, output fewer prompts (even 0 is OK).

Return as JSON array ONLY, no additional text:
[
  {"card_index": 1, "diagram_prompt": "..."},
  {"card_index": 3, "diagram_prompt": "..."}
]''';

      final response = await _geminiService.generateText(
        prompt: prompt,
        temperature: 0.4,
        maxTokens: 3000,
      );

      // Parse JSON response
      final jsonStart = response.indexOf('[');
      final jsonEnd = response.lastIndexOf(']') + 1;
      if (jsonStart >= 0 && jsonEnd > jsonStart) {
        final jsonStr = response.substring(jsonStart, jsonEnd);
        final List<dynamic> diagramData = jsonDecode(jsonStr);

        int diagramsAdded = 0;
        for (final item in diagramData) {
          if (item is Map<String, dynamic>) {
            final cardIndex = (item['card_index'] as num?)?.toInt();
            final diagramPrompt = item['diagram_prompt'] as String?;

            if (cardIndex != null &&
                diagramPrompt != null &&
                cardIndex > 0 &&
                cardIndex <= flashcards.length) {
              // Add diagram prompt to the ImportedCard
              // Note: We'll store this in a map that can be accessed later
              final card = flashcards[cardIndex - 1];
              // Since ImportedCard is immutable, we'll need to track this separately
              // The diagram prompt will be added when the card is converted to a full flashcard
              _diagramPrompts[card] = diagramPrompt;
              diagramsAdded++;
            }
          }
        }

        Logger.info(
            '✅ Generated $diagramsAdded diagram prompts for imported flashcards');
      } else {
        Logger.warning(
            'Could not parse diagram prompts response, using fallback');
        _generateFallbackDiagramPrompts(flashcards, cardsForDiagrams.length);
      }
    } catch (e) {
      Logger.error('Error generating diagram prompts: $e');
      // Fallback: Generate simple prompts for visual cards
      _generateFallbackDiagramPrompts(flashcards, 0);
    }
  }

  /// Map to store diagram prompts for imported cards
  final Map<ImportedCard, String> _diagramPrompts = {};

  /// Get diagram prompt for a specific imported card
  String? getDiagramPrompt(ImportedCard card) {
    return _diagramPrompts[card];
  }

  /// Fallback method to generate basic diagram prompts
  void _generateFallbackDiagramPrompts(
      List<ImportedCard> flashcards, int targetCount) {
    int added = 0;
    for (var i = 0; i < flashcards.length && added < targetCount; i++) {
      final card = flashcards[i];
      // Generate a basic diagram prompt from the card content
      final prompt = 'Educational diagram illustrating: ${card.front}. '
          'Show key concepts from: ${card.back.substring(0, min(card.back.length, 100))}. '
          'Include labels, arrows, and clear visual organization.';
      _diagramPrompts[card] = prompt;
      added++;
    }
    Logger.info('✅ Generated $added fallback diagram prompts');
  }

  /// Save synthetic document to temporary file
  Future<File> _saveSyntheticDocument(String content) async {
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${tempDir.path}/flashcard_course_$timestamp.txt');
    await file.writeAsString(content);
    return file;
  }

  // Helper methods

  List<String> _extractKeywords(String text) {
    // Extract meaningful keywords from topic text
    final words = text
        .toLowerCase()
        .split(RegExp(r'[^\w]+'))
        .where((w) => w.length > 3)
        .toList();
    return words;
  }

  Map<String, dynamic> _parseJson(String jsonStr) {
    try {
      // Clean up common JSON formatting issues
      final cleaned =
          jsonStr.replaceAll('```json', '').replaceAll('```', '').trim();

      // Parse JSON
      final dynamic parsed = jsonDecode(cleaned);
      if (parsed is Map) {
        return Map<String, dynamic>.from(parsed);
      } else {
        throw FormatException(
            'Expected JSON object, got ${parsed.runtimeType}');
      }
    } catch (e) {
      throw FormatException('Invalid JSON: $e');
    }
  }

  FlashcardAnalysis _fallbackAnalysis(List<ImportedCard> flashcards) {
    return FlashcardAnalysis(
      dominantTopics: ['Core Concepts', 'Key Terms', 'Essential Knowledge'],
      subjectArea: 'General Studies',
      difficultyLevel: 'intermediate',
      suggestedTitle: 'Flashcard Study Course',
      keyConcepts: flashcards.take(10).map((c) => c.front).toList(),
      estimatedStudyHours: (flashcards.length * 0.1).ceil(),
    );
  }

  Map<String, dynamic> _fallbackCourseStructure(
    List<FlashcardCluster> clusters,
    FlashcardAnalysis analysis,
  ) {
    return {
      'title': analysis.suggestedTitle,
      'description':
          'A comprehensive study course based on ${clusters.fold<int>(0, (sum, c) => sum + c.cards.length)} flashcards, organized into ${clusters.length} thematic chapters.',
      'chapters': clusters.map((cluster) {
        return {
          'number': cluster.chapterNumber,
          'title': cluster.topic,
          'description':
              'Study ${cluster.cards.length} key concepts in ${cluster.topic}',
          'learning_objectives': [
            'Master core concepts in ${cluster.topic}',
            'Recall key terms and definitions',
            'Apply knowledge to practice questions',
          ],
          'estimated_hours': (cluster.cards.length * 0.1).ceil(),
        };
      }).toList(),
    };
  }

  String _fallbackLessonSummary(
      FlashcardCluster cluster, Map<String, dynamic> chapter) {
    return '''This chapter covers ${cluster.cards.length} important concepts related to ${cluster.topic}. 

Each flashcard in this chapter represents a key concept that you should master. Study these cards carefully, 
focusing on understanding the relationships between concepts rather than just memorizing isolated facts.

The concepts in this chapter build upon each other, so make sure you have a solid understanding of each 
flashcard before moving on. Use spaced repetition to reinforce your memory over time.

Key areas of focus:
${cluster.cards.take(5).map((c) => '- ${c.front}').join('\n')}

Take your time with this chapter and don't hesitate to review cards multiple times. Mastery comes through 
consistent practice and active recall.''';
  }
}

/// Result of course synthesis
class SynthesizedCourse {
  final File documentFile;
  final String courseTitle;
  final int chapterCount;
  final List<FlashcardCluster> flashcardClusters;
  final List<ImportedCard> originalFlashcards;
  final Map<ImportedCard, String> diagramPrompts; // Diagram prompts for cards
  final Map<String, dynamic> metadata;

  SynthesizedCourse({
    required this.documentFile,
    required this.courseTitle,
    required this.chapterCount,
    required this.flashcardClusters,
    required this.originalFlashcards,
    required this.diagramPrompts,
    required this.metadata,
  });
}

/// Analysis result of flashcard content
class FlashcardAnalysis {
  final List<String> dominantTopics;
  final String subjectArea;
  final String difficultyLevel;
  final String suggestedTitle;
  final List<String> keyConcepts;
  final int estimatedStudyHours;

  FlashcardAnalysis({
    required this.dominantTopics,
    required this.subjectArea,
    required this.difficultyLevel,
    required this.suggestedTitle,
    required this.keyConcepts,
    required this.estimatedStudyHours,
  });
}

/// Cluster of related flashcards
class FlashcardCluster {
  final String topic;
  final List<ImportedCard> cards;
  final int chapterNumber;

  FlashcardCluster({
    required this.topic,
    required this.cards,
    required this.chapterNumber,
  });
}
