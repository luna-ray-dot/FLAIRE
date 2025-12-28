import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'premium_ai_service.dart';
import 'gemini_service.dart';

/// 🎬 YouTube Video → Complete Study Materials Pipeline
/// Implements NotebookLM-style processing: Video → Lessons → Flashcards → Timetable
///
/// Pipeline Stages:
/// 1. Transcript Extraction & Analysis (0-20%)
/// 2. Topic Modeling & Knowledge Graph (20-40%)
/// 3. Detailed Lesson Generation (40-60%)
/// 4. Flashcard Generation (60-80%)
/// 5. Study Timetable Creation (80-100%)
class YouTubeToStudyPipelineService {
  final PremiumAIService _premiumAI = PremiumAIService();
  final GeminiService _gemini = GeminiService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Main pipeline entry point
  Future<YouTubeStudyResult> processYouTubeVideoToStudyMaterials({
    required String userId,
    required String videoUrl,
    required String videoTitle,
    Function(int progress, String stage)? onProgress,
  }) async {
    try {
      Logger.info('🎬 Starting YouTube → Study Materials pipeline');

      // Stage 1: Deep Video Analysis (0-20%)
      onProgress?.call(5, 'Extracting video transcript...');
      final videoAnalysis = await _premiumAI.analyzeYouTubeVideo(videoUrl);

      onProgress?.call(15, 'Analyzing video content...');
      final enrichedAnalysis = await _enrichVideoAnalysis(videoAnalysis);

      // Stage 2: Topic Modeling & Chunking (20-40%)
      onProgress?.call(25, 'Building knowledge graph...');
      final knowledgeGraph = await _buildKnowledgeGraph(enrichedAnalysis);

      onProgress?.call(35, 'Identifying learning modules...');
      final learningModules = await _extractLearningModules(knowledgeGraph);

      // Stage 3: Detailed Lesson Generation (40-60%)
      onProgress?.call(45, 'Generating comprehensive lessons...');
      final detailedLessons = await _generateDetailedLessons(
        videoAnalysis: videoAnalysis,
        modules: learningModules,
        userId: userId,
      );

      // Stage 4: Flashcard Generation (60-80%)
      onProgress?.call(65, 'Creating flashcards from key concepts...');
      final flashcards = await _generateFlashcardsFromVideo(
        videoAnalysis: videoAnalysis,
        lessons: detailedLessons,
        userId: userId,
      );

      // Stage 5: Study Timetable (80-100%)
      onProgress?.call(85, 'Building personalized study plan...');
      final studyPlan = await _generateStudyTimetable(
        userId: userId,
        lessons: detailedLessons,
        videoTitle: videoTitle,
      );

      onProgress?.call(95, 'Saving to your library...');
      final studyMaterial = await _saveStudyMaterial(
        userId: userId,
        videoUrl: videoUrl,
        videoTitle: videoTitle,
        analysis: videoAnalysis,
        lessons: detailedLessons,
        flashcards: flashcards,
        timetableId: studyPlan.timetableId,
      );

      onProgress?.call(100, 'Complete! 🎉');

      Logger.info('✅ YouTube study pipeline complete!');
      return YouTubeStudyResult(
        studyMaterialId: studyMaterial['id'] as String,
        lessonsCreated: detailedLessons.length,
        flashcardsCreated: flashcards.length,
        timetableId: studyPlan.timetableId,
        estimatedStudyHours: studyPlan.estimatedHours,
      );
    } catch (e, stackTrace) {
      Logger.error('❌ YouTube study pipeline failed: $e');
      Logger.error('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// STAGE 1: Enrich video analysis with semantic embeddings
  Future<EnrichedVideoAnalysis> _enrichVideoAnalysis(
      VideoAnalysis analysis) async {
    // Extract transcript chunks for embedding
    final chunks = _chunkTranscript(analysis.teachingBreakdown, maxTokens: 800);

    // Note: Embeddings would be generated here in production
    // For now, we'll use placeholder data
    final embeddings = chunks.map((c) => <double>[]).toList();

    return EnrichedVideoAnalysis(
      original: analysis,
      chunks: chunks,
      embeddings: embeddings,
      topicHierarchy: _buildTopicHierarchy(analysis.keyConcepts),
    );
  }

  /// Chunk transcript using semantic boundaries
  List<String> _chunkTranscript(String text, {int maxTokens = 800}) {
    final chunks = <String>[];
    final sentences = text.split(RegExp(r'[.!?]\s+'));

    StringBuffer currentChunk = StringBuffer();
    int currentTokens = 0;

    for (final sentence in sentences) {
      final sentenceTokens = (sentence.split(' ').length * 1.3).round();

      if (currentTokens + sentenceTokens > maxTokens &&
          currentChunk.isNotEmpty) {
        chunks.add(currentChunk.toString().trim());
        currentChunk = StringBuffer();
        currentTokens = 0;
      }

      currentChunk.write('$sentence. ');
      currentTokens += sentenceTokens;
    }

    if (currentChunk.isNotEmpty) {
      chunks.add(currentChunk.toString().trim());
    }

    return chunks;
  }

  /// Build hierarchical topic structure
  Map<String, dynamic> _buildTopicHierarchy(List<KeyConcept> concepts) {
    final hierarchy = <String, List<String>>{};

    for (final concept in concepts) {
      final mainTopic = concept.concept;
      final subtopics = _extractSubtopics(concept.explanation);
      hierarchy[mainTopic] = subtopics;
    }

    return {
      'mainTopics': hierarchy.keys.toList(),
      'subtopics': hierarchy,
      'conceptCount': concepts.length,
    };
  }

  List<String> _extractSubtopics(String text) {
    // Simple extraction - can be enhanced with NER
    final words = text.split(' ');
    return words
        .where((w) => w.length > 5 && w[0] == w[0].toUpperCase())
        .take(3)
        .toList();
  }

  /// STAGE 2: Build knowledge graph from video content
  Future<KnowledgeGraph> _buildKnowledgeGraph(
      EnrichedVideoAnalysis analysis) async {
    final prompt = '''
Analyze this educational video content and build a structured knowledge graph.

VIDEO: ${analysis.original.title}
SUMMARY: ${analysis.original.summary}

KEY CONCEPTS:
${analysis.original.keyConcepts.map((k) => '- ${k.concept}: ${k.explanation}').join('\n')}

TEACHING BREAKDOWN:
${analysis.original.teachingBreakdown}

Build a knowledge graph with:
1. Core Topics (3-5 main themes)
2. Supporting Concepts (how topics relate)
3. Prerequisites (what students need to know first)
4. Dependencies (learning order)
5. Difficulty Progression (beginner → advanced)

Return ONLY valid JSON:
{
  "coreTopics": [
    {
      "name": "Topic Name",
      "description": "What this covers",
      "importance": "Why it matters",
      "estimatedMinutes": 30
    }
  ],
  "conceptRelationships": [
    {
      "from": "Concept A",
      "to": "Concept B",
      "relationship": "requires/builds-on/applies"
    }
  ],
  "learningPath": [
    {
      "order": 1,
      "topic": "Start here",
      "concepts": ["concept1", "concept2"]
    }
  ],
  "prerequisites": ["Pre-req 1", "Pre-req 2"],
  "difficulty": "beginner/intermediate/advanced"
}
''';

    final response = await _gemini.generateText(prompt: prompt);
    final jsonText = _extractJSON(response);
    final data = _parseJSON(jsonText);

    return KnowledgeGraph.fromJSON(data);
  }

  /// STAGE 2.5: Extract learning modules
  Future<List<LearningModule>> _extractLearningModules(
      KnowledgeGraph graph) async {
    final modules = <LearningModule>[];

    for (final topic in graph.coreTopics) {
      final relatedConcepts = graph.conceptRelationships
          .where((r) => r.from == topic.name || r.to == topic.name)
          .toList();

      modules.add(LearningModule(
        title: topic.name,
        description: topic.description,
        concepts: [topic.name, ...relatedConcepts.map((r) => r.to)],
        estimatedMinutes: topic.estimatedMinutes,
        difficulty: topic.difficulty ?? graph.difficulty,
      ));
    }

    return modules;
  }

  /// STAGE 3: Generate detailed lessons (NotebookLM-style)
  Future<List<DetailedLesson>> _generateDetailedLessons({
    required VideoAnalysis videoAnalysis,
    required List<LearningModule> modules,
    required String userId,
  }) async {
    final lessons = <DetailedLesson>[];

    for (var i = 0; i < modules.length; i++) {
      final module = modules[i];

      final prompt = '''
Create a COMPREHENSIVE, DETAILED lesson from this YouTube video content.

VIDEO: ${videoAnalysis.title}
MODULE: ${module.title} (Lesson ${i + 1} of ${modules.length})
DESCRIPTION: ${module.description}
CONCEPTS TO COVER: ${module.concepts.join(', ')}

VIDEO CONTENT:
${videoAnalysis.teachingBreakdown}

KEY CONCEPTS FROM VIDEO:
${videoAnalysis.keyConcepts.where((k) => module.concepts.contains(k.concept)).map((k) => '''
- ${k.concept}: ${k.explanation}
  Analogy: ${k.analogy}
  Timestamp: ${k.timestamp}
''').join('\n')}

IMPORTANT TIMESTAMPS:
${videoAnalysis.importantTimestamps.map((t) => '${t.time} - ${t.description}').join('\n')}

Generate a DETAILED lesson following this exact structure:

{
  "title": "${module.title}",
  "introduction": "Engaging 2-3 sentence intro that hooks the learner",
  "learningObjectives": [
    "By the end, you will be able to...",
    "You will understand...",
    "You will apply..."
  ],
  "mainContent": {
    "sections": [
      {
        "heading": "Section Title",
        "content": "2-3 detailed paragraphs explaining the concept clearly",
        "keyPoints": ["Point 1", "Point 2", "Point 3"],
        "examples": ["Real-world example with explanation"],
        "videoTimestamps": ["3:45 - Key moment", "7:20 - Example shown"]
      }
    ]
  },
  "conceptExplanations": [
    {
      "concept": "Concept name",
      "simpleDefinition": "Explain like I'm 12",
      "technicalDefinition": "Precise explanation",
      "analogy": "Relatable real-world comparison",
      "commonMistakes": "What students often get wrong",
      "proTips": "Expert insights"
    }
  ],
  "practicalApplications": [
    {
      "scenario": "Real-world use case",
      "howItWorks": "Step-by-step application",
      "whyItMatters": "Practical importance"
    }
  ],
  "interactiveElements": [
    {
      "type": "thought-experiment",
      "prompt": "Imagine you're...",
      "purpose": "Builds intuition"
    },
    {
      "type": "quick-check",
      "question": "Can you explain...?",
      "answer": "Expected response"
    }
  ],
  "visualAids": [
    {
      "type": "diagram/chart/flowchart",
      "description": "What this visual should show",
      "purpose": "Clarifies concept X"
    }
  ],
  "commonQuestions": [
    {
      "question": "Why does...?",
      "answer": "Detailed explanation"
    }
  ],
  "studyTips": [
    "How to remember this concept",
    "What to focus on",
    "How to practice"
  ],
  "practiceProblems": [
    {
      "difficulty": "easy/medium/hard",
      "problem": "Question or task",
      "solution": "Step-by-step answer",
      "explanation": "Why this solution works"
    }
  ],
  "furtherLearning": [
    "Related topics to explore",
    "Advanced concepts building on this",
    "Resources for deeper dive"
  ],
  "summary": "Concise recap of key takeaways (3-5 bullets)",
  "estimatedStudyTime": 25
}

Return ONLY valid JSON. Be thorough and educational - this should feel like a personal tutor explaining everything clearly.
''';

      final response = await _gemini.generateText(prompt: prompt);
      final jsonText = _extractJSON(response);
      final lessonData = _parseJSON(jsonText);

      lessons.add(DetailedLesson.fromJSON(lessonData, module));
    }

    return lessons;
  }

  /// STAGE 4: Generate flashcards from video
  Future<List<Map<String, dynamic>>> _generateFlashcardsFromVideo({
    required VideoAnalysis videoAnalysis,
    required List<DetailedLesson> lessons,
    required String userId,
  }) async {
    final allFlashcards = <Map<String, dynamic>>[];

    for (final lesson in lessons) {
      final prompt = '''
Generate 5-7 high-quality flashcards from this lesson content.

LESSON: ${lesson.title}

CONCEPTS TO COVER:
${lesson.conceptExplanations.map((c) => '- ${c.concept}: ${c.simpleDefinition}').join('\n')}

KEY POINTS:
${lesson.mainContent.sections.expand((s) => s.keyPoints).join('\n')}

Create flashcards in LEARN-THEN-TEST format:

{
  "flashcards": [
    {
      "concept": "Core concept/term",
      "conceptNotes": "Clear 2-3 sentence explanation",
      "example": "Concrete example from the video",
      "question": "Test understanding",
      "answer": "Correct answer",
      "explanation": "Why this is correct",
      "difficulty": "easy/medium/hard",
      "tags": ["tag1", "tag2"],
      "videoTimestamp": "3:45"
    }
  ]
}

Make flashcards:
- Clear and concise
- Reference video examples
- Build on each other
- Test genuine understanding

Return ONLY valid JSON.
''';

      final response = await _gemini.generateText(prompt: prompt);
      final jsonText = _extractJSON(response);
      final data = _parseJSON(jsonText);

      final flashcards = (data['flashcards'] as List).map((card) {
        return {
          'concept': card['concept'],
          'conceptNotes': card['conceptNotes'],
          'example': card['example'],
          'question': card['question'],
          'answer': card['answer'],
          'explanation': card['explanation'],
          'difficulty': card['difficulty'] ?? 'medium',
          'tags': List<String>.from(card['tags'] ?? []),
          'videoTimestamp': card['videoTimestamp'],
          'lessonTitle': lesson.title,
          'source': 'youtube_video',
          'createdAt': FieldValue.serverTimestamp(),
        };
      }).toList();

      allFlashcards.addAll(flashcards);
    }

    // Save flashcards to Firestore
    final batch = _firestore.batch();
    for (final flashcard in allFlashcards) {
      final ref = _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcards')
          .doc();
      batch.set(ref, flashcard);
    }
    await batch.commit();

    return allFlashcards;
  }

  /// STAGE 5: Generate study timetable
  Future<StudyPlanResult> _generateStudyTimetable({
    required String userId,
    required List<DetailedLesson> lessons,
    required String videoTitle,
  }) async {
    // Calculate total study time
    final totalMinutes = lessons.fold<int>(
        0, (total, lesson) => total + lesson.estimatedStudyTime);

    // Create synthetic exam for timetable generation
    final examRef = await _firestore
        .collection('users')
        .doc(userId)
        .collection('exams')
        .add({
      'name': 'Study Plan: $videoTitle',
      'date': DateTime.now().add(const Duration(days: 14)),
      'subject': _extractSubject(videoTitle),
      'topics': lessons.map((l) => l.title).toList(),
      'createdFrom': 'youtube_video',
      'estimatedStudyHours': (totalMinutes / 60).ceil(),
    });

    // For now, return basic study plan
    // In production, integrate with existing timetable service
    return StudyPlanResult(
      timetableId: examRef.id,
      estimatedHours: (totalMinutes / 60).ceil(),
      dailyLessons: lessons.length,
    );
  }

  /// Save complete study material
  Future<Map<String, dynamic>> _saveStudyMaterial({
    required String userId,
    required String videoUrl,
    required String videoTitle,
    required VideoAnalysis analysis,
    required List<DetailedLesson> lessons,
    required List<Map<String, dynamic>> flashcards,
    required String timetableId,
  }) async {
    final docRef = await _firestore
        .collection('users')
        .doc(userId)
        .collection('youtube_study_materials')
        .add({
      'videoUrl': videoUrl,
      'videoTitle': videoTitle,
      'videoId': analysis.videoId,
      'summary': analysis.summary,
      'difficulty': analysis.difficulty,
      'lessonsCreated': lessons.length,
      'flashcardsCreated': flashcards.length,
      'timetableId': timetableId,
      'lessonIds': lessons.map((l) => l.id).toList(),
      'topics': lessons.map((l) => l.title).toList(),
      'totalStudyMinutes': lessons.fold<int>(
        0,
        (total, l) => total + l.estimatedStudyTime,
      ),
      'createdAt': FieldValue.serverTimestamp(),
      'lastAccessedAt': FieldValue.serverTimestamp(),
    });

    // Save detailed lessons
    final batch = _firestore.batch();
    for (final lesson in lessons) {
      final lessonRef = docRef.collection('lessons').doc();
      batch.set(lessonRef, lesson.toFirestore());
    }
    await batch.commit();

    return {
      'id': docRef.id,
      'lessonsCreated': lessons.length,
      'flashcardsCreated': flashcards.length,
    };
  }

  /// Helper: Extract subject from title
  String _extractSubject(String title) {
    final subjects = [
      'math',
      'science',
      'history',
      'programming',
      'physics',
      'chemistry'
    ];
    for (final subject in subjects) {
      if (title.toLowerCase().contains(subject)) {
        return subject;
      }
    }
    return 'general';
  }

  /// Helper: Extract JSON from markdown
  String _extractJSON(String text) {
    String json = text.trim();
    if (json.startsWith('```json')) {
      json = json.substring(7);
    }
    if (json.startsWith('```')) {
      json = json.substring(3);
    }
    if (json.endsWith('```')) {
      json = json.substring(0, json.length - 3);
    }
    return json.trim();
  }

  /// Helper: Safe JSON parse
  Map<String, dynamic> _parseJSON(String text) {
    try {
      return Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (e) {
      Logger.error('JSON parse error: $e');
      throw Exception('Failed to parse AI response as JSON');
    }
  }
}

// ==================== MODELS ====================

class YouTubeStudyResult {
  final String studyMaterialId;
  final int lessonsCreated;
  final int flashcardsCreated;
  final String timetableId;
  final int estimatedStudyHours;

  YouTubeStudyResult({
    required this.studyMaterialId,
    required this.lessonsCreated,
    required this.flashcardsCreated,
    required this.timetableId,
    required this.estimatedStudyHours,
  });
}

class EnrichedVideoAnalysis {
  final VideoAnalysis original;
  final List<String> chunks;
  final List<List<double>> embeddings;
  final Map<String, dynamic> topicHierarchy;

  EnrichedVideoAnalysis({
    required this.original,
    required this.chunks,
    required this.embeddings,
    required this.topicHierarchy,
  });
}

class KnowledgeGraph {
  final List<CoreTopic> coreTopics;
  final List<ConceptRelationship> conceptRelationships;
  final List<Map<String, dynamic>> learningPath;
  final List<String> prerequisites;
  final String difficulty;

  KnowledgeGraph({
    required this.coreTopics,
    required this.conceptRelationships,
    required this.learningPath,
    required this.prerequisites,
    required this.difficulty,
  });

  factory KnowledgeGraph.fromJSON(Map<String, dynamic> json) {
    return KnowledgeGraph(
      coreTopics: (json['coreTopics'] as List)
          .map((t) => CoreTopic.fromJSON(t))
          .toList(),
      conceptRelationships: (json['conceptRelationships'] as List)
          .map((r) => ConceptRelationship.fromJSON(r))
          .toList(),
      learningPath: List<Map<String, dynamic>>.from(json['learningPath']),
      prerequisites: List<String>.from(json['prerequisites'] ?? []),
      difficulty: json['difficulty'] ?? 'intermediate',
    );
  }
}

class CoreTopic {
  final String name;
  final String description;
  final String importance;
  final int estimatedMinutes;
  final String? difficulty;

  CoreTopic({
    required this.name,
    required this.description,
    required this.importance,
    required this.estimatedMinutes,
    this.difficulty,
  });

  factory CoreTopic.fromJSON(Map<String, dynamic> json) {
    return CoreTopic(
      name: json['name'],
      description: json['description'],
      importance: json['importance'] ?? '',
      estimatedMinutes: json['estimatedMinutes'] ?? 30,
      difficulty: json['difficulty'],
    );
  }
}

class ConceptRelationship {
  final String from;
  final String to;
  final String relationship;

  ConceptRelationship({
    required this.from,
    required this.to,
    required this.relationship,
  });

  factory ConceptRelationship.fromJSON(Map<String, dynamic> json) {
    return ConceptRelationship(
      from: json['from'],
      to: json['to'],
      relationship: json['relationship'],
    );
  }
}

class LearningModule {
  final String title;
  final String description;
  final List<String> concepts;
  final int estimatedMinutes;
  final String difficulty;

  LearningModule({
    required this.title,
    required this.description,
    required this.concepts,
    required this.estimatedMinutes,
    required this.difficulty,
  });
}

class DetailedLesson {
  final String id;
  final String title;
  final String introduction;
  final List<String> learningObjectives;
  final LessonContent mainContent;
  final List<ConceptExplanation> conceptExplanations;
  final List<Map<String, dynamic>> practicalApplications;
  final List<Map<String, dynamic>> interactiveElements;
  final List<Map<String, dynamic>> visualAids;
  final List<Map<String, dynamic>> commonQuestions;
  final List<String> studyTips;
  final List<Map<String, dynamic>> practiceProblems;
  final List<String> furtherLearning;
  final List<String> summary;
  final int estimatedStudyTime;

  DetailedLesson({
    required this.id,
    required this.title,
    required this.introduction,
    required this.learningObjectives,
    required this.mainContent,
    required this.conceptExplanations,
    required this.practicalApplications,
    required this.interactiveElements,
    required this.visualAids,
    required this.commonQuestions,
    required this.studyTips,
    required this.practiceProblems,
    required this.furtherLearning,
    required this.summary,
    required this.estimatedStudyTime,
  });

  factory DetailedLesson.fromJSON(
      Map<String, dynamic> json, LearningModule module) {
    return DetailedLesson(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: json['title'] ?? module.title,
      introduction: json['introduction'] ?? '',
      learningObjectives: List<String>.from(json['learningObjectives'] ?? []),
      mainContent: LessonContent.fromJSON(json['mainContent'] ?? {}),
      conceptExplanations: (json['conceptExplanations'] as List? ?? [])
          .map((c) => ConceptExplanation.fromJSON(c))
          .toList(),
      practicalApplications:
          List<Map<String, dynamic>>.from(json['practicalApplications'] ?? []),
      interactiveElements:
          List<Map<String, dynamic>>.from(json['interactiveElements'] ?? []),
      visualAids: List<Map<String, dynamic>>.from(json['visualAids'] ?? []),
      commonQuestions:
          List<Map<String, dynamic>>.from(json['commonQuestions'] ?? []),
      studyTips: List<String>.from(json['studyTips'] ?? []),
      practiceProblems:
          List<Map<String, dynamic>>.from(json['practiceProblems'] ?? []),
      furtherLearning: List<String>.from(json['furtherLearning'] ?? []),
      summary: List<String>.from(json['summary'] ?? []),
      estimatedStudyTime: json['estimatedStudyTime'] ?? 30,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'introduction': introduction,
      'learningObjectives': learningObjectives,
      'mainContent': mainContent.toMap(),
      'conceptExplanations': conceptExplanations.map((c) => c.toMap()).toList(),
      'practicalApplications': practicalApplications,
      'interactiveElements': interactiveElements,
      'visualAids': visualAids,
      'commonQuestions': commonQuestions,
      'studyTips': studyTips,
      'practiceProblems': practiceProblems,
      'furtherLearning': furtherLearning,
      'summary': summary,
      'estimatedStudyTime': estimatedStudyTime,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class LessonContent {
  final List<ContentSection> sections;

  LessonContent({required this.sections});

  factory LessonContent.fromJSON(Map<String, dynamic> json) {
    return LessonContent(
      sections: (json['sections'] as List? ?? [])
          .map((s) => ContentSection.fromJSON(s))
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sections': sections.map((s) => s.toMap()).toList(),
    };
  }
}

class ContentSection {
  final String heading;
  final String content;
  final List<String> keyPoints;
  final List<String> examples;
  final List<String> videoTimestamps;

  ContentSection({
    required this.heading,
    required this.content,
    required this.keyPoints,
    required this.examples,
    required this.videoTimestamps,
  });

  factory ContentSection.fromJSON(Map<String, dynamic> json) {
    return ContentSection(
      heading: json['heading'] ?? '',
      content: json['content'] ?? '',
      keyPoints: List<String>.from(json['keyPoints'] ?? []),
      examples: List<String>.from(json['examples'] ?? []),
      videoTimestamps: List<String>.from(json['videoTimestamps'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'heading': heading,
      'content': content,
      'keyPoints': keyPoints,
      'examples': examples,
      'videoTimestamps': videoTimestamps,
    };
  }
}

class ConceptExplanation {
  final String concept;
  final String simpleDefinition;
  final String technicalDefinition;
  final String analogy;
  final String commonMistakes;
  final String proTips;

  ConceptExplanation({
    required this.concept,
    required this.simpleDefinition,
    required this.technicalDefinition,
    required this.analogy,
    required this.commonMistakes,
    required this.proTips,
  });

  factory ConceptExplanation.fromJSON(Map<String, dynamic> json) {
    return ConceptExplanation(
      concept: json['concept'] ?? '',
      simpleDefinition: json['simpleDefinition'] ?? '',
      technicalDefinition: json['technicalDefinition'] ?? '',
      analogy: json['analogy'] ?? '',
      commonMistakes: json['commonMistakes'] ?? '',
      proTips: json['proTips'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'concept': concept,
      'simpleDefinition': simpleDefinition,
      'technicalDefinition': technicalDefinition,
      'analogy': analogy,
      'commonMistakes': commonMistakes,
      'proTips': proTips,
    };
  }
}

class StudyPlanResult {
  final String timetableId;
  final int estimatedHours;
  final int dailyLessons;

  StudyPlanResult({
    required this.timetableId,
    required this.estimatedHours,
    required this.dailyLessons,
  });
}
