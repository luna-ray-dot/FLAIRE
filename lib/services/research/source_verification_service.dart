import 'package:http/http.dart' as http;
import '../../utils/logger.dart';
import '../../models/advanced_study_tools.dart';

/// Enterprise-grade source verification service
class SourceVerificationService {
  /// Comprehensive source verification
  Future<SourceVerificationResult> verifySource(ResearchSource source) async {
    try {
      final results = <String, dynamic>{};

      // 1. URL validation and accessibility
      final urlCheck = await _checkUrlAccessibility(source.url);
      results['urlAccessible'] = urlCheck['accessible'];
      results['statusCode'] = urlCheck['statusCode'];
      results['responseTime'] = urlCheck['responseTime'];

      // 2. SSL/HTTPS verification
      results['hasSSL'] = source.url.startsWith('https://');

      // 3. Domain authority check
      final domainScore = _calculateDomainAuthority(source.url);
      results['domainAuthority'] = domainScore;

      // 4. Content type verification
      results['contentType'] = urlCheck['contentType'];
      results['isAcademic'] = _isAcademicSource(source.url);

      // 5. Metadata extraction
      final metadata = await _extractMetadata(source.url);
      results['metadata'] = metadata;

      // 6. Author verification
      final authorToVerify = source.author ?? '';
      results['authorVerified'] = await _verifyAuthor(authorToVerify);

      // 7. Calculate overall reliability score
      final reliabilityScore = _calculateReliabilityScore(results);

      return SourceVerificationResult(
        isVerified: reliabilityScore >= 0.6,
        reliabilityScore: reliabilityScore,
        checks: results,
        verifiedAt: DateTime.now(),
        issues: _identifyIssues(results),
        recommendations: _generateRecommendations(results),
      );
    } catch (e) {
      Logger.error('Error verifying source: $e');
      return SourceVerificationResult(
        isVerified: false,
        reliabilityScore: 0.0,
        checks: {'error': e.toString()},
        verifiedAt: DateTime.now(),
        issues: ['Verification failed: ${e.toString()}'],
        recommendations: ['Unable to verify source. Check URL manually.'],
      );
    }
  }

  /// Check if URL is accessible
  Future<Map<String, dynamic>> _checkUrlAccessibility(String url) async {
    final stopwatch = Stopwatch()..start();

    try {
      final response = await http.head(
        Uri.parse(url),
        headers: {
          'User-Agent': 'Mozilla/5.0 (Research Tool Bot)',
        },
      ).timeout(const Duration(seconds: 10));

      stopwatch.stop();

      return {
        'accessible': response.statusCode >= 200 && response.statusCode < 400,
        'statusCode': response.statusCode,
        'responseTime': stopwatch.elapsedMilliseconds,
        'contentType': response.headers['content-type'] ?? 'unknown',
      };
    } catch (e) {
      stopwatch.stop();

      // If HEAD request fails, try GET
      try {
        final response = await http.get(
          Uri.parse(url),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Research Tool Bot)',
          },
        ).timeout(const Duration(seconds: 10));

        return {
          'accessible': response.statusCode >= 200 && response.statusCode < 400,
          'statusCode': response.statusCode,
          'responseTime': stopwatch.elapsedMilliseconds,
          'contentType': response.headers['content-type'] ?? 'unknown',
        };
      } catch (e2) {
        Logger.error('URL not accessible: $e2');
        return {
          'accessible': false,
          'statusCode': 0,
          'responseTime': stopwatch.elapsedMilliseconds,
          'contentType': 'unknown',
          'error': e2.toString(),
        };
      }
    }
  }

  /// Calculate domain authority based on multiple factors
  double _calculateDomainAuthority(String url) {
    double score = 0.5; // Base score

    try {
      final uri = Uri.parse(url);
      final domain = uri.host.toLowerCase();

      // Educational institutions (.edu)
      if (domain.endsWith('.edu')) {
        score += 0.3;
      }

      // Government sites (.gov)
      if (domain.endsWith('.gov')) {
        score += 0.3;
      }

      // Recognized academic domains
      final academicDomains = [
        'scholar.google.com',
        'jstor.org',
        'arxiv.org',
        'pubmed.ncbi.nlm.nih.gov',
        'ieee.org',
        'acm.org',
        'springer.com',
        'sciencedirect.com',
        'wiley.com',
        'nature.com',
        'science.org',
        'plos.org',
        'frontiersin.org',
        'mdpi.com',
        'tandfonline.com',
        'cambridge.org',
        'oxford.org',
        'elsevier.com',
      ];

      for (final academicDomain in academicDomains) {
        if (domain.contains(academicDomain)) {
          score += 0.25;
          break;
        }
      }

      // Reputable news organizations
      final newsDomains = [
        'nytimes.com',
        'washingtonpost.com',
        'bbc.com',
        'reuters.com',
        'apnews.com',
        'npr.org',
        'theguardian.com',
        'wsj.com',
      ];

      for (final newsDomain in newsDomains) {
        if (domain.contains(newsDomain)) {
          score += 0.15;
          break;
        }
      }

      // HTTPS adds credibility
      if (url.startsWith('https://')) {
        score += 0.1;
      }

      // Penalize suspicious domains
      final suspiciousTLDs = ['.tk', '.ml', '.ga', '.cf', '.gq'];
      for (final tld in suspiciousTLDs) {
        if (domain.endsWith(tld)) {
          score -= 0.3;
          break;
        }
      }

      // Penalize IP addresses
      if (RegExp(r'\d+\.\d+\.\d+\.\d+').hasMatch(domain)) {
        score -= 0.2;
      }
    } catch (e) {
      Logger.error('Error calculating domain authority: $e');
    }

    return score.clamp(0.0, 1.0);
  }

  /// Check if source is academic
  bool _isAcademicSource(String url) {
    final academicIndicators = [
      '.edu',
      '.gov',
      'scholar',
      'journal',
      'research',
      'academic',
      'university',
      'jstor',
      'arxiv',
      'pubmed',
      'ieee',
      'acm',
      'springer',
      'sciencedirect',
      'doi.org',
    ];

    final lowerUrl = url.toLowerCase();
    return academicIndicators.any((indicator) => lowerUrl.contains(indicator));
  }

  /// Extract metadata from URL
  Future<Map<String, dynamic>> _extractMetadata(String url) async {
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: {
          'User-Agent': 'Mozilla/5.0 (Research Tool Bot)',
        },
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        return {};
      }

      final html = response.body;
      final metadata = <String, dynamic>{};

      // Extract title
      final titleMatch = RegExp(r'<title>(.*?)</title>', caseSensitive: false)
          .firstMatch(html);
      metadata['title'] = titleMatch?.group(1)?.trim();

      // Extract meta description
      final descMatch = RegExp(
        r'<meta\s+name="description"\s+content="([^"]+)"',
        caseSensitive: false,
      ).firstMatch(html);
      metadata['description'] = descMatch?.group(1)?.trim();

      // Extract author
      final authorMatch = RegExp(
        r'<meta\s+name="author"\s+content="([^"]+)"',
        caseSensitive: false,
      ).firstMatch(html);
      metadata['author'] = authorMatch?.group(1)?.trim();

      // Extract keywords
      final keywordsMatch = RegExp(
        r'<meta\s+name="keywords"\s+content="([^"]+)"',
        caseSensitive: false,
      ).firstMatch(html);
      metadata['keywords'] = keywordsMatch?.group(1)?.trim();

      // Extract DOI if present
      final doiMatch =
          RegExp(r'10\.\d{4,9}/[-._;()/:a-zA-Z0-9]+').firstMatch(html);
      metadata['doi'] = doiMatch?.group(0);

      // Extract publication date
      final dateMatch = RegExp(
        r'<meta\s+(?:name|property)="(?:article:)?published_time"\s+content="([^"]+)"',
        caseSensitive: false,
      ).firstMatch(html);
      metadata['publishedDate'] = dateMatch?.group(1)?.trim();

      return metadata;
    } catch (e) {
      Logger.error('Error extracting metadata: $e');
      return {};
    }
  }

  /// Verify author credibility
  Future<bool> _verifyAuthor(String author) async {
    if (author.isEmpty || author.toLowerCase() == 'unknown') {
      return false;
    }

    // Check if author has multiple names (more credible)
    final nameParts = author.split(' ');
    if (nameParts.length < 2) {
      return false;
    }

    // In a real implementation, you would check against:
    // - ORCID database
    // - Google Scholar
    // - Academic institution databases
    // For now, basic validation
    final hasValidFormat =
        RegExp(r'^[A-Z][a-z]+(\s[A-Z][a-z]+)+$').hasMatch(author.trim());

    return hasValidFormat;
  }

  /// Calculate overall reliability score
  double _calculateReliabilityScore(Map<String, dynamic> checks) {
    double score = 0.0;

    // URL accessibility (30%)
    if (checks['urlAccessible'] == true) {
      score += 0.30;
    }

    // SSL/HTTPS (10%)
    if (checks['hasSSL'] == true) {
      score += 0.10;
    }

    // Domain authority (25%)
    final domainScore = checks['domainAuthority'] as double? ?? 0.0;
    score += domainScore * 0.25;

    // Academic source (15%)
    if (checks['isAcademic'] == true) {
      score += 0.15;
    }

    // Metadata present (10%)
    final metadata = checks['metadata'] as Map<String, dynamic>? ?? {};
    if (metadata.isNotEmpty) {
      final metadataScore = metadata.length / 6.0; // Max 6 fields
      score += metadataScore * 0.10;
    }

    // Author verified (10%)
    if (checks['authorVerified'] == true) {
      score += 0.10;
    }

    return score.clamp(0.0, 1.0);
  }

  /// Identify issues with the source
  List<String> _identifyIssues(Map<String, dynamic> checks) {
    final issues = <String>[];

    if (checks['urlAccessible'] != true) {
      issues.add('URL is not accessible or returns an error');
    }

    if (checks['hasSSL'] != true) {
      issues.add('Source does not use HTTPS (security concern)');
    }

    final domainScore = checks['domainAuthority'] as double? ?? 0.0;
    if (domainScore < 0.4) {
      issues.add('Low domain authority - source may not be reliable');
    }

    if (checks['isAcademic'] != true) {
      issues.add('Not recognized as an academic source');
    }

    final metadata = checks['metadata'] as Map<String, dynamic>? ?? {};
    if (metadata.isEmpty) {
      issues.add('No metadata found - unable to verify publication details');
    }

    if (checks['authorVerified'] != true) {
      issues.add('Author credentials could not be verified');
    }

    final responseTime = checks['responseTime'] as int? ?? 0;
    if (responseTime > 5000) {
      issues.add('Slow response time - source may be unreliable');
    }

    return issues;
  }

  /// Generate recommendations
  List<String> _generateRecommendations(Map<String, dynamic> checks) {
    final recommendations = <String>[];

    if (checks['urlAccessible'] != true) {
      recommendations.add('Verify the URL is correct and try again');
      recommendations.add('Check if the website is temporarily down');
    }

    if (checks['hasSSL'] != true) {
      recommendations.add('Consider finding an HTTPS version of this source');
      recommendations.add('Be cautious when citing non-secure sources');
    }

    final domainScore = checks['domainAuthority'] as double? ?? 0.0;
    if (domainScore < 0.6) {
      recommendations.add('Cross-reference with more authoritative sources');
      recommendations.add('Look for peer-reviewed alternatives');
    }

    if (checks['isAcademic'] != true) {
      recommendations.add('Verify information with academic sources');
      recommendations.add('Check if the content is peer-reviewed');
    }

    final metadata = checks['metadata'] as Map<String, dynamic>? ?? {};
    if (metadata['doi'] == null && checks['isAcademic'] == true) {
      recommendations.add('Look for a DOI to increase citation credibility');
    }

    if (recommendations.isEmpty) {
      recommendations.add('Source appears reliable - proceed with citation');
      recommendations.add('Always verify facts across multiple sources');
    }

    return recommendations;
  }
}

/// Source verification result
class SourceVerificationResult {
  final bool isVerified;
  final double reliabilityScore;
  final Map<String, dynamic> checks;
  final DateTime verifiedAt;
  final List<String> issues;
  final List<String> recommendations;

  SourceVerificationResult({
    required this.isVerified,
    required this.reliabilityScore,
    required this.checks,
    required this.verifiedAt,
    required this.issues,
    required this.recommendations,
  });

  Map<String, dynamic> toJson() => {
        'isVerified': isVerified,
        'reliabilityScore': reliabilityScore,
        'checks': checks,
        'verifiedAt': verifiedAt.toIso8601String(),
        'issues': issues,
        'recommendations': recommendations,
      };
}
