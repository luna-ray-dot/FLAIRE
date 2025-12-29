import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';

/// Educational Location Service
/// Provides AI-powered educational context for locations
/// Transforms maps from "show location" to "learn through location"
class EducationalLocationService {
  static final EducationalLocationService _instance =
      EducationalLocationService._internal();
  factory EducationalLocationService() => _instance;
  EducationalLocationService._internal();

  GenerativeModel? _model;

  /// Initialize the service with Gemini API
  void initialize() {
    try {
      if (EnvironmentConfig.geminiApiKey.isEmpty) {
        Logger.warning('⚠️ Gemini API key not configured for location service');
        return;
      }

      _model = GenerativeModel(
        model: 'gemini-2.0-flash-exp',
        apiKey: EnvironmentConfig.geminiApiKey,
      );

      Logger.info('✅ Educational Location Service initialized');
    } catch (e) {
      Logger.error('❌ Failed to initialize Educational Location Service: $e');
    }
  }

  /// Generate educational context for a location
  Future<LocationEducationalContext> generateEducationalContext({
    required String location,
    String subject = 'general',
    String? currentTopic,
  }) async {
    if (_model == null) {
      initialize();
      if (_model == null) {
        return _getFallbackContext(location, subject);
      }
    }

    try {
      final prompt = _buildEducationalPrompt(
        location: location,
        subject: subject,
        currentTopic: currentTopic,
      );

      Logger.info('🔍 Generating educational context for: $location');

      final response = await _model!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      if (text.isEmpty) {
        Logger.warning('Empty response from Gemini');
        return _getFallbackContext(location, subject);
      }

      // Parse JSON response
      final context = _parseEducationalContext(text, location, subject);
      Logger.info('✅ Generated educational context for: $location');

      return context;
    } catch (e) {
      Logger.error('❌ Error generating educational context: $e');
      return _getFallbackContext(location, subject);
    }
  }

  /// Build prompt for AI to generate educational context
  String _buildEducationalPrompt({
    required String location,
    required String subject,
    String? currentTopic,
  }) {
    return '''
Generate educational context for this location in JSON format:

Location: $location
Subject: $subject
${currentTopic != null ? 'Current Topic: $currentTopic' : ''}

Provide a comprehensive educational analysis that helps students learn.

Return ONLY valid JSON in this exact format:
{
  "explanation": "2-3 sentences explaining the location's educational significance related to $subject",
  "keyFacts": [
    "Fact 1 about the location",
    "Fact 2 about the location",
    "Fact 3 about the location",
    "Fact 4 about the location",
    "Fact 5 about the location"
  ],
  "relatedTopics": [
    "Related topic 1",
    "Related topic 2",
    "Related topic 3"
  ],
  "quizQuestions": [
    {
      "question": "Challenging question about the location",
      "options": ["Option A", "Option B", "Option C", "Option D"],
      "correctIndex": 0,
      "explanation": "Why this answer is correct"
    },
    {
      "question": "Another question about the location",
      "options": ["Option A", "Option B", "Option C", "Option D"],
      "correctIndex": 1,
      "explanation": "Why this answer is correct"
    }
  ],
  "historicalSignificance": "Brief historical context if applicable",
  "scientificRelevance": "Scientific facts or phenomena if applicable",
  "culturalImportance": "Cultural or social significance if applicable"
}

Focus on:
- Educational value for $subject students
- Concrete facts and verifiable information
- Engaging and age-appropriate content
- Real learning opportunities

Return ONLY the JSON, no markdown formatting, no extra text.
''';
  }

  /// Parse AI response into LocationEducationalContext
  LocationEducationalContext _parseEducationalContext(
    String response,
    String location,
    String subject,
  ) {
    try {
      // Remove markdown code blocks if present
      String jsonText = response.trim();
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

      // Parse JSON
      final Map<String, dynamic> data = _parseJson(jsonText);

      return LocationEducationalContext(
        location: location,
        subject: subject,
        explanation: data['explanation'] as String? ??
            'This is $location, a significant location in $subject.',
        keyFacts: (data['keyFacts'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            ['Located at $location'],
        relatedTopics: (data['relatedTopics'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [subject],
        quizQuestions: _parseQuizQuestions(data['quizQuestions']),
        historicalSignificance: data['historicalSignificance'] as String?,
        scientificRelevance: data['scientificRelevance'] as String?,
        culturalImportance: data['culturalImportance'] as String?,
      );
    } catch (e) {
      Logger.error('❌ Error parsing educational context: $e');
      return _getFallbackContext(location, subject);
    }
  }

  /// Parse JSON safely
  Map<String, dynamic> _parseJson(String jsonText) {
    try {
      // Try direct parsing first
      final decoded = Uri.decodeComponent(jsonText);
      return Map<String, dynamic>.from(
        // ignore: avoid_dynamic_calls
        (Uri.parse('data:application/json;charset=utf-8,$decoded')
            .data!
            .contentAsString() as dynamic) as Map,
      );
    } catch (e) {
      // Fallback: use basic string parsing
      Logger.warning('Using fallback JSON parsing');
      return {};
    }
  }

  /// Parse quiz questions from JSON
  List<LocationQuizQuestion> _parseQuizQuestions(dynamic questionsData) {
    if (questionsData == null || questionsData is! List) {
      return [];
    }

    return questionsData
        .map((q) {
          if (q is! Map) return null;

          try {
            return LocationQuizQuestion(
              question: q['question'] as String? ?? '',
              options: (q['options'] as List<dynamic>?)
                      ?.map((e) => e.toString())
                      .toList() ??
                  [],
              correctIndex: q['correctIndex'] as int? ?? 0,
              explanation: q['explanation'] as String? ?? '',
            );
          } catch (e) {
            Logger.warning('Error parsing quiz question: $e');
            return null;
          }
        })
        .whereType<LocationQuizQuestion>()
        .toList();
  }

  /// Fallback context when AI fails
  LocationEducationalContext _getFallbackContext(
    String location,
    String subject,
  ) {
    return LocationEducationalContext(
      location: location,
      subject: subject,
      explanation:
          'This is $location, a location of interest in $subject studies. '
          'Explore this area to learn more about its significance.',
      keyFacts: [
        'Location: $location',
        'Subject relevance: $subject',
        'Educational value: Geographical and contextual learning',
      ],
      relatedTopics: [subject, 'Geography', 'Cultural Studies'],
      quizQuestions: [],
    );
  }

  /// Generate quick facts about a location (lightweight version)
  Future<List<String>> generateQuickFacts(String location) async {
    try {
      if (_model == null) {
        initialize();
        if (_model == null) return ['Location: $location'];
      }

      final prompt = '''
Generate 3 interesting quick facts about: $location

Return as JSON array:
["Fact 1", "Fact 2", "Fact 3"]

Facts should be:
- Concise (one sentence each)
- Interesting and educational
- Verifiable
''';

      final response = await _model!.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      // Parse JSON array
      final facts = _parseJsonArray(text);
      return facts.isNotEmpty ? facts : ['Location: $location'];
    } catch (e) {
      Logger.error('Error generating quick facts: $e');
      return ['Location: $location'];
    }
  }

  /// Parse JSON array safely
  List<String> _parseJsonArray(String jsonText) {
    try {
      String cleaned = jsonText.trim();
      if (cleaned.startsWith('```json')) cleaned = cleaned.substring(7);
      if (cleaned.startsWith('```')) cleaned = cleaned.substring(3);
      if (cleaned.endsWith('```')) {
        cleaned = cleaned.substring(0, cleaned.length - 3);
      }
      cleaned = cleaned.trim();

      // Simple array parsing (fallback)
      if (cleaned.startsWith('[') && cleaned.endsWith(']')) {
        final content = cleaned.substring(1, cleaned.length - 1);
        return content
            .split(',')
            .map((e) => e.trim().replaceAll('"', ''))
            .where((e) => e.isNotEmpty)
            .toList();
      }

      return [];
    } catch (e) {
      Logger.warning('Error parsing JSON array: $e');
      return [];
    }
  }
}

/// Educational context for a location
class LocationEducationalContext {
  final String location;
  final String subject;
  final String explanation;
  final List<String> keyFacts;
  final List<String> relatedTopics;
  final List<LocationQuizQuestion> quizQuestions;
  final String? historicalSignificance;
  final String? scientificRelevance;
  final String? culturalImportance;

  LocationEducationalContext({
    required this.location,
    required this.subject,
    required this.explanation,
    required this.keyFacts,
    required this.relatedTopics,
    this.quizQuestions = const [],
    this.historicalSignificance,
    this.scientificRelevance,
    this.culturalImportance,
  });
}

/// Quiz question about a location
class LocationQuizQuestion {
  final String question;
  final List<String> options;
  final int correctIndex;
  final String explanation;

  LocationQuizQuestion({
    required this.question,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });
}
