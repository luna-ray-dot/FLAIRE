import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../utils/logger.dart';
import '../../models/advanced_study_tools.dart';

/// Enterprise-grade citation service with real API integration
class CitationService {
  static const String _crossRefApiUrl = 'https://api.crossref.org/works';
  static const String _openAlexApiUrl = 'https://api.openalex.org/works';
  static const String _semanticScholarApiUrl =
      'https://api.semanticscholar.org/graph/v1/paper/search';

  /// Search for academic papers using CrossRef API
  Future<List<Citation>> searchAcademicPapers({
    required String query,
    int limit = 10,
  }) async {
    try {
      final encodedQuery = Uri.encodeComponent(query);
      final url = '$_crossRefApiUrl?query=$encodedQuery&rows=$limit';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['message']['items'] as List;

        return items.map((item) {
          final authors = (item['author'] as List?)
                  ?.map((a) => '${a['given']} ${a['family']}')
                  .join(', ') ??
              'Unknown Author';

          final title = (item['title'] as List?)?.first ?? 'Untitled';
          final doi = item['DOI'] ?? '';
          final url = doi.isNotEmpty ? 'https://doi.org/$doi' : '';
          final publisher = item['publisher'] ?? '';
          final year = (item['published-print']?['date-parts']?[0]?[0] ??
                  item['created']?['date-parts']?[0]?[0] ??
                  DateTime.now().year)
              .toString();

          return Citation(
            id: 'crossref_${DateTime.now().millisecondsSinceEpoch}_${doi.hashCode}',
            title: title,
            author: authors,
            source: publisher,
            url: url,
            citationStyle: 'APA',
            notes: 'DOI: $doi',
            tags: 'academic, crossref, year:$year',
            createdAt: DateTime.now(),
            lastUpdated: DateTime.now(),
          );
        }).toList();
      }

      Logger.error('CrossRef API error: ${response.statusCode}');
      return [];
    } catch (e) {
      Logger.error('Error searching academic papers: $e');
      return [];
    }
  }

  /// Search using Semantic Scholar API
  Future<List<Citation>> searchSemanticScholar({
    required String query,
    int limit = 10,
  }) async {
    try {
      final encodedQuery = Uri.encodeComponent(query);
      final url =
          '$_semanticScholarApiUrl?query=$encodedQuery&limit=$limit&fields=title,authors,year,abstract,url,venue';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final papers = data['data'] as List;

        return papers.map((paper) {
          final authors =
              (paper['authors'] as List?)?.map((a) => a['name']).join(', ') ??
                  'Unknown Author';

          return Citation(
            id: 'semantic_${DateTime.now().millisecondsSinceEpoch}_${paper['paperId']}',
            title: paper['title'] ?? 'Untitled',
            author: authors,
            source: paper['venue'] ?? 'Semantic Scholar',
            url: paper['url'] ?? '',
            citationStyle: 'APA',
            notes: paper['abstract'] ?? '',
            tags: 'academic, semantic-scholar, year:${paper['year']}',
            createdAt: DateTime.now(),
            lastUpdated: DateTime.now(),
          );
        }).toList();
      }

      return [];
    } catch (e) {
      Logger.error('Error searching Semantic Scholar: $e');
      return [];
    }
  }

  /// Search using OpenAlex API
  Future<List<Citation>> searchOpenAlex({
    required String query,
    int limit = 10,
  }) async {
    try {
      final encodedQuery = Uri.encodeComponent(query);
      final url = '$_openAlexApiUrl?search=$encodedQuery&per-page=$limit';

      final response = await http.get(
        Uri.parse(url),
        headers: {'Accept': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = data['results'] as List;

        return results.map((work) {
          final authors = (work['authorships'] as List?)
                  ?.map((a) => a['author']['display_name'])
                  .join(', ') ??
              'Unknown Author';

          return Citation(
            id: 'openalex_${DateTime.now().millisecondsSinceEpoch}_${work['id'].hashCode}',
            title: work['title'] ?? 'Untitled',
            author: authors,
            source: work['primary_location']?['source']?['display_name'] ??
                'OpenAlex',
            url: work['doi'] ?? work['id'] ?? '',
            citationStyle: 'APA',
            notes: (work['abstract_inverted_index'] != null)
                ? 'Abstract available'
                : '',
            tags: 'academic, openalex, year:${work['publication_year']}',
            createdAt: DateTime.now(),
            lastUpdated: DateTime.now(),
          );
        }).toList();
      }

      return [];
    } catch (e) {
      Logger.error('Error searching OpenAlex: $e');
      return [];
    }
  }

  /// Format citation in various styles
  String formatCitation(Citation citation, String style) {
    final author = citation.author;
    final title = citation.title;
    final source = citation.source;
    final url = citation.url;
    final year = _extractYear(citation.tags ?? '');

    switch (style.toUpperCase()) {
      case 'APA':
        return _formatAPA(author, year, title, source, url);
      case 'MLA':
        return _formatMLA(author, title, source, url, citation.createdAt);
      case 'CHICAGO':
        return _formatChicago(author, title, source, url, year);
      case 'HARVARD':
        return _formatHarvard(author, year, title, source, url);
      case 'IEEE':
        return _formatIEEE(author, title, source, year, url);
      case 'VANCOUVER':
        return _formatVancouver(author, title, source, year, url);
      default:
        return _formatAPA(author, year, title, source, url);
    }
  }

  String _extractYear(String tags) {
    final yearMatch = RegExp(r'year:(\d{4})').firstMatch(tags);
    return yearMatch?.group(1) ?? DateTime.now().year.toString();
  }

  String _formatAPA(
      String author, String year, String title, String source, String url) {
    return '$author ($year). $title. $source. ${url.isNotEmpty ? 'Retrieved from $url' : ''}';
  }

  String _formatMLA(
      String author, String title, String source, String url, DateTime date) {
    final monthDay = '${date.day} ${_getMonthName(date.month)} ${date.year}';
    return '$author. "$title." $source, $monthDay. ${url.isNotEmpty ? 'Web. $url' : ''}';
  }

  String _formatChicago(
      String author, String title, String source, String url, String year) {
    return '$author. "$title." $source ($year). ${url.isNotEmpty ? 'Accessed ${DateTime.now().day} ${_getMonthName(DateTime.now().month)} ${DateTime.now().year}. $url.' : ''}';
  }

  String _formatHarvard(
      String author, String year, String title, String source, String url) {
    final lastNameFirst = _convertToLastNameFirst(author);
    return '$lastNameFirst ($year) \'$title\', $source. ${url.isNotEmpty ? 'Available at: $url' : ''}';
  }

  String _formatIEEE(
      String author, String title, String source, String year, String url) {
    final initials = _convertToInitials(author);
    return '$initials, "$title," $source, $year. ${url.isNotEmpty ? '[Online]. Available: $url' : ''}';
  }

  String _formatVancouver(
      String author, String title, String source, String year, String url) {
    final initials = _convertToInitials(author);
    return '$initials. $title. $source. $year. ${url.isNotEmpty ? 'Available from: $url' : ''}';
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }

  String _convertToLastNameFirst(String author) {
    final parts = author.split(' ');
    if (parts.length >= 2) {
      return '${parts.last}, ${parts.first}';
    }
    return author;
  }

  String _convertToInitials(String author) {
    final parts = author.split(' ');
    if (parts.length >= 2) {
      final initials =
          parts.take(parts.length - 1).map((n) => '${n[0]}.').join(' ');
      return '${parts.last} $initials';
    }
    return author;
  }

  /// Extract citation metadata from URL
  Future<Citation?> extractCitationFromUrl(String url) async {
    try {
      // Try to extract DOI from URL
      final doiMatch =
          RegExp(r'10\.\d{4,9}/[-._;()/:a-zA-Z0-9]+').firstMatch(url);
      if (doiMatch != null) {
        final doi = doiMatch.group(0)!;
        return await _getCitationFromDOI(doi);
      }

      // Try to extract metadata from HTML
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        return _extractMetadataFromHTML(response.body, url);
      }

      return null;
    } catch (e) {
      Logger.error('Error extracting citation from URL: $e');
      return null;
    }
  }

  Future<Citation?> _getCitationFromDOI(String doi) async {
    try {
      final url = 'https://api.crossref.org/works/$doi';
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final item = data['message'];

        final authors = (item['author'] as List?)
                ?.map((a) => '${a['given']} ${a['family']}')
                .join(', ') ??
            'Unknown Author';

        final title = (item['title'] as List?)?.first ?? 'Untitled';
        final publisher = item['publisher'] ?? '';
        final year = (item['published-print']?['date-parts']?[0]?[0] ??
                DateTime.now().year)
            .toString();

        return Citation(
          id: 'doi_${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          author: authors,
          source: publisher,
          url: 'https://doi.org/$doi',
          citationStyle: 'APA',
          notes: 'DOI: $doi',
          tags: 'academic, doi, year:$year',
          createdAt: DateTime.now(),
          lastUpdated: DateTime.now(),
        );
      }

      return null;
    } catch (e) {
      Logger.error('Error getting citation from DOI: $e');
      return null;
    }
  }

  Citation? _extractMetadataFromHTML(String html, String url) {
    try {
      // Extract title
      final titleMatch = RegExp(r'<title>(.*?)</title>', caseSensitive: false)
          .firstMatch(html);
      final title = titleMatch?.group(1)?.trim() ?? 'Untitled';

      // Extract author from meta tags
      final authorMatch = RegExp(r'<meta\s+name="author"\s+content="([^"]+)"',
              caseSensitive: false)
          .firstMatch(html);
      final author = authorMatch?.group(1)?.trim() ?? 'Unknown Author';

      // Extract description
      final descMatch = RegExp(
              r'<meta\s+name="description"\s+content="([^"]+)"',
              caseSensitive: false)
          .firstMatch(html);
      final description = descMatch?.group(1)?.trim() ?? '';

      // Extract publisher from domain
      final uri = Uri.parse(url);
      final domain = uri.host;

      return Citation(
        id: 'web_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        author: author,
        source: domain,
        url: url,
        citationStyle: 'APA',
        notes: description,
        tags: 'web, extracted',
        createdAt: DateTime.now(),
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error extracting metadata from HTML: $e');
      return null;
    }
  }
}
