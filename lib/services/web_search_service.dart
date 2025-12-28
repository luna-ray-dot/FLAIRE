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
    // Many search/page endpoints block unknown clients; this helps avoid 403s.
    headers: {
      'User-Agent':
          'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120 Safari/537.36',
      'Accept-Language': 'en-US,en;q=0.9',
      'Accept':
          'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    },
  ));

  // Lightweight in-memory cache to reduce repeated fetches.
  // Not persisted, but good enough for a single session.
  final Map<String, _CacheEntry> _pageCache = {};
  final Duration _pageCacheTtl = const Duration(minutes: 15);
  final int _maxPageChars = 20000; // cap extracted readable text
  final int _maxSnippetChars = 280;

  /// Alias for search() - for backward compatibility
  Future<WebSearchResult> searchWithGemini(String query) async {
    return search(query);
  }

  /// Primary search method.
  /// 1. Tries Gemini 1.5 Pro with Google Search Tool for grounded, real-time results.
  /// 2. Falls back to DuckDuckGo HTML SERP parsing (richer than Instant Answer)
  ///    for production-like results with multiple sources.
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
      return _searchWithDuckDuckGoSerp(query);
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
  /// Production-style DuckDuckGo fallback: fetch HTML SERP and extract multiple results.
  /// This returns structured sources suitable for clickable citations.
  Future<WebSearchResult> _searchWithDuckDuckGoSerp(String query,
      {int maxResults = 8}) async {
    try {
      Logger.info('🦆 Searching with DuckDuckGo SERP for: $query');

      // DuckDuckGo HTML endpoint (no JS required)
      final response = await _dio.get(
        'https://duckduckgo.com/html/',
        queryParameters: {
          'q': query,
          'kl': 'us-en',
        },
        options: Options(
          responseType: ResponseType.plain,
          followRedirects: true,
          validateStatus: (code) => code != null && code >= 200 && code < 400,
        ),
      );

      final html = response.data?.toString() ?? '';
      if (html.isEmpty) {
        throw Exception('DuckDuckGo returned empty SERP');
      }

      final sources = _parseDuckDuckGoHtmlResults(html)
          .take(maxResults)
          .map((s) =>
              SearchSource(title: s.title, url: s.url, snippet: s.snippet))
          .toList();

      if (sources.isEmpty) {
        // Fall back to instant answer if the SERP parser fails.
        final instant = await _searchWithDuckDuckGoInstant(query);
        return instant;
      }

      return WebSearchResult(
        query: query,
        answer:
            'Found ${sources.length} results. Use “browse <url>” to fetch a page, or ask a question to get a cited answer.',
        source: 'DuckDuckGo',
        url: sources.first.url,
        sources: sources,
      );
    } catch (e) {
      Logger.error('❌ DuckDuckGo SERP search error: $e');
      return _searchWithDuckDuckGoInstant(query);
    }
  }

  /// Backup fallback using DuckDuckGo Instant Answer API.
  Future<WebSearchResult> _searchWithDuckDuckGoInstant(String query) async {
    const duckDuckGoAPI = 'https://api.duckduckgo.com/';
    try {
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
          source: 'DuckDuckGo (Instant Answer)',
          url: data['AbstractURL'] as String?,
        );
      }
      throw Exception('DuckDuckGo API error: ${response.statusCode}');
    } catch (e) {
      Logger.error('❌ DuckDuckGo instant search error: $e');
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
      // Cache
      final cached = _pageCache[url];
      if (cached != null &&
          DateTime.now().difference(cached.at) < _pageCacheTtl) {
        return cached.content;
      }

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

        // Basic readability heuristics: keep only moderately long text blocks
        content = _truncateForModel(content, _maxPageChars);

        _pageCache[url] = _CacheEntry(content: content, at: DateTime.now());
        return content;
      }
      return 'Failed to fetch page content';
    } catch (e) {
      Logger.error('Error fetching page: $e');
      return 'Error: ${e.toString()}';
    }
  }

  /// Convenience: search + fetch top pages + return extracted contexts.
  /// Use this when you want ChatGPT-like “browse then answer with sources”.
  Future<WebBrowseBundle> browseAndExtract(
    String query, {
    int maxSources = 6,
    int maxPagesToFetch = 4,
  }) async {
    final searchResult = await search(query);
    final sources = (searchResult.sources ?? [])
        .where((s) => (s.url ?? '').isNotEmpty)
        .take(maxSources)
        .toList();

    final pages = <WebPageExtract>[];
    for (final src in sources.take(maxPagesToFetch)) {
      final url = src.url;
      if (url == null || url.isEmpty) continue;

      final text = await getPageContent(url);
      pages.add(
        WebPageExtract(
          title: (src.title ?? '').trim(),
          url: url,
          snippet: (src.snippet ?? '').trim(),
          extractedText: text,
        ),
      );
    }

    return WebBrowseBundle(
      query: query,
      sources: sources,
      pages: pages,
      sourceSystem: searchResult.source,
    );
  }

  List<_DuckDuckGoResult> _parseDuckDuckGoHtmlResults(String html) {
    // DuckDuckGo HTML SERP structure:
    // <a class="result__a" href="...">Title</a>
    // <a class="result__url" ...>...</a>
    // <a class="result__snippet">Snippet</a>
    // The href is often a redirect; we prefer extracting the udg= param if present.

    final results = <_DuckDuckGoResult>[];

    final titleAnchor = RegExp(
      r'<a[^>]*class="result__a"[^>]*href="([^"]+)"[^>]*>([\s\S]*?)</a>',
      caseSensitive: false,
    );

    for (final m in titleAnchor.allMatches(html)) {
      final rawHref = _decodeHtmlEntities(m.group(1) ?? '');
      final rawTitleHtml = m.group(2) ?? '';
      final title = _stripHtml(rawTitleHtml).trim();

      final url = _unwrapDuckDuckGoRedirect(rawHref);
      if (url.isEmpty) continue;

      // Find a snippet near the match position (simple window search)
      final nearby = html.substring(
        m.start,
        (m.start + 2500).clamp(0, html.length),
      );
      final snippetMatch = RegExp(
        r'class="result__snippet"[^>]*>([\s\S]*?)</a>',
        caseSensitive: false,
      ).firstMatch(nearby);
      final snippet = snippetMatch != null
          ? _truncateForModel(
              _stripHtml(snippetMatch.group(1) ?? '').trim(), _maxSnippetChars)
          : '';

      results.add(_DuckDuckGoResult(title: title, url: url, snippet: snippet));
    }

    // de-dupe by url
    final seen = <String>{};
    return results.where((r) {
      if (seen.contains(r.url)) return false;
      seen.add(r.url);
      return true;
    }).toList();
  }

  String _unwrapDuckDuckGoRedirect(String href) {
    if (href.isEmpty) return '';

    // Common: https://duckduckgo.com/l/?uddg=<encoded>
    final udg = RegExp(r'[?&]uddg=([^&]+)').firstMatch(href);
    if (udg != null) {
      return Uri.decodeComponent(udg.group(1) ?? '').trim();
    }
    // Alternate: /l/?kh=-1&uddg=...
    if (href.startsWith('/l/?') || href.startsWith('//duckduckgo.com/l/?')) {
      try {
        final full = href.startsWith('http')
            ? href
            : 'https://duckduckgo.com${href.startsWith('//') ? href.substring(1) : href}';
        final uri = Uri.parse(full);
        final u = uri.queryParameters['uddg'];
        if (u != null && u.isNotEmpty) return Uri.decodeComponent(u).trim();
      } catch (_) {}
    }

    // Sometimes the href is already direct
    if (href.startsWith('http')) return href;
    return '';
  }

  String _stripHtml(String input) {
    if (input.isEmpty) return '';
    var s = input;
    s = s.replaceAll(
        RegExp(r'<script[^>]*>[\s\S]*?</script>', caseSensitive: false), '');
    s = s.replaceAll(
        RegExp(r'<style[^>]*>[\s\S]*?</style>', caseSensitive: false), '');
    s = s.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    s = s.replaceAll(RegExp(r'<[^>]*>'), ' ');
    s = _decodeHtmlEntities(s);
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  String _decodeHtmlEntities(String s) {
    return s
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&apos;', "'");
  }

  String _truncateForModel(String text, int maxChars) {
    if (text.length <= maxChars) return text;
    // Cut on a word boundary if possible
    final cut = text.substring(0, maxChars);
    final lastSpace = cut.lastIndexOf(' ');
    if (lastSpace > maxChars * 0.7) {
      return '${cut.substring(0, lastSpace).trim()}…';
    }
    return '${cut.trim()}…';
  }
}

class WebBrowseBundle {
  final String query;
  final String sourceSystem;
  final List<SearchSource> sources;
  final List<WebPageExtract> pages;

  WebBrowseBundle({
    required this.query,
    required this.sourceSystem,
    required this.sources,
    required this.pages,
  });
}

class WebPageExtract {
  final String title;
  final String url;
  final String snippet;
  final String extractedText;

  WebPageExtract({
    required this.title,
    required this.url,
    required this.snippet,
    required this.extractedText,
  });
}

class _CacheEntry {
  final String content;
  final DateTime at;
  _CacheEntry({required this.content, required this.at});
}

class _DuckDuckGoResult {
  final String title;
  final String url;
  final String snippet;
  _DuckDuckGoResult(
      {required this.title, required this.url, required this.snippet});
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
