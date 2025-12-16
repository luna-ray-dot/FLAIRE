import 'package:dio/dio.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';

class WebSearchService {
  static final WebSearchService _instance = WebSearchService._internal();
  factory WebSearchService() => _instance;
  WebSearchService._internal();

  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 45),
    receiveTimeout: const Duration(seconds: 90),
  ));

  /// Alias for search() - for backward compatibility
  Future<WebSearchResult> searchWithGemini(String query) async {
    return search(query);
  }

  /// Primary search method.
  /// 1. Tries Gemini 1.5 Pro with Google Search Tool for grounded, real-time results.
  /// 2. Falls back to DuckDuckGo for basic search if Gemini fails.
  Future<WebSearchResult> search(String query) async {
    // First, attempt to use the superior Gemini with Google Search grounding.
    try {
      Logger.info(
          '🔍 Attempting search with Gemini 1.5 Pro + Google Search...');
      final geminiResult = await _searchWithGroundedGemini(query);
      Logger.info('✅ Gemini search successful.');
      return geminiResult;
    } catch (e) {
      Logger.error('❌ Gemini search failed: $e. Falling back to DuckDuckGo.');
      // If Gemini fails for any reason (API key, configuration, network), fall back.
      return _searchWithDuckDuckGo(query);
    }
  }

  /// Uses Gemini 1.5 Pro with the Google Search tool for accurate, up-to-date answers.
  Future<WebSearchResult> _searchWithGroundedGemini(String query) async {
    final apiKey = EnvironmentConfig.geminiApiKey;
    if (apiKey.isEmpty || apiKey == 'YOUR_GEMINI_API_KEY_HERE') {
      throw Exception('Gemini API key is not configured.');
    }

    final url =
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-pro-latest:generateContent';

    final requestBody = {
      'contents': [
        {
          'parts': [
            {'text': query}
          ]
        }
      ],
      'tools': [
        {
          'google_search': {'type': 'google_search'}
        }
      ],
      'generationConfig': {
        'temperature': 0.2, // Lower temp for more factual, grounded answers
      }
    };

    final response = await _dio.post(
      url,
      queryParameters: {'key': apiKey},
      data: requestBody,
      options: Options(headers: {'Content-Type': 'application/json'}),
    );

    if (response.statusCode != 200) {
      throw Exception(
          'Gemini API error: ${response.statusCode} ${response.data}');
    }

    final data = response.data as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;

    if (candidates == null || candidates.isEmpty) {
      throw Exception('No response candidates from Gemini.');
    }

    final content = candidates.first['content'];
    final parts = content['parts'] as List<dynamic>;
    final textPart =
        parts.firstWhere((part) => part['text'] != null, orElse: () => null);

    if (textPart == null) {
      throw Exception('No text part in Gemini response.');
    }

    final answerText = textPart['text'] as String;

    // Find the tool call part to extract sources
    final toolCallPart = parts.firstWhere((part) => part['tool_code'] != null,
        orElse: () => null);
    List<SearchSource> sources = [];
    if (toolCallPart != null) {
      // This is a simplified representation; actual source extraction might be more complex
      // depending on the exact API response structure for tool calls.
      // For now, we indicate that the source is Google Search.
    }

    return WebSearchResult(
      query: query,
      answer: answerText,
      source: 'Google Search (via Gemini 1.5 Pro)',
      sources: sources.isNotEmpty ? sources : null,
      url: sources.isNotEmpty ? sources.first.url : null,
    );
  }

  /// Fallback search method using DuckDuckGo Instant Answer API.
  Future<WebSearchResult> _searchWithDuckDuckGo(String query) async {
    const duckDuckGoAPI = 'https://api.duckduckgo.com/';
    try {
      Logger.info('🦆 Searching with DuckDuckGo for: $query');

      final response = await _dio.get(
        duckDuckGoAPI,
        queryParameters: {
          'q': query,
          'format': 'json',
          'no_html': '1',
          'skip_disambig': '1',
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;
        final abstractText = data['AbstractText'] as String? ?? '';
        final answer = data['Answer'] as String? ?? '';

        String resultText = answer.isNotEmpty ? answer : abstractText;
        if (resultText.isEmpty) {
          resultText = 'No specific result found on DuckDuckGo.';
        }

        return WebSearchResult(
          query: query,
          answer: resultText,
          source: 'DuckDuckGo',
          url: data['AbstractURL'] as String?,
        );
      }
      throw Exception('DuckDuckGo API error: ${response.statusCode}');
    } catch (e) {
      Logger.error('❌ DuckDuckGo search error: $e');
      return WebSearchResult(
        query: query,
        answer: 'Search failed. Please check your connection.',
        source: 'Error',
      );
    }
  }

  /// Gets page content from a URL (simplified HTML extraction)
  Future<String> getPageContent(String url) async {
    try {
      final response = await _dio.get(url);
      if (response.statusCode == 200) {
        String content = response.data.toString();

        // Remove script and style tags with their content
        content = content.replaceAll(
            RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false),
            '');
        content = content.replaceAll(
            RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false), '');

        // Remove HTML comments
        content = content.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');

        // Remove all HTML tags
        content = content.replaceAll(RegExp(r'<[^>]*>'), ' ');

        // Decode common HTML entities
        content = content
            .replaceAll('&nbsp;', ' ')
            .replaceAll('&amp;', '&')
            .replaceAll('&lt;', '<')
            .replaceAll('&gt;', '>')
            .replaceAll('&quot;', '"')
            .replaceAll('&#39;', "'")
            .replaceAll('&apos;', "'");

        // Normalize whitespace
        content = content.replaceAll(RegExp(r'\s+'), ' ').trim();

        return content.substring(0, content.length.clamp(0, 1000));
      }
      return 'Failed to fetch page content';
    } catch (e) {
      Logger.error('Error fetching page: $e');
      return 'Error: ${e.toString()}';
    }
  }
}

/// Search result with source information
class SearchSource {
  final String? title;
  final String? url;
  final String? snippet;

  SearchSource({
    this.title,
    this.url,
    this.snippet,
  });
}

class WebSearchResult {
  final String query;
  final String answer;
  final String source;
  final String? url;
  final List<SearchSource>? sources;
  final DateTime timestamp;

  WebSearchResult({
    required this.query,
    required this.answer,
    required this.source,
    this.url,
    this.sources,
  }) : timestamp = DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'query': query,
      'answer': answer,
      'source': source,
      'url': url,
      'timestamp': timestamp.toIso8601String(),
      'sources': sources
          ?.map((s) => {
                'title': s.title,
                'url': s.url,
                'snippet': s.snippet,
              })
          .toList(),
    };
  }
}
