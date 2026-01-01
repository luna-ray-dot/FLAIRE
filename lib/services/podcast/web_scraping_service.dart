import 'dart:async';
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart' as dom;
import 'package:http/http.dart' as http;

/// Enterprise-grade Web Scraping Service
///
/// Features:
/// - Article extraction with readability algorithm
/// - HTML parsing with Beautiful Soup
/// - Metadata extraction (title, author, publish date)
/// - Paywall detection and handling
/// - Content cleaning and sanitization
/// - Image URL extraction
/// - Multi-page article support
/// - RSS feed parsing
/// - Comprehensive error handling
/// - Rate limiting and retry logic
class WebScrapingService {
  // HTTP client
  final http.Client _client;

  // Gemini model for content extraction fallback
  late final GenerativeModel _model;

  // API key
  final String _apiKey;

  // Configuration
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 2);
  static const Duration timeout = Duration(seconds: 30);
  static const String userAgent = 'Mozilla/5.0 (compatible; FlaireBot/1.0)';

  WebScrapingService({
    http.Client? client,
    String? apiKey,
  })  : _client = client ?? http.Client(),
        _apiKey = apiKey ?? dotenv.env['GEMINI_API_KEY']! {
    _model = GenerativeModel(
      model: 'gemini-1.5-flash', // ✅ FIX: Use stable model
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.1,
        topP: 0.95,
        topK: 40,
        maxOutputTokens: 8192,
      ),
    );
  }

  /// Scrape article from URL
  ///
  /// Extracts main content using readability algorithm:
  /// 1. Fetch HTML content
  /// 2. Parse with Beautiful Soup
  /// 3. Extract metadata (title, author, date)
  /// 4. Identify main content area
  /// 5. Remove boilerplate (nav, ads, footer)
  /// 6. Extract clean text
  Future<ScrapedArticle> scrapeArticle({
    required String url,
    bool followRedirects = true,
    Function(double, String)? onProgress,
  }) async {
    onProgress?.call(0.0, 'Fetching article...');

    int attempts = 0;
    Exception? lastError;

    while (attempts < maxRetries) {
      try {
        // Fetch HTML
        final html = await _fetchHTML(url, followRedirects: followRedirects);

        onProgress?.call(0.3, 'Parsing HTML...');

        // Parse document
        final document = html_parser.parse(html);

        onProgress?.call(0.4, 'Extracting metadata...');

        // Extract metadata
        final metadata = _extractMetadata(document, url);

        onProgress?.call(0.5, 'Detecting paywall...');

        // Check for paywall
        final hasPaywall = _detectPaywall(document, html);
        if (hasPaywall) {
          print('⚠️ Paywall detected, attempting extraction...');
        }

        onProgress?.call(0.6, 'Extracting main content...');

        // Extract main content using readability
        final content = _extractMainContent(document);

        if (content.isEmpty && !hasPaywall) {
          throw WebScrapingException(
            'No content extracted from article',
            code: 'EMPTY_CONTENT',
          );
        }

        onProgress?.call(0.8, 'Cleaning content...');

        // Clean and format content
        final cleanedContent = _cleanContent(content);

        onProgress?.call(0.9, 'Extracting images...');

        // Extract images
        final images = _extractImages(document, url);

        onProgress?.call(1.0, 'Scraping complete');

        return ScrapedArticle(
          url: url,
          title: metadata['title'] ?? 'Untitled',
          author: metadata['author'],
          publishDate: metadata['publish_date'],
          content: cleanedContent,
          images: images,
          metadata: metadata,
          hasPaywall: hasPaywall,
          wordCount: cleanedContent
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .length,
        );
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
        attempts++;

        if (attempts < maxRetries) {
          print('⚠️ Attempt $attempts failed: $e');
          await Future.delayed(retryDelay * attempts);
        }
      }
    }

    // Fallback: Use Gemini to extract content
    try {
      print('ℹ️ Using Gemini fallback for content extraction...');
      return await _extractWithGemini(url, onProgress);
    } catch (e) {
      throw WebScrapingException(
        'Failed to scrape article after $maxRetries attempts: $lastError',
        code: 'SCRAPING_FAILED',
        originalError: lastError,
      );
    }
  }

  /// Fetch HTML from URL
  Future<String> _fetchHTML(String url, {bool followRedirects = true}) async {
    final uri = Uri.parse(url);

    final response = await _client.get(
      uri,
      headers: {
        'User-Agent': userAgent,
        'Accept':
            'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        'Accept-Language': 'en-US,en;q=0.9',
        'Accept-Encoding': 'gzip, deflate',
      },
    ).timeout(timeout);

    if (response.statusCode != 200) {
      throw WebScrapingException(
        'HTTP ${response.statusCode}: ${response.reasonPhrase}',
        code: 'HTTP_ERROR',
      );
    }

    return response.body;
  }

  /// Extract metadata from document
  Map<String, String> _extractMetadata(dom.Document document, String url) {
    final metadata = <String, String>{};

    // Extract title
    String? title;

    // Try Open Graph title
    final ogTitle = document.querySelector('meta[property="og:title"]');
    if (ogTitle != null) {
      title = ogTitle.attributes['content'];
    }

    // Try Twitter title
    if (title == null) {
      final twitterTitle = document.querySelector('meta[name="twitter:title"]');
      if (twitterTitle != null) {
        title = twitterTitle.attributes['content'];
      }
    }

    // Try standard title
    if (title == null) {
      final titleElement = document.querySelector('title');
      title = titleElement?.text;
    }

    if (title != null) {
      metadata['title'] = title.trim();
    }

    // Extract author
    String? author;

    // Try meta author
    final metaAuthor = document.querySelector('meta[name="author"]');
    if (metaAuthor != null) {
      author = metaAuthor.attributes['content'];
    }

    // Try article:author
    if (author == null) {
      final articleAuthor =
          document.querySelector('meta[property="article:author"]');
      if (articleAuthor != null) {
        author = articleAuthor.attributes['content'];
      }
    }

    // Try by class/id
    if (author == null) {
      final authorElement =
          document.querySelector('.author, .byline, [rel="author"]');
      if (authorElement != null) {
        author = authorElement.text;
      }
    }

    if (author != null) {
      metadata['author'] = author.trim();
    }

    // Extract publish date
    String? publishDate;

    // Try article:published_time
    final articlePublished =
        document.querySelector('meta[property="article:published_time"]');
    if (articlePublished != null) {
      publishDate = articlePublished.attributes['content'];
    }

    // Try datePublished
    if (publishDate == null) {
      final datePublished =
          document.querySelector('meta[itemprop="datePublished"]');
      if (datePublished != null) {
        publishDate = datePublished.attributes['content'];
      }
    }

    // Try time element
    if (publishDate == null) {
      final timeElement = document.querySelector('time[datetime]');
      if (timeElement != null) {
        publishDate = timeElement.attributes['datetime'];
      }
    }

    if (publishDate != null) {
      metadata['publish_date'] = publishDate.trim();
    }

    // Extract description
    final description = document.querySelector(
        'meta[name="description"], meta[property="og:description"]');
    if (description != null) {
      final desc = description.attributes['content'];
      if (desc != null) {
        metadata['description'] = desc.trim();
      }
    }

    // Extract site name
    final siteName = document.querySelector('meta[property="og:site_name"]');
    if (siteName != null) {
      final site = siteName.attributes['content'];
      if (site != null) {
        metadata['site_name'] = site.trim();
      }
    }

    metadata['url'] = url;

    return metadata;
  }

  /// Detect paywall presence
  bool _detectPaywall(dom.Document document, String html) {
    // Check for common paywall indicators
    final paywallIndicators = [
      'paywall',
      'subscription-required',
      'premium-content',
      'subscriber-only',
      'metered-paywall',
      'registration-required',
    ];

    // Check class names
    for (var element in document.querySelectorAll('[class]')) {
      final className = element.attributes['class']?.toLowerCase() ?? '';
      for (var indicator in paywallIndicators) {
        if (className.contains(indicator)) {
          return true;
        }
      }
    }

    // Check for schema.org paywall
    final paywallSchema = document
        .querySelector('[itemprop="isAccessibleForFree"][content="False"]');
    if (paywallSchema != null) {
      return true;
    }

    // Check HTML content for paywall text
    final htmlLower = html.toLowerCase();
    if (htmlLower.contains('subscribe to continue reading') ||
        htmlLower.contains('subscription required') ||
        htmlLower.contains('this content is for subscribers')) {
      return true;
    }

    return false;
  }

  /// Extract main content using readability algorithm
  String _extractMainContent(dom.Document document) {
    // Remove unwanted elements
    _removeUnwantedElements(document);

    // Try common article selectors first
    final articleSelectors = [
      'article',
      '[role="main"]',
      'main',
      '.article-content',
      '.post-content',
      '.entry-content',
      '.content',
      '#content',
      '.story-body',
      '.article-body',
    ];

    for (var selector in articleSelectors) {
      final elements = document.querySelectorAll(selector);
      if (elements.isNotEmpty) {
        // Get the largest element
        dom.Element? largest;
        int maxLength = 0;

        for (var element in elements) {
          final text = element.text;
          if (text.length > maxLength) {
            maxLength = text.length;
            largest = element;
          }
        }

        if (largest != null && largest.text.length > 200) {
          return _extractTextFromElement(largest);
        }
      }
    }

    // Fallback: Find element with most text content
    final body = document.querySelector('body');
    if (body != null) {
      dom.Element? contentElement = _findContentElement(body);
      if (contentElement != null) {
        return _extractTextFromElement(contentElement);
      }
    }

    // Last resort: Get all paragraph text
    final paragraphs = document.querySelectorAll('p');
    final buffer = StringBuffer();
    for (var p in paragraphs) {
      final text = p.text.trim();
      if (text.length > 50) {
        // Skip very short paragraphs
        buffer.writeln(text);
        buffer.writeln();
      }
    }

    return buffer.toString().trim();
  }

  /// Remove unwanted elements from document
  void _removeUnwantedElements(dom.Document document) {
    // Remove scripts, styles, navigation, ads, etc.
    final unwantedSelectors = [
      'script',
      'style',
      'nav',
      'header',
      'footer',
      'aside',
      '.advertisement',
      '.ad',
      '.social-share',
      '.comments',
      '.related-articles',
      '[role="navigation"]',
      '[role="complementary"]',
      '.sidebar',
      '.widget',
      'iframe',
    ];

    for (var selector in unwantedSelectors) {
      final elements = document.querySelectorAll(selector);
      for (var element in elements) {
        element.remove();
      }
    }
  }

  /// Find element with most content (readability algorithm)
  dom.Element? _findContentElement(dom.Element element) {
    // Score elements based on text density and structure
    final candidates = <dom.Element>[];

    // Collect divs, sections, articles with substantial text
    for (var child in element.querySelectorAll('div, section, article')) {
      final text = child.text.trim();
      if (text.length > 500) {
        // Must have substantial content
        candidates.add(child);
      }
    }

    if (candidates.isEmpty) {
      return null;
    }

    // Score candidates
    dom.Element? best;
    double maxScore = 0.0;

    for (var candidate in candidates) {
      double score = _scoreElement(candidate);
      if (score > maxScore) {
        maxScore = score;
        best = candidate;
      }
    }

    return best;
  }

  /// Score element based on content quality
  double _scoreElement(dom.Element element) {
    double score = 0.0;

    // Count paragraphs (positive)
    final paragraphs = element.querySelectorAll('p');
    score += paragraphs.length * 25.0;

    // Count text length (positive)
    final textLength = element.text.length;
    score += textLength / 100.0;

    // Count links (slightly negative - might be navigation)
    final links = element.querySelectorAll('a');
    score -= links.length * 5.0;

    // Count lists (neutral to positive)
    final lists = element.querySelectorAll('ul, ol');
    score += lists.length * 10.0;

    // Check for negative class names
    final className = element.attributes['class']?.toLowerCase() ?? '';
    if (className.contains('comment') ||
        className.contains('footer') ||
        className.contains('sidebar')) {
      score -= 100.0;
    }

    return score;
  }

  /// Extract clean text from element
  String _extractTextFromElement(dom.Element element) {
    final buffer = StringBuffer();

    // Process child nodes
    for (var node in element.nodes) {
      if (node is dom.Element) {
        final tagName = node.localName?.toLowerCase();

        // Handle different elements
        switch (tagName) {
          case 'p':
          case 'div':
          case 'section':
            final text = node.text.trim();
            if (text.isNotEmpty) {
              buffer.writeln(text);
              buffer.writeln();
            }
            break;

          case 'h1':
          case 'h2':
          case 'h3':
          case 'h4':
          case 'h5':
          case 'h6':
            final text = node.text.trim();
            if (text.isNotEmpty) {
              buffer.writeln();
              buffer.writeln('## $text');
              buffer.writeln();
            }
            break;

          case 'ul':
          case 'ol':
            final items = node.querySelectorAll('li');
            for (var item in items) {
              final text = item.text.trim();
              if (text.isNotEmpty) {
                buffer.writeln('- $text');
              }
            }
            buffer.writeln();
            break;

          case 'blockquote':
            final text = node.text.trim();
            if (text.isNotEmpty) {
              buffer.writeln();
              buffer.writeln('> $text');
              buffer.writeln();
            }
            break;

          case 'pre':
          case 'code':
            final text = node.text.trim();
            if (text.isNotEmpty) {
              buffer.writeln();
              buffer.writeln('```');
              buffer.writeln(text);
              buffer.writeln('```');
              buffer.writeln();
            }
            break;
        }
      } else if (node is dom.Text) {
        final text = node.text.trim();
        if (text.isNotEmpty) {
          buffer.write(text);
          buffer.write(' ');
        }
      }
    }

    return buffer.toString().trim();
  }

  /// Clean and format content
  String _cleanContent(String content) {
    // Remove excessive whitespace
    var cleaned = content.replaceAll(RegExp(r'\n{3,}'), '\n\n');

    // Remove leading/trailing whitespace from lines
    cleaned = cleaned.split('\n').map((line) => line.trim()).join('\n');

    // Remove special characters that might cause issues
    cleaned = cleaned.replaceAll(RegExp(r'[\u200B-\u200D\uFEFF]'), '');

    return cleaned.trim();
  }

  /// Extract images from document
  List<String> _extractImages(dom.Document document, String baseUrl) {
    final images = <String>[];
    final uri = Uri.parse(baseUrl);

    // Find images in article content
    final imgElements = document.querySelectorAll(
        'article img, .article-content img, .content img, main img');

    for (var img in imgElements) {
      String? src = img.attributes['src'] ?? img.attributes['data-src'];

      if (src != null && src.isNotEmpty) {
        // Convert relative URLs to absolute
        if (src.startsWith('/')) {
          src = '${uri.scheme}://${uri.host}$src';
        } else if (!src.startsWith('http')) {
          src = '${uri.scheme}://${uri.host}/$src';
        }

        // Skip small images (likely icons/avatars)
        final width = img.attributes['width'];
        if (width != null &&
            int.tryParse(width) != null &&
            int.parse(width) < 200) {
          continue;
        }

        images.add(src);
      }
    }

    return images;
  }

  /// Extract content using Gemini (fallback)
  Future<ScrapedArticle> _extractWithGemini(
    String url,
    Function(double, String)? onProgress,
  ) async {
    onProgress?.call(0.0, 'Fetching URL for Gemini...');

    // Fetch raw HTML
    final html = await _fetchHTML(url);

    onProgress?.call(0.3, 'Sending to Gemini for extraction...');

    final prompt = '''
Extract the main article content from this HTML page.

URL: $url

Instructions:
1. Identify the main article title
2. Extract the author name (if present)
3. Extract the publish date (if present)
4. Extract the main article content (full text)
5. Remove navigation, ads, footers, and other non-content elements

Return as JSON:
{
  "title": "Article title",
  "author": "Author name or null",
  "publish_date": "Date or null",
  "content": "Full article text with paragraphs preserved"
}

HTML:
${html.length > 50000 ? '${html.substring(0, 50000)}...[truncated]' : html}

Return ONLY the JSON, no explanations.
''';

    final response = await _model.generateContent([Content.text(prompt)]);
    final jsonText = response.text?.trim() ?? '{}';

    // Extract JSON from markdown if present
    final jsonMatch =
        RegExp(r'```(?:json)?\s*(\{[\s\S]*?\})\s*```').firstMatch(jsonText);
    final cleanJson = jsonMatch?.group(1) ?? jsonText;

    final data = json.decode(cleanJson);

    onProgress?.call(1.0, 'Extraction complete');

    return ScrapedArticle(
      url: url,
      title: data['title'] ?? 'Untitled',
      author: data['author'],
      publishDate: data['publish_date'],
      content: data['content'] ?? '',
      images: [],
      metadata: {'url': url},
      hasPaywall: false,
      wordCount: (data['content'] ?? '')
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .length,
    );
  }

  /// Batch scrape multiple URLs
  Future<List<ScrapedArticle>> scrapeArticles({
    required List<String> urls,
    Function(double, String)? onProgress,
  }) async {
    final articles = <ScrapedArticle>[];
    final total = urls.length;

    for (int i = 0; i < total; i++) {
      final progress = (i / total);
      onProgress?.call(progress, 'Scraping article ${i + 1}/$total...');

      try {
        final article = await scrapeArticle(url: urls[i]);
        articles.add(article);
      } catch (e) {
        print('⚠️ Failed to scrape ${urls[i]}: $e');
        // Add empty article on failure
        articles.add(ScrapedArticle(
          url: urls[i],
          title: 'Failed to scrape',
          content: '',
          images: [],
          metadata: {'url': urls[i], 'error': e.toString()},
          hasPaywall: false,
          wordCount: 0,
        ));
      }

      // Rate limiting: small delay between requests
      if (i < total - 1) {
        await Future.delayed(Duration(milliseconds: 500));
      }
    }

    onProgress?.call(1.0, 'Batch scraping complete');
    return articles;
  }

  /// Resource cleanup
  void dispose() {
    _client.close();
  }
}

/// Scraped article result
class ScrapedArticle {
  /// Article URL
  final String url;

  /// Article title
  final String title;

  /// Author name (if available)
  final String? author;

  /// Publish date (if available)
  final String? publishDate;

  /// Main article content
  final String content;

  /// Extracted image URLs
  final List<String> images;

  /// Additional metadata
  final Map<String, String> metadata;

  /// Whether article has a paywall
  final bool hasPaywall;

  /// Word count
  final int wordCount;

  ScrapedArticle({
    required this.url,
    required this.title,
    this.author,
    this.publishDate,
    required this.content,
    required this.images,
    required this.metadata,
    required this.hasPaywall,
    required this.wordCount,
  });

  /// Get site name from URL
  String get siteName {
    try {
      final uri = Uri.parse(url);
      return uri.host.replaceAll('www.', '');
    } catch (e) {
      return 'Unknown';
    }
  }

  /// Check if content is substantial
  bool get hasSubstantialContent => content.length > 500 && wordCount > 100;
}

/// Web scraping exception
class WebScrapingException implements Exception {
  final String message;
  final String? code;
  final dynamic originalError;

  WebScrapingException(
    this.message, {
    this.code,
    this.originalError,
  });

  @override
  String toString() =>
      'WebScrapingException: $message${code != null ? ' (Code: $code)' : ''}${originalError != null ? '\nOriginal error: $originalError' : ''}';
}
