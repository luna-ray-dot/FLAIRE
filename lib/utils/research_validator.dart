/// Enterprise-grade Input Validation for Research Tools
///
/// Production-ready validation utilities with:
/// - XSS prevention
/// - SQL/NoSQL injection prevention
/// - Input sanitization
/// - Length validation
/// - URL validation
/// - Citation style validation
library;

import 'package:flutter/foundation.dart';

/// Validation result containing status and error message
class ValidationResult {
  final bool isValid;
  final String? errorMessage;
  final String? sanitizedValue;

  const ValidationResult({
    required this.isValid,
    this.errorMessage,
    this.sanitizedValue,
  });

  factory ValidationResult.valid([String? sanitized]) => ValidationResult(
        isValid: true,
        sanitizedValue: sanitized,
      );

  factory ValidationResult.invalid(String message) => ValidationResult(
        isValid: false,
        errorMessage: message,
      );
}

/// Enterprise Research Tools Validator
class ResearchValidator {
  // Singleton pattern
  static final ResearchValidator _instance = ResearchValidator._internal();
  factory ResearchValidator() => _instance;
  ResearchValidator._internal();

  // ============================================================================
  // CONFIGURATION
  // ============================================================================

  static const int maxTitleLength = 500;
  static const int maxAuthorLength = 200;
  static const int maxSourceLength = 300;
  static const int maxUrlLength = 2000;
  static const int maxNotesLength = 5000;
  static const int maxTagsLength = 500;
  static const int maxDescriptionLength = 2000;
  static const int maxFormattedCitationLength = 2000;
  static const int minTitleLength = 1;

  static const List<String> validCitationStyles = [
    'APA',
    'MLA',
    'Chicago',
    'Harvard',
    'IEEE',
    'Vancouver',
    'AMA',
    'Turabian',
  ];

  static const List<String> validSourceTypes = [
    'academic',
    'journal',
    'book',
    'website',
    'video',
    'conference',
    'thesis',
    'report',
    'other',
  ];

  // Dangerous patterns for XSS/injection prevention
  static final RegExp _scriptPattern = RegExp(
    r'<script[^>]*>[\s\S]*?<\/script>',
    caseSensitive: false,
  );
  static final RegExp _htmlTagPattern = RegExp(r'<[^>]*>');
  static final RegExp _sqlInjectionPattern = RegExp(
    r'(\b(SELECT|INSERT|UPDATE|DELETE|DROP|UNION|ALTER|CREATE|TRUNCATE)\b)',
    caseSensitive: false,
  );
  static final RegExp _noSqlInjectionPattern = RegExp(
    r'(\$where|\$gt|\$lt|\$ne|\$regex|\$or|\$and)',
    caseSensitive: false,
  );
  static final RegExp _urlPattern = RegExp(
    r'^https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$',
  );
  static final RegExp _doiPattern = RegExp(
    r'^10\.\d{4,9}/[-._;()/:A-Z0-9]+$',
    caseSensitive: false,
  );

  // ============================================================================
  // SANITIZATION
  // ============================================================================

  /// Sanitize text input by removing dangerous content
  String sanitize(String input) {
    if (input.isEmpty) return input;

    var sanitized = input;

    // Remove script tags
    sanitized = sanitized.replaceAll(_scriptPattern, '');

    // Remove HTML tags
    sanitized = sanitized.replaceAll(_htmlTagPattern, '');

    // Escape potential injection patterns
    sanitized = _escapeInjectionPatterns(sanitized);

    // Trim whitespace
    sanitized = sanitized.trim();

    // Normalize whitespace
    sanitized = sanitized.replaceAll(RegExp(r'\s+'), ' ');

    return sanitized;
  }

  /// Escape potential injection patterns
  String _escapeInjectionPatterns(String input) {
    // Replace dangerous characters
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll("'", r"\'")
        .replaceAll('"', r'\"')
        .replaceAll('\$', r'\$')
        .replaceAll('{', r'\{')
        .replaceAll('}', r'\}');
  }

  /// Check for potential injection attempts
  bool _containsInjection(String input) {
    return _sqlInjectionPattern.hasMatch(input) ||
        _noSqlInjectionPattern.hasMatch(input);
  }

  // ============================================================================
  // VALIDATION METHODS
  // ============================================================================

  /// Validate citation title
  ValidationResult validateTitle(String? title) {
    if (title == null || title.trim().isEmpty) {
      return ValidationResult.invalid('Title is required');
    }

    final sanitized = sanitize(title);

    if (sanitized.length < minTitleLength) {
      return ValidationResult.invalid('Title is too short');
    }

    if (sanitized.length > maxTitleLength) {
      return ValidationResult.invalid(
          'Title exceeds maximum length of $maxTitleLength characters');
    }

    if (_containsInjection(title)) {
      debugPrint('⚠️ Potential injection attempt detected in title');
      return ValidationResult.invalid('Invalid characters in title');
    }

    return ValidationResult.valid(sanitized);
  }

  /// Validate author name
  ValidationResult validateAuthor(String? author) {
    if (author == null || author.trim().isEmpty) {
      return ValidationResult.valid(''); // Author can be optional
    }

    final sanitized = sanitize(author);

    if (sanitized.length > maxAuthorLength) {
      return ValidationResult.invalid(
          'Author name exceeds maximum length of $maxAuthorLength characters');
    }

    if (_containsInjection(author)) {
      debugPrint('⚠️ Potential injection attempt detected in author');
      return ValidationResult.invalid('Invalid characters in author name');
    }

    return ValidationResult.valid(sanitized);
  }

  /// Validate source name
  ValidationResult validateSource(String? source) {
    if (source == null || source.trim().isEmpty) {
      return ValidationResult.valid(''); // Source can be optional
    }

    final sanitized = sanitize(source);

    if (sanitized.length > maxSourceLength) {
      return ValidationResult.invalid(
          'Source exceeds maximum length of $maxSourceLength characters');
    }

    return ValidationResult.valid(sanitized);
  }

  /// Validate URL
  ValidationResult validateUrl(String? url) {
    if (url == null || url.trim().isEmpty) {
      return ValidationResult.valid(''); // URL can be optional
    }

    final trimmed = url.trim();

    if (trimmed.length > maxUrlLength) {
      return ValidationResult.invalid(
          'URL exceeds maximum length of $maxUrlLength characters');
    }

    // Allow DOI format
    if (_doiPattern.hasMatch(trimmed)) {
      return ValidationResult.valid('https://doi.org/$trimmed');
    }

    // Validate URL format
    if (!_urlPattern.hasMatch(trimmed)) {
      return ValidationResult.invalid('Invalid URL format');
    }

    // Check for potential injection in URL
    if (_containsInjection(trimmed)) {
      debugPrint('⚠️ Potential injection attempt detected in URL');
      return ValidationResult.invalid('Invalid URL');
    }

    return ValidationResult.valid(trimmed);
  }

  /// Validate citation style
  ValidationResult validateCitationStyle(String? style) {
    if (style == null || style.trim().isEmpty) {
      return ValidationResult.invalid('Citation style is required');
    }

    final upperStyle = style.trim().toUpperCase();

    if (!validCitationStyles.map((s) => s.toUpperCase()).contains(upperStyle)) {
      return ValidationResult.invalid(
          'Invalid citation style. Must be one of: ${validCitationStyles.join(", ")}');
    }

    // Find the correct case version
    final correctStyle = validCitationStyles.firstWhere(
      (s) => s.toUpperCase() == upperStyle,
      orElse: () => 'APA',
    );

    return ValidationResult.valid(correctStyle);
  }

  /// Validate source type
  ValidationResult validateSourceType(String? type) {
    if (type == null || type.trim().isEmpty) {
      return ValidationResult.invalid('Source type is required');
    }

    final lowerType = type.trim().toLowerCase();

    if (!validSourceTypes.contains(lowerType)) {
      return ValidationResult.invalid(
          'Invalid source type. Must be one of: ${validSourceTypes.join(", ")}');
    }

    return ValidationResult.valid(lowerType);
  }

  /// Validate notes
  ValidationResult validateNotes(String? notes) {
    if (notes == null || notes.trim().isEmpty) {
      return ValidationResult.valid('');
    }

    final sanitized = sanitize(notes);

    if (sanitized.length > maxNotesLength) {
      return ValidationResult.invalid(
          'Notes exceed maximum length of $maxNotesLength characters');
    }

    return ValidationResult.valid(sanitized);
  }

  /// Validate tags
  ValidationResult validateTags(String? tags) {
    if (tags == null || tags.trim().isEmpty) {
      return ValidationResult.valid('');
    }

    final sanitized = sanitize(tags);

    if (sanitized.length > maxTagsLength) {
      return ValidationResult.invalid(
          'Tags exceed maximum length of $maxTagsLength characters');
    }

    return ValidationResult.valid(sanitized);
  }

  /// Validate description
  ValidationResult validateDescription(String? description) {
    if (description == null || description.trim().isEmpty) {
      return ValidationResult.valid('');
    }

    final sanitized = sanitize(description);

    if (sanitized.length > maxDescriptionLength) {
      return ValidationResult.invalid(
          'Description exceeds maximum length of $maxDescriptionLength characters');
    }

    return ValidationResult.valid(sanitized);
  }

  /// Validate reliability score (0.0 to 1.0)
  ValidationResult validateReliabilityScore(double? score) {
    if (score == null) {
      return ValidationResult.valid('0.0');
    }

    if (score < 0.0 || score > 1.0) {
      return ValidationResult.invalid(
          'Reliability score must be between 0.0 and 1.0');
    }

    return ValidationResult.valid(score.toStringAsFixed(2));
  }

  /// Validate year (reasonable range for citations)
  ValidationResult validateYear(int? year) {
    if (year == null) {
      return ValidationResult.valid('');
    }

    final currentYear = DateTime.now().year;

    if (year < 1000 || year > currentYear + 1) {
      return ValidationResult.invalid(
          'Year must be between 1000 and ${currentYear + 1}');
    }

    return ValidationResult.valid(year.toString());
  }

  // ============================================================================
  // COMPOSITE VALIDATION
  // ============================================================================

  /// Validate complete citation data
  Map<String, ValidationResult> validateCitation({
    required String? title,
    required String? author,
    required String? source,
    required String? url,
    required String? citationStyle,
    String? notes,
    String? tags,
  }) {
    return {
      'title': validateTitle(title),
      'author': validateAuthor(author),
      'source': validateSource(source),
      'url': validateUrl(url),
      'citationStyle': validateCitationStyle(citationStyle),
      'notes': validateNotes(notes),
      'tags': validateTags(tags),
    };
  }

  /// Validate complete research source data
  Map<String, ValidationResult> validateResearchSource({
    required String? title,
    required String? url,
    required String? sourceType,
    String? author,
    String? description,
    String? notes,
    String? tags,
    double? reliabilityScore,
  }) {
    return {
      'title': validateTitle(title),
      'url': validateUrl(url),
      'sourceType': validateSourceType(sourceType),
      'author': validateAuthor(author),
      'description': validateDescription(description),
      'notes': validateNotes(notes),
      'tags': validateTags(tags),
      'reliabilityScore': validateReliabilityScore(reliabilityScore),
    };
  }

  /// Check if all validations passed
  bool allValid(Map<String, ValidationResult> results) {
    return results.values.every((r) => r.isValid);
  }

  /// Get first error message from validation results
  String? getFirstError(Map<String, ValidationResult> results) {
    for (final entry in results.entries) {
      if (!entry.value.isValid) {
        return '${entry.key}: ${entry.value.errorMessage}';
      }
    }
    return null;
  }

  /// Get all errors from validation results
  List<String> getAllErrors(Map<String, ValidationResult> results) {
    return results.entries
        .where((e) => !e.value.isValid)
        .map((e) => '${e.key}: ${e.value.errorMessage}')
        .toList();
  }

  /// Get sanitized values from validation results
  Map<String, String> getSanitizedValues(
      Map<String, ValidationResult> results) {
    return results.map(
      (key, value) => MapEntry(key, value.sanitizedValue ?? ''),
    );
  }
}

/// Extension methods for easy validation
extension StringValidation on String {
  ValidationResult validateAsTitle() => ResearchValidator().validateTitle(this);
  ValidationResult validateAsAuthor() =>
      ResearchValidator().validateAuthor(this);
  ValidationResult validateAsUrl() => ResearchValidator().validateUrl(this);
  ValidationResult validateAsCitationStyle() =>
      ResearchValidator().validateCitationStyle(this);
  ValidationResult validateAsSourceType() =>
      ResearchValidator().validateSourceType(this);
  String sanitizeForResearch() => ResearchValidator().sanitize(this);
}
