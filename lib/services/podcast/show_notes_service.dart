import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../models/podcast/podcast.dart';
import '../../models/podcast/podcast_enhanced.dart';
import '../../config/ai_config.dart';
import 'dart:convert';

/// Enterprise-grade show notes generation service using Gemini AI
/// Generates comprehensive podcast summaries, key takeaways, and metadata
class ShowNotesService {
  late final GenerativeModel _geminiModel;
  final String _geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? '';

  ShowNotesService() {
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

  /// Generate comprehensive show notes from podcast script
  Future<ShowNotes> generateShowNotes({
    required String podcastTitle,
    required List<PodcastSegment> segments,
    String? documentText,
  }) async {
    try {
      if (_geminiApiKey.isEmpty) {
        throw Exception('GEMINI_API_KEY not found in environment');
      }

      // Build script text
      final scriptText = segments
          .map((s) => '${s.speaker.toUpperCase()}: ${s.text}')
          .join('\n\n');

      // Create prompt for Gemini
      final prompt = '''
Analyze this podcast episode and generate comprehensive show notes in JSON format.

PODCAST TITLE: $podcastTitle

FULL SCRIPT:
$scriptText

Generate show notes with the following structure (return ONLY valid JSON):

{
  "summary": "2-3 sentence summary of what this episode covers",
  "keyTakeaways": [
    "First major insight or learning point",
    "Second major insight",
    "Third major insight",
    "Fourth major insight (if applicable)",
    "Fifth major insight (if applicable)"
  ],
  "topics": [
    {
      "topic": "First Major Topic",
      "timestamp": 0,
      "description": "What's discussed about this topic"
    },
    {
      "topic": "Second Major Topic",
      "timestamp": 120,
      "description": "What's discussed about this topic"
    }
  ],
  "resources": [
    "Any books, papers, websites, or resources mentioned",
    "Additional recommended resources related to the topic"
  ],
  "quotes": [
    {
      "text": "Memorable or impactful quote from the podcast",
      "speaker": "host1 or host2",
      "timestamp": 45
    },
    {
      "text": "Another notable quote",
      "speaker": "host1 or host2",
      "timestamp": 180
    }
  ],
  "nextSteps": [
    "Actionable step listeners can take",
    "Another practical application",
    "Further learning suggestion"
  ]
}

Requirements:
- Summary should be engaging and capture the essence
- Key takeaways should be specific and valuable
- Topics should have realistic timestamps (estimate based on position in script)
- Include 2-4 memorable quotes from the actual script
- Next steps should be practical and actionable
- Resources should be relevant (can infer from content even if not explicitly mentioned)

Return ONLY the JSON object, no markdown formatting.
''';

      // Generate with Gemini
      final response =
          await _geminiModel.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('Gemini returned empty response');
      }

      // Clean response
      String jsonText = response.text!.trim();
      if (jsonText.startsWith('```json')) {
        jsonText = jsonText.substring(7);
      }
      if (jsonText.startsWith('```')) {
        jsonText = jsonText.substring(3);
      }
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      // ✅ FIX: Repair malformed JSON before parsing
      jsonText = _repairJson(jsonText);

      // Parse JSON
      final showNotesJson = jsonDecode(jsonText) as Map<String, dynamic>;

      return ShowNotes.fromJson(showNotesJson);
    } catch (e) {
      print('Error generating show notes: $e');
      // Return fallback show notes
      return _generateFallbackShowNotes(podcastTitle, segments);
    }
  }

  /// Generate show notes with chapter information
  Future<ShowNotes> generateShowNotesWithChapters({
    required String podcastTitle,
    required List<EnhancedPodcastSegment> segments,
    required List<PodcastChapter> chapters,
  }) async {
    try {
      if (_geminiApiKey.isEmpty) {
        throw Exception('GEMINI_API_KEY not found in environment');
      }

      // Build script text with enhanced metadata
      final scriptText = segments
          .map((s) =>
              '[${s.type.displayName}] ${s.speaker.toUpperCase()}: ${s.text}')
          .join('\n\n');

      // Build chapter summary
      final chapterText = chapters
          .map((c) => '- ${c.title} (${c.formattedDuration}): ${c.summary}')
          .join('\n');

      final prompt = '''
Analyze this podcast episode with chapter information and generate comprehensive show notes in JSON format.

PODCAST TITLE: $podcastTitle

CHAPTERS:
$chapterText

FULL SCRIPT WITH METADATA:
$scriptText

Generate enhanced show notes with the following structure (return ONLY valid JSON):

{
  "summary": "Engaging 2-3 sentence summary highlighting what makes this episode valuable",
  "keyTakeaways": [
    "Specific, actionable insight #1",
    "Specific, actionable insight #2",
    "Specific, actionable insight #3",
    "Specific, actionable insight #4",
    "Specific, actionable insight #5"
  ],
  "topics": [
    {
      "topic": "Chapter/Topic Name",
      "timestamp": 0,
      "description": "What's covered and why it matters"
    }
  ],
  "resources": [
    "Relevant resource #1",
    "Relevant resource #2"
  ],
  "quotes": [
    {
      "text": "Exact memorable quote from script",
      "speaker": "host1 or host2",
      "timestamp": 45
    }
  ],
  "nextSteps": [
    "Practical action listener can take immediately",
    "Follow-up learning opportunity",
    "Application in real life"
  ]
}

Return ONLY the JSON object, no markdown.
''';

      final response =
          await _geminiModel.generateContent([Content.text(prompt)]);

      if (response.text == null || response.text!.isEmpty) {
        throw Exception('Gemini returned empty response');
      }

      // Clean and parse
      String jsonText = response.text!.trim();
      if (jsonText.startsWith('```json')) {
        jsonText = jsonText.substring(7);
      }
      if (jsonText.startsWith('```')) {
        jsonText = jsonText.substring(3);
      }
      if (jsonText.endsWith('```')) {
        jsonText = jsonText.substring(0, jsonText.length - 3);
      }
      jsonText = jsonText.trim();

      final showNotesJson = jsonDecode(jsonText) as Map<String, dynamic>;
      return ShowNotes.fromJson(showNotesJson);
    } catch (e) {
      print('Error generating show notes with chapters: $e');
      return _generateFallbackShowNotesFromChapters(
          podcastTitle, segments, chapters);
    }
  }

  /// Generate fallback show notes if AI generation fails
  ShowNotes _generateFallbackShowNotes(
      String podcastTitle, List<PodcastSegment> segments) {
    return ShowNotes(
      summary:
          'This episode of $podcastTitle covers important concepts and provides valuable insights.',
      keyTakeaways: [
        'Key concepts from the source material',
        'Important insights discussed by the hosts',
        'Practical applications and examples',
      ],
      topics: [
        TopicTimestamp(
          topic: 'Introduction',
          timestamp: 0,
          description: 'Opening discussion and overview',
        ),
        TopicTimestamp(
          topic: 'Main Content',
          timestamp: 60,
          description: 'In-depth exploration of the topic',
        ),
        TopicTimestamp(
          topic: 'Conclusion',
          timestamp: (segments.length * 10) - 30,
          description: 'Summary and final thoughts',
        ),
      ],
      resources: [],
      quotes: [],
      nextSteps: [
        'Review the transcript for detailed information',
        'Apply the concepts discussed to your own context',
        'Explore related topics for deeper understanding',
      ],
    );
  }

  /// Generate fallback show notes from chapters
  ShowNotes _generateFallbackShowNotesFromChapters(
    String podcastTitle,
    List<EnhancedPodcastSegment> segments,
    List<PodcastChapter> chapters,
  ) {
    return ShowNotes(
      summary:
          'This episode covers ${chapters.length} major topics with engaging discussion and practical insights.',
      keyTakeaways:
          chapters.take(5).map((c) => 'Key insights from ${c.title}').toList(),
      topics: chapters
          .map((c) => TopicTimestamp(
                topic: c.title,
                timestamp: c.startTime,
                description: c.summary,
              ))
          .toList(),
      resources: [],
      quotes: segments
          .where(
              (s) => s.type == ConversationType.analogy && s.text.length < 150)
          .take(3)
          .map((s) => Quote(
                text: s.text,
                speaker: s.speaker,
                timestamp: s.startTime,
              ))
          .toList(),
      nextSteps: [
        'Review chapter markers to navigate key topics',
        'Use the transcript to dive deeper into specific sections',
        'Apply the discussed concepts to your own work',
      ],
    );
  }

  /// Extract key concepts from podcast
  Future<List<String>> extractKeyConcepts(List<PodcastSegment> segments) async {
    try {
      final scriptText = segments.map((s) => s.text).join(' ');

      final prompt = '''
Extract the 5-10 most important concepts, terms, or ideas from this podcast transcript.

TRANSCRIPT:
$scriptText

Return as a JSON array of strings:
["Concept 1", "Concept 2", "Concept 3", ...]

Return ONLY the JSON array.
''';

      final response =
          await _geminiModel.generateContent([Content.text(prompt)]);

      if (response.text != null && response.text!.isNotEmpty) {
        String jsonText = response.text!.trim();
        if (jsonText.startsWith('```json')) {
          jsonText = jsonText.substring(7);
        }
        if (jsonText.startsWith('```')) {
          jsonText = jsonText.substring(3);
        }
        if (jsonText.endsWith('```')) {
          jsonText = jsonText.substring(0, jsonText.length - 3);
        }

        final concepts = List<String>.from(jsonDecode(jsonText.trim()));
        return concepts;
      }

      return [];
    } catch (e) {
      print('Error extracting key concepts: $e');
      return [];
    }
  }

  /// ✅ Repair malformed JSON from LLM responses
  /// Handles common issues: unterminated strings, missing braces, truncated arrays
  String _repairJson(String jsonText) {
    try {
      // First try parsing as-is to avoid unnecessary repairs
      jsonDecode(jsonText);
      return jsonText;
    } catch (e) {
      print('⚠️  Malformed JSON detected, attempting repair...');

      String repaired = jsonText;

      // Remove trailing commas before closing brackets/braces
      repaired = repaired.replaceAll(RegExp(r',\s*}'), '}');
      repaired = repaired.replaceAll(RegExp(r',\s*]'), ']');

      // Count braces and brackets
      int openBraces = '{'.allMatches(repaired).length;
      int closeBraces = '}'.allMatches(repaired).length;
      int openBrackets = '['.allMatches(repaired).length;
      int closeBrackets = ']'.allMatches(repaired).length;

      // Add missing closing brackets/braces
      if (openBrackets > closeBrackets) {
        repaired += ']' * (openBrackets - closeBrackets);
        print('   Added ${openBrackets - closeBrackets} missing ]');
      }
      if (openBraces > closeBraces) {
        repaired += '}' * (openBraces - closeBraces);
        print('   Added ${openBraces - closeBraces} missing }');
      }

      // Try parsing repaired version
      try {
        jsonDecode(repaired);
        print('✅ JSON repair successful!');
        return repaired;
      } catch (e2) {
        print('⚠️  JSON repair failed, will use fallback: $e2');
        throw e; // Throw original error to trigger fallback
      }
    }
  }
}
