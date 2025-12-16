import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:convert';
import 'content_analysis_service.dart';
import '../../utils/retry.dart';

/// Document Synthesis Service - Intelligent multi-document integration
///
/// Unlike simple concatenation, this service:
/// 1. Synthesizes information across documents
/// 2. Resolves contradictions
/// 3. Builds unified narrative
/// 4. Maintains source attribution
class DocumentSynthesisService {
  final String _geminiApiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  late final GenerativeModel _geminiModel;
  final ContentAnalysisService _analysisService = ContentAnalysisService();

  DocumentSynthesisService() {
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

  /// Main synthesis pipeline - intelligent document merging
  Future<SynthesisResult> synthesizeDocuments({
    required List<String> documents,
    required List<String> documentNames,
    String? sessionId, // For RAG integration
  }) async {
    try {
      print('🔄 Starting document synthesis...');

      // Step 1: Analyze documents for structure
      print('📊 Analyzing document structure...');
      final analysis = await _analysisService.analyzeDocuments(
        documents: documents,
        documentNames: documentNames,
      );

      // Step 2: Build unified narrative
      print('✍️ Building unified narrative...');
      final narrative = await _buildUnifiedNarrative(
        analysis: analysis,
        documents: documents,
        documentNames: documentNames,
      );

      // Step 3: Resolve contradictions
      print('🔍 Resolving contradictions...');
      final resolvedContradictions = await _resolveContradictions(
        analysis.controversies,
        documents,
        documentNames,
      );

      // Step 4: Create source attribution map
      print('📝 Creating source attribution...');
      final attribution = _createSourceAttribution(
        analysis: analysis,
        documents: documents,
        documentNames: documentNames,
      );

      print('✅ Synthesis complete!');

      return SynthesisResult(
        unifiedNarrative: narrative,
        resolvedContradictions: resolvedContradictions,
        sourceAttribution: attribution,
        analysis: analysis,
      );
    } catch (e) {
      print('❌ Synthesis error: $e');
      rethrow;
    }
  }

  /// Build unified narrative from multiple documents
  Future<String> _buildUnifiedNarrative({
    required ContentAnalysisResult analysis,
    required List<String> documents,
    required List<String> documentNames,
  }) async {
    // Prepare analysis summary
    final themesSummary = analysis.themes.map((t) => '''
Theme: ${t.name}
Description: ${t.description}
Key Points: ${t.keyPoints.join('; ')}
Documents: ${t.documentIndexes.map((i) => documentNames[i]).join(', ')}
''').join('\n\n');

    final connectionsSummary = analysis.connections.map((c) {
      final source = analysis.themes.firstWhere((t) => t.id == c.sourceThemeId,
          orElse: () => analysis.themes.first);
      final target = analysis.themes.firstWhere((t) => t.id == c.targetThemeId,
          orElse: () => analysis.themes.first);
      return '${source.name} ${c.type} ${target.name}: ${c.description}';
    }).join('\n');

    final controversiesSummary = analysis.controversies.map((c) => '''
Controversy: ${c.topic}
Viewpoint 1: ${c.viewpoint1.description}
Viewpoint 2: ${c.viewpoint2.description}
''').join('\n\n');

    final prompt =
        '''You are synthesizing multiple documents into a unified understanding.

THEMES ACROSS ALL DOCUMENTS:
$themesSummary

CONNECTIONS BETWEEN THEMES:
$connectionsSummary

CONTROVERSIES AND DEBATES:
$controversiesSummary

TASK:
Create a unified narrative that:
1. Synthesizes information across all documents
2. Shows how concepts connect and build on each other
3. Acknowledges where documents agree or disagree
4. Maintains intellectual honesty about conflicts
5. Attributes ideas to specific sources
6. Creates a coherent story that spans all documents

The narrative should be 500-1000 words and serve as the foundation for an engaging podcast discussion.

IMPORTANT:
- Don't just summarize each document separately
- Find the through-lines and connections
- Highlight insights that emerge from comparing documents
- Note gaps or areas needing more exploration

Write a comprehensive synthesis:''';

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
    return response.text ?? '';
  }

  /// Resolve contradictions between documents
  Future<List<ResolvedContradiction>> _resolveContradictions(
    List<Controversy> controversies,
    List<String> documents,
    List<String> documentNames,
  ) async {
    final resolved = <ResolvedContradiction>[];

    for (final controversy in controversies) {
      final prompt =
          '''Analyze this controversy and provide a nuanced resolution.

CONTROVERSY: ${controversy.topic}

VIEWPOINT 1 (from ${controversy.viewpoint1.documentIndexes.map((i) => documentNames[i]).join(', ')}):
${controversy.viewpoint1.description}
Evidence: ${controversy.viewpoint1.evidence.join('; ')}

VIEWPOINT 2 (from ${controversy.viewpoint2.documentIndexes.map((i) => documentNames[i]).join(', ')}):
${controversy.viewpoint2.description}
Evidence: ${controversy.viewpoint2.evidence.join('; ')}

TASK:
Provide a resolution that:
1. Acknowledges both perspectives
2. Identifies common ground
3. Explains differences in context or assumptions
4. Suggests how both views might be partially correct
5. Provides guidance for podcast discussion

FORMAT AS JSON:
{
  "resolution": "The nuanced resolution",
  "commonGround": "Where they agree",
  "keyDifferences": "Why they differ",
  "discussionApproach": "How to present this in podcast",
  "conclusion": "balanced|favor_viewpoint1|favor_viewpoint2|unresolved"
}

Return ONLY valid JSON.''';

      try {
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

        resolved.add(ResolvedContradiction(
          controversy: controversy,
          resolution: data['resolution'] as String? ?? '',
          commonGround: data['commonGround'] as String? ?? '',
          keyDifferences: data['keyDifferences'] as String? ?? '',
          discussionApproach: data['discussionApproach'] as String? ?? '',
          conclusion: data['conclusion'] as String? ?? 'unresolved',
        ));
      } catch (e) {
        print('⚠️ Failed to resolve controversy: ${controversy.topic}');
      }
    }

    return resolved;
  }

  /// Create source attribution map
  SourceAttribution _createSourceAttribution({
    required ContentAnalysisResult analysis,
    required List<String> documents,
    required List<String> documentNames,
  }) {
    final themeToSources = <String, List<String>>{};
    final argumentToSources = <String, List<String>>{};

    // Map themes to sources
    for (final theme in analysis.themes) {
      themeToSources[theme.name] =
          theme.documentIndexes.map((i) => documentNames[i]).toList();
    }

    // Map arguments to sources
    for (final argument in analysis.arguments) {
      argumentToSources[argument.claim] = [
        documentNames[argument.documentIndex]
      ];
    }

    return SourceAttribution(
      themeToSources: themeToSources,
      argumentToSources: argumentToSources,
      documentNames: documentNames,
    );
  }

  /// Clean JSON response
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

/// Synthesis result containing all synthesized information
class SynthesisResult {
  final String unifiedNarrative;
  final List<ResolvedContradiction> resolvedContradictions;
  final SourceAttribution sourceAttribution;
  final ContentAnalysisResult analysis;

  SynthesisResult({
    required this.unifiedNarrative,
    required this.resolvedContradictions,
    required this.sourceAttribution,
    required this.analysis,
  });
}

/// Resolved contradiction model
class ResolvedContradiction {
  final Controversy controversy;
  final String resolution;
  final String commonGround;
  final String keyDifferences;
  final String discussionApproach;
  final String conclusion;

  ResolvedContradiction({
    required this.controversy,
    required this.resolution,
    required this.commonGround,
    required this.keyDifferences,
    required this.discussionApproach,
    required this.conclusion,
  });
}

/// Source attribution for podcast citations
class SourceAttribution {
  final Map<String, List<String>> themeToSources;
  final Map<String, List<String>> argumentToSources;
  final List<String> documentNames;

  SourceAttribution({
    required this.themeToSources,
    required this.argumentToSources,
    required this.documentNames,
  });

  /// Get attribution text for a theme
  String getThemeAttribution(String themeName) {
    final sources = themeToSources[themeName];
    if (sources == null || sources.isEmpty) return '';
    if (sources.length == 1) return 'according to ${sources[0]}';
    if (sources.length == 2) {
      return 'according to ${sources[0]} and ${sources[1]}';
    }
    return 'according to ${sources.sublist(0, sources.length - 1).join(', ')}, and ${sources.last}';
  }
}
