import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import '../../utils/retry.dart';

/// Content Analysis Service - NotebookLM-style document intelligence
///
/// Analyzes documents to extract:
/// 1. Main themes and topics
/// 2. Cross-document relationships
/// 3. Key arguments and evidence
/// 4. Controversies and debates
/// 5. Hierarchical outline structure
class ContentAnalysisService {
  final String _geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  late final GenerativeModel _geminiModel;

  ContentAnalysisService() {
    if (_geminiApiKey.isNotEmpty) {
      _geminiModel = GenerativeModel(
        model: 'gemini-2.5-flash', // Updated to working model
        apiKey: _geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 8192,
        ),
      );
    }
  }

  /// Main analysis pipeline - comprehensive document understanding
  Future<ContentAnalysisResult> analyzeDocuments({
    required List<String> documents,
    required List<String> documentNames,
  }) async {
    try {
      print(
          '🔍 Starting content analysis for ${documents.length} documents...');

      // Step 1: Extract themes from all documents
      print('📊 Extracting main themes...');
      final themes = await extractMainThemes(documents, documentNames);
      print('✅ Found ${themes.length} main themes');

      // Step 2: Find cross-document connections
      print('🔗 Finding cross-document connections...');
      final connections = await findCrossDocumentConnections(themes, documents);
      print('✅ Found ${connections.length} connections');

      // Step 3: Detect controversies and debates
      print('⚔️ Detecting controversies...');
      final controversies = await detectControversies(documents, documentNames);
      print('✅ Found ${controversies.length} debate points');

      // Step 4: Extract key arguments
      print('💡 Extracting key arguments...');
      final arguments = await extractKeyArguments(documents, documentNames);
      print('✅ Found ${arguments.length} key arguments');

      // Step 5: Create hierarchical outline
      print('📋 Creating hierarchical outline...');
      final outline = await createHierarchicalOutline(
        themes: themes,
        connections: connections,
        controversies: controversies,
        arguments: arguments,
      );
      print('✅ Created outline with ${outline.sections.length} sections');

      return ContentAnalysisResult(
        themes: themes,
        connections: connections,
        controversies: controversies,
        arguments: arguments,
        outline: outline,
      );
    } catch (e) {
      print('❌ Content analysis error: $e');
      rethrow;
    }
  }

  /// Extract main themes from all documents
  Future<List<Theme>> extractMainThemes(
    List<String> documents,
    List<String> documentNames,
  ) async {
    final prompt =
        '''Analyze these documents and extract the main themes and topics.

DOCUMENTS:
${documents.asMap().entries.map((e) => '''
DOCUMENT ${e.key + 1}: ${documentNames[e.key]}
${e.value}
''').join('\n---\n')}

TASK:
Extract 5-10 main themes across all documents. For each theme:
1. Identify the core concept
2. Note which documents discuss it
3. Rate its importance (1-10)
4. Identify key points and subtopics

FORMAT AS JSON:
{
  "themes": [
    {
      "id": "theme_1",
      "name": "Main theme name",
      "description": "Brief description",
      "importance": 8,
      "documentIndexes": [0, 1],
      "keyPoints": ["point 1", "point 2"],
      "subtopics": ["subtopic 1", "subtopic 2"]
    }
  ]
}

Return ONLY valid JSON, no markdown.''';

    final response = await Retry.run(
      () => _geminiModel.generateContent([Content.text(prompt)]),
      shouldRetry: (error) {
        final s = error.toString().toLowerCase();
        return s.contains('socketexception') ||
            s.contains('connection reset') ||
            s.contains('timeout') ||
            s.contains('503');
      },
    );
    final jsonText = _cleanJsonResponse(response.text ?? '{}');
    final data = jsonDecode(jsonText) as Map<String, dynamic>;

    final themesList =
        (data['themes'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    return themesList.map((t) => Theme.fromJson(t)).toList();
  }

  /// Find connections between themes across documents
  Future<List<Connection>> findCrossDocumentConnections(
    List<Theme> themes,
    List<String> documents,
  ) async {
    final themesSummary = themes
        .map((t) =>
            '${t.name}: ${t.description} (docs: ${t.documentIndexes.join(", ")})')
        .join('\n');

    final prompt = '''Analyze how these themes connect across documents.

THEMES:
$themesSummary

TASK:
Find connections, relationships, and dependencies between themes.
Consider:
- Cause and effect relationships
- Supporting/contradicting relationships
- Prerequisite knowledge
- Complementary concepts

FORMAT AS JSON:
{
  "connections": [
    {
      "sourceThemeId": "theme_1",
      "targetThemeId": "theme_2",
      "type": "supports|contradicts|causes|requires|complements",
      "strength": 0.8,
      "description": "How they connect"
    }
  ]
}

Return ONLY valid JSON.''';

    final response = await Retry.run(
      () => _geminiModel.generateContent([Content.text(prompt)]),
      shouldRetry: (error) {
        final s = error.toString().toLowerCase();
        return s.contains('socketexception') ||
            s.contains('connection reset') ||
            s.contains('timeout') ||
            s.contains('503');
      },
    );
    final jsonText = _cleanJsonResponse(response.text ?? '{}');
    final data = jsonDecode(jsonText) as Map<String, dynamic>;

    final connectionsList =
        (data['connections'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    return connectionsList.map((c) => Connection.fromJson(c)).toList();
  }

  /// Detect controversies and debates in documents
  Future<List<Controversy>> detectControversies(
    List<String> documents,
    List<String> documentNames,
  ) async {
    final prompt =
        '''Analyze these documents for controversies, debates, or differing viewpoints.

DOCUMENTS:
${documents.asMap().entries.map((e) => '''
DOCUMENT ${e.key + 1}: ${documentNames[e.key]}
${e.value.substring(0, e.value.length > 2000 ? 2000 : e.value.length)}
''').join('\n---\n')}

TASK:
Identify areas where:
- Documents present different perspectives
- There are conflicting claims
- Multiple solutions are proposed
- Trade-offs are discussed

FORMAT AS JSON:
{
  "controversies": [
    {
      "topic": "The controversial topic",
      "viewpoint1": {
        "description": "First perspective",
        "documentIndexes": [0],
        "evidence": ["supporting point 1"]
      },
      "viewpoint2": {
        "description": "Opposing perspective",
        "documentIndexes": [1],
        "evidence": ["supporting point 1"]
      },
      "significance": "high|medium|low"
    }
  ]
}

Return ONLY valid JSON.''';

    final response = await _geminiModel.generateContent([Content.text(prompt)]);
    final jsonText = _cleanJsonResponse(response.text ?? '{}');
    final data = jsonDecode(jsonText) as Map<String, dynamic>;

    final controversiesList =
        (data['controversies'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    return controversiesList.map((c) => Controversy.fromJson(c)).toList();
  }

  /// Extract key arguments with evidence
  Future<List<Argument>> extractKeyArguments(
    List<String> documents,
    List<String> documentNames,
  ) async {
    final prompt = '''Extract the key arguments and claims from these documents.

DOCUMENTS:
${documents.asMap().entries.map((e) => '''
DOCUMENT ${e.key + 1}: ${documentNames[e.key]}
${e.value.substring(0, e.value.length > 2000 ? 2000 : e.value.length)}
''').join('\n---\n')}

TASK:
For each document, identify:
- Main arguments or claims
- Supporting evidence
- Reasoning or logic used

FORMAT AS JSON:
{
  "arguments": [
    {
      "claim": "The main argument or claim",
      "documentIndex": 0,
      "evidence": ["evidence 1", "evidence 2"],
      "reasoning": "The logical reasoning",
      "strength": "strong|moderate|weak"
    }
  ]
}

Return ONLY valid JSON.''';

    final response = await _geminiModel.generateContent([Content.text(prompt)]);
    final jsonText = _cleanJsonResponse(response.text ?? '{}');
    final data = jsonDecode(jsonText) as Map<String, dynamic>;

    final argumentsList =
        (data['arguments'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    return argumentsList.map((a) => Argument.fromJson(a)).toList();
  }

  /// Create hierarchical outline for podcast structure
  Future<PodcastOutline> createHierarchicalOutline({
    required List<Theme> themes,
    required List<Connection> connections,
    required List<Controversy> controversies,
    required List<Argument> arguments,
  }) async {
    final themesJson = jsonEncode(themes.map((t) => t.toJson()).toList());
    final connectionsJson =
        jsonEncode(connections.map((c) => c.toJson()).toList());
    final controversiesJson =
        jsonEncode(controversies.map((c) => c.toJson()).toList());

    final prompt = '''Create a hierarchical podcast outline from this analysis.

THEMES: $themesJson
CONNECTIONS: $connectionsJson
CONTROVERSIES: $controversiesJson

TASK:
Create a logical, engaging outline for a podcast that:
1. Starts with an engaging introduction
2. Progresses through themes logically
3. Highlights connections and debates
4. Builds to a synthesized conclusion

FORMAT AS JSON:
{
  "title": "Compelling podcast title",
  "hook": "Engaging opening hook",
  "sections": [
    {
      "title": "Section title",
      "duration": "2-3 minutes",
      "type": "intro|main|debate|synthesis|conclusion",
      "themes": ["theme_1"],
      "keyPoints": ["point 1", "point 2"],
      "talkingPoints": ["How to discuss this"],
      "transitionTo": "Next section preview"
    }
  ],
  "conclusion": "Key takeaways summary"
}

Return ONLY valid JSON.''';

    final response = await _geminiModel.generateContent([Content.text(prompt)]);
    final jsonText = _cleanJsonResponse(response.text ?? '{}');
    final data = jsonDecode(jsonText) as Map<String, dynamic>;

    return PodcastOutline.fromJson(data);
  }

  /// Clean JSON response (remove markdown code blocks)
  String _cleanJsonResponse(String text) {
    String cleaned = text.trim();
    if (cleaned.startsWith('```json')) cleaned = cleaned.substring(7);
    if (cleaned.startsWith('```')) cleaned = cleaned.substring(3);
    if (cleaned.endsWith('```')) {
      cleaned = cleaned.substring(0, cleaned.length - 3);
    }
    return cleaned.trim();
  }
}

/// Models for content analysis results

class ContentAnalysisResult {
  final List<Theme> themes;
  final List<Connection> connections;
  final List<Controversy> controversies;
  final List<Argument> arguments;
  final PodcastOutline outline;

  ContentAnalysisResult({
    required this.themes,
    required this.connections,
    required this.controversies,
    required this.arguments,
    required this.outline,
  });
}

class Theme {
  final String id;
  final String name;
  final String description;
  final int importance;
  final List<int> documentIndexes;
  final List<String> keyPoints;
  final List<String> subtopics;

  Theme({
    required this.id,
    required this.name,
    required this.description,
    required this.importance,
    required this.documentIndexes,
    required this.keyPoints,
    required this.subtopics,
  });

  factory Theme.fromJson(Map<String, dynamic> json) => Theme(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        importance: json['importance'] as int? ?? 5,
        documentIndexes: (json['documentIndexes'] as List?)?.cast<int>() ?? [],
        keyPoints: (json['keyPoints'] as List?)?.cast<String>() ?? [],
        subtopics: (json['subtopics'] as List?)?.cast<String>() ?? [],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'importance': importance,
        'documentIndexes': documentIndexes,
        'keyPoints': keyPoints,
        'subtopics': subtopics,
      };
}

class Connection {
  final String sourceThemeId;
  final String targetThemeId;
  final String type;
  final double strength;
  final String description;

  Connection({
    required this.sourceThemeId,
    required this.targetThemeId,
    required this.type,
    required this.strength,
    required this.description,
  });

  factory Connection.fromJson(Map<String, dynamic> json) => Connection(
        sourceThemeId: json['sourceThemeId'] as String? ?? '',
        targetThemeId: json['targetThemeId'] as String? ?? '',
        type: json['type'] as String? ?? 'relates',
        strength: (json['strength'] as num?)?.toDouble() ?? 0.5,
        description: json['description'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'sourceThemeId': sourceThemeId,
        'targetThemeId': targetThemeId,
        'type': type,
        'strength': strength,
        'description': description,
      };
}

class Controversy {
  final String topic;
  final Viewpoint viewpoint1;
  final Viewpoint viewpoint2;
  final String significance;

  Controversy({
    required this.topic,
    required this.viewpoint1,
    required this.viewpoint2,
    required this.significance,
  });

  factory Controversy.fromJson(Map<String, dynamic> json) => Controversy(
        topic: json['topic'] as String? ?? '',
        viewpoint1: Viewpoint.fromJson(
            json['viewpoint1'] as Map<String, dynamic>? ?? {}),
        viewpoint2: Viewpoint.fromJson(
            json['viewpoint2'] as Map<String, dynamic>? ?? {}),
        significance: json['significance'] as String? ?? 'medium',
      );

  Map<String, dynamic> toJson() => {
        'topic': topic,
        'viewpoint1': viewpoint1.toJson(),
        'viewpoint2': viewpoint2.toJson(),
        'significance': significance,
      };
}

class Viewpoint {
  final String description;
  final List<int> documentIndexes;
  final List<String> evidence;

  Viewpoint({
    required this.description,
    required this.documentIndexes,
    required this.evidence,
  });

  factory Viewpoint.fromJson(Map<String, dynamic> json) => Viewpoint(
        description: json['description'] as String? ?? '',
        documentIndexes: (json['documentIndexes'] as List?)?.cast<int>() ?? [],
        evidence: (json['evidence'] as List?)?.cast<String>() ?? [],
      );

  Map<String, dynamic> toJson() => {
        'description': description,
        'documentIndexes': documentIndexes,
        'evidence': evidence,
      };
}

class Argument {
  final String claim;
  final int documentIndex;
  final List<String> evidence;
  final String reasoning;
  final String strength;

  Argument({
    required this.claim,
    required this.documentIndex,
    required this.evidence,
    required this.reasoning,
    required this.strength,
  });

  factory Argument.fromJson(Map<String, dynamic> json) => Argument(
        claim: json['claim'] as String? ?? '',
        documentIndex: json['documentIndex'] as int? ?? 0,
        evidence: (json['evidence'] as List?)?.cast<String>() ?? [],
        reasoning: json['reasoning'] as String? ?? '',
        strength: json['strength'] as String? ?? 'moderate',
      );

  Map<String, dynamic> toJson() => {
        'claim': claim,
        'documentIndex': documentIndex,
        'evidence': evidence,
        'reasoning': reasoning,
        'strength': strength,
      };
}

class PodcastOutline {
  final String title;
  final String hook;
  final List<OutlineSection> sections;
  final String conclusion;

  PodcastOutline({
    required this.title,
    required this.hook,
    required this.sections,
    required this.conclusion,
  });

  factory PodcastOutline.fromJson(Map<String, dynamic> json) => PodcastOutline(
        title: json['title'] as String? ?? 'Podcast',
        hook: json['hook'] as String? ?? '',
        sections: (json['sections'] as List?)
                ?.map((s) => OutlineSection.fromJson(s as Map<String, dynamic>))
                .toList() ??
            [],
        conclusion: json['conclusion'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'hook': hook,
        'sections': sections.map((s) => s.toJson()).toList(),
        'conclusion': conclusion,
      };
}

class OutlineSection {
  final String title;
  final String duration;
  final String type;
  final List<String> themes;
  final List<String> keyPoints;
  final List<String> talkingPoints;
  final String transitionTo;

  OutlineSection({
    required this.title,
    required this.duration,
    required this.type,
    required this.themes,
    required this.keyPoints,
    required this.talkingPoints,
    required this.transitionTo,
  });

  factory OutlineSection.fromJson(Map<String, dynamic> json) => OutlineSection(
        title: json['title'] as String? ?? '',
        duration: json['duration'] as String? ?? '2-3 minutes',
        type: json['type'] as String? ?? 'main',
        themes: (json['themes'] as List?)?.cast<String>() ?? [],
        keyPoints: (json['keyPoints'] as List?)?.cast<String>() ?? [],
        talkingPoints: (json['talkingPoints'] as List?)?.cast<String>() ?? [],
        transitionTo: json['transitionTo'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'duration': duration,
        'type': type,
        'themes': themes,
        'keyPoints': keyPoints,
        'talkingPoints': talkingPoints,
        'transitionTo': transitionTo,
      };
}
