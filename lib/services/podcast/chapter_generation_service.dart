import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import '../../models/podcast/podcast.dart';
import '../../models/podcast/podcast_enhanced.dart';
import '../../config/ai_config.dart';

/// Enterprise-grade chapter generation service using Gemini AI
/// Automatically identifies logical sections and creates chapter markers
class ChapterGenerationService {
  late final GenerativeModel _geminiModel;
  final String _geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? '';

  ChapterGenerationService() {
    if (_geminiApiKey.isNotEmpty) {
      _geminiModel = GenerativeModel(
        model: AIConfig.geminiTextModel,
        apiKey: _geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 4096,
        ),
      );
    }
  }

  /// Generate chapter markers from podcast script
  Future<List<PodcastChapter>> generateChapters({
    required List<PodcastSegment> segments,
    required int totalDurationSeconds,
  }) async {
    try {
      if (_geminiApiKey.isEmpty) {
        throw Exception('GEMINI_API_KEY not found in environment');
      }

      // Build script with segment indices
      final scriptWithIndices = segments.asMap().entries.map((entry) {
        final index = entry.key;
        final segment = entry.value;
        return '[Segment $index] ${segment.speaker.toUpperCase()}: ${segment.text}';
      }).join('\n\n');

      final prompt = '''
Analyze this podcast script and identify logical chapter divisions.

TOTAL DURATION: $totalDurationSeconds seconds
NUMBER OF SEGMENTS: ${segments.length}

SCRIPT:
$scriptWithIndices

Create 3-6 chapters that represent major topic transitions or sections.
Each chapter should be at least 60 seconds long.

Return ONLY valid JSON in this format:
{
  "chapters": [
    {
      "title": "Compelling chapter title",
      "summary": "What's covered in this chapter",
      "startSegment": 0,
      "endSegment": 5,
      "keywords": ["keyword1", "keyword2", "keyword3"]
    }
  ]
}

Requirements:
- Chapter titles should be concise and descriptive
- Summaries should explain what listeners will learn
- Keywords should highlight main concepts
- Chapters should cover the entire podcast (first segment to last segment)
- Return ONLY JSON, no markdown formatting
''';

      final response =
          await _geminiModel.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('Gemini returned empty response');
      }

      // Clean response
      String jsonText = response.text!.trim();
      if (jsonText.startsWith('```json')) jsonText = jsonText.substring(7);
      if (jsonText.startsWith('```')) jsonText = jsonText.substring(3);
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      // Parse JSON
      final chaptersJson = jsonDecode(jsonText) as Map<String, dynamic>;
      final chaptersList = chaptersJson['chapters'] as List<dynamic>;

      // Convert to PodcastChapter objects with calculated timestamps
      final chapters = <PodcastChapter>[];
      final secondsPerSegment = totalDurationSeconds / segments.length;

      for (final chapterData in chaptersList) {
        final data = chapterData as Map<String, dynamic>;
        final startSegment = data['startSegment'] as int;
        final endSegment = data['endSegment'] as int;

        final startTime = (startSegment * secondsPerSegment).round();
        final endTime = (endSegment * secondsPerSegment).round();

        chapters.add(PodcastChapter(
          title: data['title'] as String,
          summary: data['summary'] as String,
          startTime: startTime,
          endTime: endTime,
          keywords: List<String>.from(data['keywords'] ?? []),
        ));
      }

      return chapters;
    } catch (e) {
      print('Error generating chapters: $e');
      return _generateFallbackChapters(segments.length, totalDurationSeconds);
    }
  }

  /// Generate enhanced chapters with conversation metadata
  Future<List<PodcastChapter>> generateEnhancedChapters({
    required List<EnhancedPodcastSegment> segments,
  }) async {
    try {
      if (_geminiApiKey.isEmpty) {
        throw Exception('GEMINI_API_KEY not found in environment');
      }

      // Calculate total duration from segments
      final totalDuration = segments.isEmpty ? 0 : segments.last.endTime;

      // Build script with metadata
      final scriptWithMetadata = segments.asMap().entries.map((entry) {
        final index = entry.key;
        final segment = entry.value;
        return '[Segment $index | ${segment.type.displayName}] ${segment.speaker.toUpperCase()}: ${segment.text}';
      }).join('\n\n');

      final prompt = '''
Analyze this podcast script with conversation metadata and create intelligent chapters.

TOTAL DURATION: $totalDuration seconds
NUMBER OF SEGMENTS: ${segments.length}

SCRIPT WITH METADATA:
$scriptWithMetadata

Create 4-7 chapters based on natural topic transitions, conversation flow, and segment types.
Use the conversation types (intro, question, answer, transition, etc.) to identify logical breaks.

Return ONLY valid JSON:
{
  "chapters": [
    {
      "title": "Engaging chapter title",
      "summary": "What this chapter covers and why it matters",
      "startSegment": 0,
      "endSegment": 10,
      "keywords": ["concept1", "concept2", "concept3"]
    }
  ]
}

Guidelines:
- Use conversation transitions to identify chapter breaks
- Intro segments usually mark new chapters
- Chapters should group related Q&A exchanges
- Each chapter should have a clear theme
- Return ONLY JSON
''';

      final response =
          await _geminiModel.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('Gemini returned empty response');
      }

      // Clean and parse
      String jsonText = response.text!.trim();
      if (jsonText.startsWith('```json')) jsonText = jsonText.substring(7);
      if (jsonText.startsWith('```')) jsonText = jsonText.substring(3);
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      final chaptersJson = jsonDecode(jsonText) as Map<String, dynamic>;
      final chaptersList = chaptersJson['chapters'] as List<dynamic>;

      // Convert using actual segment timestamps
      final chapters = <PodcastChapter>[];

      for (final chapterData in chaptersList) {
        final data = chapterData as Map<String, dynamic>;
        final startSegment = data['startSegment'] as int;
        final endSegment = data['endSegment'] as int;

        if (startSegment >= 0 &&
            startSegment < segments.length &&
            endSegment >= 0 &&
            endSegment < segments.length) {
          final startTime = segments[startSegment].startTime;
          final endTime = segments[endSegment].endTime;

          chapters.add(PodcastChapter(
            title: data['title'] as String,
            summary: data['summary'] as String,
            startTime: startTime,
            endTime: endTime,
            keywords: List<String>.from(data['keywords'] ?? []),
          ));
        }
      }

      return chapters;
    } catch (e) {
      print('Error generating enhanced chapters: $e');
      return _generateFallbackEnhancedChapters(segments);
    }
  }

  /// Generate fallback chapters if AI generation fails
  List<PodcastChapter> _generateFallbackChapters(
    int numSegments,
    int totalDuration,
  ) {
    final chapters = <PodcastChapter>[];

    // Create 3 basic chapters: intro, main, conclusion
    final secondsPerChapter = totalDuration ~/ 3;

    chapters.add(PodcastChapter(
      title: 'Introduction',
      summary: 'Opening discussion and overview of topics',
      startTime: 0,
      endTime: secondsPerChapter,
      keywords: ['introduction', 'overview'],
    ));

    chapters.add(PodcastChapter(
      title: 'Main Discussion',
      summary: 'In-depth exploration of key concepts',
      startTime: secondsPerChapter,
      endTime: secondsPerChapter * 2,
      keywords: ['main content', 'discussion'],
    ));

    chapters.add(PodcastChapter(
      title: 'Conclusion',
      summary: 'Summary and final thoughts',
      startTime: secondsPerChapter * 2,
      endTime: totalDuration,
      keywords: ['conclusion', 'summary'],
    ));

    return chapters;
  }

  /// Generate fallback chapters from enhanced segments
  List<PodcastChapter> _generateFallbackEnhancedChapters(
    List<EnhancedPodcastSegment> segments,
  ) {
    final chapters = <PodcastChapter>[];

    if (segments.isEmpty) return chapters;

    // Find natural breaks based on conversation types
    final breakPoints = <int>[0]; // Always start with first segment

    for (var i = 1; i < segments.length; i++) {
      final prevSegment = segments[i - 1];
      final currentSegment = segments[i];

      // Add break point if:
      // 1. New intro starts
      // 2. Major transition
      // 3. Topic shifts (detect by speaker + type changes)
      if (currentSegment.type == ConversationType.intro ||
          currentSegment.type == ConversationType.transition ||
          (prevSegment.type == ConversationType.summary &&
              currentSegment.type == ConversationType.question)) {
        breakPoints.add(i);
      }
    }

    breakPoints.add(segments.length - 1); // Always end with last segment

    // Create chapters from break points
    for (var i = 0; i < breakPoints.length - 1; i++) {
      final startIdx = breakPoints[i];
      final endIdx = breakPoints[i + 1];

      final title = _generateChapterTitle(
        segments.sublist(startIdx, endIdx + 1),
        i + 1,
      );

      chapters.add(PodcastChapter(
        title: title,
        summary: 'Discussion covering various aspects of the topic',
        startTime: segments[startIdx].startTime,
        endTime: segments[endIdx].endTime,
        keywords: [],
      ));
    }

    return chapters;
  }

  /// Generate a chapter title from segment content
  String _generateChapterTitle(List<EnhancedPodcastSegment> segments, int num) {
    if (segments.isEmpty) return 'Chapter $num';

    final firstSegment = segments.first;

    switch (firstSegment.type) {
      case ConversationType.intro:
        return 'Introduction';
      case ConversationType.outro:
        return 'Conclusion';
      case ConversationType.transition:
        return 'Chapter $num';
      default:
        return 'Chapter $num: Discussion';
    }
  }

  /// Extract topics from script for chapter keywords
  Future<List<String>> extractTopics(String scriptText) async {
    try {
      final prompt = '''
Extract 5-8 main topics/concepts from this podcast script.

SCRIPT:
$scriptText

Return as JSON array:
["Topic 1", "Topic 2", "Topic 3", ...]

Return ONLY the JSON array.
''';

      final response =
          await _geminiModel.generateContent([Content.text(prompt)]);

      if (response.text != null && response.text!.isNotEmpty) {
        String jsonText = response.text!.trim();
        if (jsonText.startsWith('```json')) jsonText = jsonText.substring(7);
        if (jsonText.startsWith('```')) jsonText = jsonText.substring(3);
        if (jsonText.endsWith('```')) {
          jsonText = jsonText.substring(0, jsonText.length - 3);
        }

        return List<String>.from(jsonDecode(jsonText.trim()));
      }

      return [];
    } catch (e) {
      print('Error extracting topics: $e');
      return [];
    }
  }
}
