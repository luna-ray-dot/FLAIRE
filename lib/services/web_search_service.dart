import 'package:dio/dio.dart';
import '../utils/logger.dart';

class WebSearchService {
  static final WebSearchService _instance = WebSearchService._internal();
  factory WebSearchService() => _instance;
  WebSearchService._internal();

  final Dio _dio = Dio();

  // Using DuckDuckGo Instant Answer API (free, no API key required)
  static const String _duckDuckGoAPI = 'https://api.duckduckgo.com/';

  // Optional: Brave Search API (requires key but has free tier)
  // Uncomment if you want to use Brave Search instead
  // static const String _braveSearchAPI = 'https://api.search.brave.com/res/v1/web/search';

  Future<WebSearchResult> search(String query) async {
    try {
      Logger.info('Searching web for: $query');

      // DuckDuckGo Instant Answer
      final response = await _dio.get(
        _duckDuckGoAPI,
        queryParameters: {
          'q': query,
          'format': 'json',
          'no_html': '1',
          'skip_disambig': '1',
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data as Map<String, dynamic>;

        String? abstractText = data['AbstractText'];
        String? answer = data['Answer'];
        final relatedTopics = data['RelatedTopics'] as List<dynamic>? ?? [];

        // Build comprehensive answer
        final buffer = StringBuffer();

        if (answer != null && answer.isNotEmpty) {
          buffer.writeln('**Answer:** $answer\n');
        }

        if (abstractText != null && abstractText.isNotEmpty) {
          buffer.writeln(abstractText);
          buffer.writeln();
        }

        if (relatedTopics.isNotEmpty) {
          buffer.writeln('\n**Related Information:**');
          for (var i = 0; i < relatedTopics.length.clamp(0, 5); i++) {
            final topic = relatedTopics[i];
            if (topic is Map && topic['Text'] != null) {
              buffer.writeln('• ${topic['Text']}');
            }
          }
        }

        final result = buffer.toString().trim();

        return WebSearchResult(
          query: query,
          answer:
              result.isNotEmpty ? result : 'No results found for your query.',
          source: 'DuckDuckGo',
          url: data['AbstractURL'] as String?,
        );
      }

      return WebSearchResult(
        query: query,
        answer:
            'Unable to fetch search results. Please check your internet connection.',
        source: 'Error',
      );
    } catch (e) {
      Logger.error('Error searching web: $e');
      return WebSearchResult(
        query: query,
        answer: 'Search failed: ${e.toString()}',
        source: 'Error',
      );
    }
  }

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

  Future<List<WebSearchResult>> searchNews(String query) async {
    try {
      // Search for recent news about the query
      final response = await _dio.get(
        _duckDuckGoAPI,
        queryParameters: {
          'q': '$query news',
          'format': 'json',
        },
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final relatedTopics = data['RelatedTopics'] as List<dynamic>? ?? [];

        return relatedTopics
            .where((topic) => topic is Map && topic['Text'] != null)
            .take(5)
            .map((topic) {
          final topicMap = topic as Map<String, dynamic>;
          return WebSearchResult(
            query: query,
            answer: topicMap['Text'] as String,
            source: 'DuckDuckGo News',
            url: topicMap['FirstURL'] as String?,
          );
        }).toList();
      }

      return [];
    } catch (e) {
      Logger.error('Error searching news: $e');
      return [];
    }
  }
}

class WebSearchResult {
  final String query;
  final String answer;
  final String source;
  final String? url;
  final DateTime timestamp;

  WebSearchResult({
    required this.query,
    required this.answer,
    required this.source,
    this.url,
  }) : timestamp = DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'query': query,
      'answer': answer,
      'source': source,
      'url': url,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
