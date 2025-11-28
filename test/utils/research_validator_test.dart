import 'package:flutter_test/flutter_test.dart';
import 'package:flaire/utils/research_validator.dart';

/// Unit tests for Research Tools Validator
/// Enterprise-grade test coverage for input validation
void main() {
  late ResearchValidator validator;

  setUp(() {
    validator = ResearchValidator();
  });

  group('Title Validation', () {
    test('should accept valid title', () {
      final result = validator.validateTitle('Machine Learning Fundamentals');
      expect(result.isValid, isTrue);
      expect(result.sanitizedValue, isNotNull);
    });

    test('should reject empty title', () {
      final result = validator.validateTitle('');
      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('required'));
    });

    test('should reject null title', () {
      final result = validator.validateTitle(null);
      expect(result.isValid, isFalse);
    });

    test('should reject title exceeding max length', () {
      final longTitle = 'A' * 600;
      final result = validator.validateTitle(longTitle);
      expect(result.isValid, isFalse);
      expect(result.errorMessage, contains('exceeds'));
    });

    test('should sanitize HTML tags from title', () {
      final result =
          validator.validateTitle('Test <script>alert("xss")</script>');
      expect(result.isValid, isTrue);
      expect(result.sanitizedValue, isNot(contains('<script>')));
    });

    test('should detect SQL injection patterns', () {
      final result = validator.validateTitle("Test'; DROP TABLE users;--");
      expect(result.isValid, isFalse);
    });
  });

  group('Author Validation', () {
    test('should accept valid author name', () {
      final result = validator.validateAuthor('John Smith');
      expect(result.isValid, isTrue);
    });

    test('should accept empty author (optional field)', () {
      final result = validator.validateAuthor('');
      expect(result.isValid, isTrue);
    });

    test('should reject author exceeding max length', () {
      final longAuthor = 'A' * 250;
      final result = validator.validateAuthor(longAuthor);
      expect(result.isValid, isFalse);
    });
  });

  group('URL Validation', () {
    test('should accept valid HTTP URL', () {
      final result = validator.validateUrl('https://example.com/article');
      expect(result.isValid, isTrue);
    });

    test('should accept valid HTTPS URL', () {
      final result =
          validator.validateUrl('https://scholar.google.com/scholar?q=test');
      expect(result.isValid, isTrue);
    });

    test('should accept DOI and convert to URL', () {
      final result = validator.validateUrl('10.1234/abc123');
      expect(result.isValid, isTrue);
      expect(result.sanitizedValue, contains('doi.org'));
    });

    test('should accept empty URL (optional field)', () {
      final result = validator.validateUrl('');
      expect(result.isValid, isTrue);
    });

    test('should reject invalid URL format', () {
      final result = validator.validateUrl('not-a-valid-url');
      expect(result.isValid, isFalse);
    });

    test('should reject URL exceeding max length', () {
      final longUrl = 'https://example.com/${'a' * 3000}';
      final result = validator.validateUrl(longUrl);
      expect(result.isValid, isFalse);
    });
  });

  group('Citation Style Validation', () {
    test('should accept APA style', () {
      final result = validator.validateCitationStyle('APA');
      expect(result.isValid, isTrue);
    });

    test('should accept MLA style', () {
      final result = validator.validateCitationStyle('MLA');
      expect(result.isValid, isTrue);
    });

    test('should accept case-insensitive style', () {
      final result = validator.validateCitationStyle('apa');
      expect(result.isValid, isTrue);
      expect(result.sanitizedValue, equals('APA'));
    });

    test('should reject invalid style', () {
      final result = validator.validateCitationStyle('InvalidStyle');
      expect(result.isValid, isFalse);
    });

    test('should accept all valid styles', () {
      final validStyles = [
        'APA',
        'MLA',
        'Chicago',
        'Harvard',
        'IEEE',
        'Vancouver',
        'AMA',
        'Turabian'
      ];
      for (final style in validStyles) {
        final result = validator.validateCitationStyle(style);
        expect(result.isValid, isTrue, reason: 'Style $style should be valid');
      }
    });
  });

  group('Source Type Validation', () {
    test('should accept valid source type', () {
      final result = validator.validateSourceType('academic');
      expect(result.isValid, isTrue);
    });

    test('should accept all valid source types', () {
      final validTypes = [
        'academic',
        'journal',
        'book',
        'website',
        'video',
        'conference',
        'thesis',
        'report',
        'other'
      ];
      for (final type in validTypes) {
        final result = validator.validateSourceType(type);
        expect(result.isValid, isTrue, reason: 'Type $type should be valid');
      }
    });

    test('should reject invalid source type', () {
      final result = validator.validateSourceType('invalid');
      expect(result.isValid, isFalse);
    });
  });

  group('Reliability Score Validation', () {
    test('should accept valid score', () {
      final result = validator.validateReliabilityScore(0.85);
      expect(result.isValid, isTrue);
    });

    test('should accept boundary values', () {
      expect(validator.validateReliabilityScore(0.0).isValid, isTrue);
      expect(validator.validateReliabilityScore(1.0).isValid, isTrue);
    });

    test('should reject negative score', () {
      final result = validator.validateReliabilityScore(-0.1);
      expect(result.isValid, isFalse);
    });

    test('should reject score greater than 1', () {
      final result = validator.validateReliabilityScore(1.5);
      expect(result.isValid, isFalse);
    });
  });

  group('Year Validation', () {
    test('should accept valid year', () {
      final result = validator.validateYear(2024);
      expect(result.isValid, isTrue);
    });

    test('should accept historical year', () {
      final result = validator.validateYear(1990);
      expect(result.isValid, isTrue);
    });

    test('should reject year too far in past', () {
      final result = validator.validateYear(500);
      expect(result.isValid, isFalse);
    });

    test('should reject year too far in future', () {
      final result = validator.validateYear(3000);
      expect(result.isValid, isFalse);
    });
  });

  group('Composite Validation', () {
    test('should validate complete citation', () {
      final results = validator.validateCitation(
        title: 'Test Article',
        author: 'John Doe',
        source: 'Journal of Testing',
        url: 'https://example.com',
        citationStyle: 'APA',
      );

      expect(validator.allValid(results), isTrue);
    });

    test('should fail with invalid citation', () {
      final results = validator.validateCitation(
        title: '',
        author: 'John Doe',
        source: 'Journal',
        url: 'https://example.com',
        citationStyle: 'InvalidStyle',
      );

      expect(validator.allValid(results), isFalse);
      expect(validator.getAllErrors(results).length, greaterThan(0));
    });

    test('should validate complete research source', () {
      final results = validator.validateResearchSource(
        title: 'Research Paper',
        url: 'https://example.com/paper',
        sourceType: 'academic',
        author: 'Jane Smith',
        reliabilityScore: 0.9,
      );

      expect(validator.allValid(results), isTrue);
    });
  });

  group('Sanitization', () {
    test('should remove script tags', () {
      final input = 'Hello <script>alert("xss")</script> World';
      final sanitized = validator.sanitize(input);
      expect(sanitized, isNot(contains('<script>')));
      expect(sanitized, contains('Hello'));
      expect(sanitized, contains('World'));
    });

    test('should remove HTML tags', () {
      final input = '<b>Bold</b> <i>Italic</i>';
      final sanitized = validator.sanitize(input);
      expect(sanitized, isNot(contains('<b>')));
      expect(sanitized, contains('Bold'));
    });

    test('should normalize whitespace', () {
      final input = 'Multiple   spaces   here';
      final sanitized = validator.sanitize(input);
      expect(sanitized, equals('Multiple spaces here'));
    });

    test('should trim leading/trailing whitespace', () {
      final input = '  Trimmed  ';
      final sanitized = validator.sanitize(input);
      expect(sanitized, equals('Trimmed'));
    });
  });

  group('Extension Methods', () {
    test('should validate title via extension', () {
      final result = 'Valid Title'.validateAsTitle();
      expect(result.isValid, isTrue);
    });

    test('should sanitize via extension', () {
      final sanitized = '<b>Test</b>'.sanitizeForResearch();
      expect(sanitized, isNot(contains('<b>')));
    });
  });
}
