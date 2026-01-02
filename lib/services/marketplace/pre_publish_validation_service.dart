import 'dart:io';
import '../../models/flashcard.dart';
import '../../utils/logger.dart';
import 'ai_quality_service.dart';
import 'pdf_text_extraction_service.dart';

/// Pre-Publish Validation Service
/// 
/// Performs automated quality checks before content can be published.
/// Ensures marketplace content meets minimum quality standards.
class PrePublishValidationService {
  factory PrePublishValidationService() => _instance;
  PrePublishValidationService._internal();
  static final PrePublishValidationService _instance = PrePublishValidationService._internal();

  final AIQualityService _aiQualityService = AIQualityService();
  final PDFTextExtractionService _pdfService = PDFTextExtractionService();

  // Minimum requirements
  static const int minDeckCards = 10;
  static const int maxDeckCards = 1000;
  static const int minCardQuestionLength = 5;
  static const int minCardAnswerLength = 2;
  static const int minNotePages = 1;
  static const int maxNoteFileSize = 50 * 1024 * 1024; // 50MB
  static const int minNoteWordCount = 100;
  static const double minQualityScore = 40.0;
  static const int minTitleLength = 5;
  static const int maxTitleLength = 100;
  static const int minDescriptionLength = 20;
  static const int maxDescriptionLength = 2000;

  // ============================================================================
  // DECK VALIDATION
  // ============================================================================

  /// Validate a flashcard deck before publishing
  Future<ValidationResult> validateDeck({
    required List<Flashcard> cards,
    required String title,
    required String description,
    required String subject,
    bool runAIAnalysis = true,
  }) async {
    final checks = <ValidationCheck>[];
    bool hasErrors = false;

    // 1. Title validation
    final titleCheck = _validateTitle(title);
    checks.add(titleCheck);
    if (titleCheck.severity == CheckSeverity.error) hasErrors = true;

    // 2. Description validation
    final descCheck = _validateDescription(description);
    checks.add(descCheck);
    if (descCheck.severity == CheckSeverity.error) hasErrors = true;

    // 3. Card count
    final countCheck = _validateCardCount(cards.length);
    checks.add(countCheck);
    if (countCheck.severity == CheckSeverity.error) hasErrors = true;

    // 4. Card content quality
    final contentCheck = _validateCardContent(cards);
    checks.add(contentCheck);
    if (contentCheck.severity == CheckSeverity.error) hasErrors = true;

    // 5. Duplicate detection
    final duplicateCheck = _checkDuplicateCards(cards);
    checks.add(duplicateCheck);

    // 6. Empty cards check
    final emptyCheck = _checkEmptyCards(cards);
    checks.add(emptyCheck);
    if (emptyCheck.severity == CheckSeverity.error) hasErrors = true;

    // 7. AI quality analysis (optional)
    double qualityScore = 50.0;
    if (runAIAnalysis && cards.isNotEmpty) {
      try {
        final analysis = await _aiQualityService.analyzeDeckQuality(
          cards: cards,
          topic: title,
          subject: subject,
        );
        qualityScore = analysis.overallScore;

        final qualityCheck = ValidationCheck(
          name: 'AI Quality Analysis',
          passed: qualityScore >= minQualityScore,
          message: qualityScore >= minQualityScore
              ? 'Quality score: ${qualityScore.toStringAsFixed(1)}/100 ✓'
              : 'Quality score too low: ${qualityScore.toStringAsFixed(1)}/100 (min: $minQualityScore)',
          severity: qualityScore >= minQualityScore
              ? CheckSeverity.success
              : CheckSeverity.warning,
          details: analysis.summary,
        );
        checks.add(qualityCheck);
      } catch (e) {
        Logger.warning('AI analysis failed, skipping: $e');
        checks.add(ValidationCheck(
          name: 'AI Quality Analysis',
          passed: true,
          message: 'AI analysis skipped',
          severity: CheckSeverity.info,
        ));
      }
    }

    return ValidationResult(
      isValid: !hasErrors,
      checks: checks,
      qualityScore: qualityScore,
      suggestedPrice: _calculateSuggestedPrice(cards.length, qualityScore),
      canPublish: !hasErrors,
      summary: hasErrors
          ? 'Please fix the issues above before publishing'
          : 'Your deck is ready to publish!',
    );
  }

  ValidationCheck _validateTitle(String title) {
    if (title.isEmpty) {
      return ValidationCheck(
        name: 'Title',
        passed: false,
        message: 'Title is required',
        severity: CheckSeverity.error,
      );
    }
    if (title.length < minTitleLength) {
      return ValidationCheck(
        name: 'Title',
        passed: false,
        message: 'Title too short (min $minTitleLength characters)',
        severity: CheckSeverity.error,
      );
    }
    if (title.length > maxTitleLength) {
      return ValidationCheck(
        name: 'Title',
        passed: false,
        message: 'Title too long (max $maxTitleLength characters)',
        severity: CheckSeverity.error,
      );
    }
    return ValidationCheck(
      name: 'Title',
      passed: true,
      message: 'Title looks good ✓',
      severity: CheckSeverity.success,
    );
  }

  ValidationCheck _validateDescription(String description) {
    if (description.isEmpty) {
      return ValidationCheck(
        name: 'Description',
        passed: false,
        message: 'Description is required',
        severity: CheckSeverity.error,
      );
    }
    if (description.length < minDescriptionLength) {
      return ValidationCheck(
        name: 'Description',
        passed: false,
        message: 'Description too short (min $minDescriptionLength characters)',
        severity: CheckSeverity.error,
      );
    }
    if (description.length > maxDescriptionLength) {
      return ValidationCheck(
        name: 'Description',
        passed: false,
        message: 'Description too long (max $maxDescriptionLength characters)',
        severity: CheckSeverity.warning,
      );
    }
    return ValidationCheck(
      name: 'Description',
      passed: true,
      message: 'Description looks good ✓',
      severity: CheckSeverity.success,
    );
  }

  ValidationCheck _validateCardCount(int count) {
    if (count < minDeckCards) {
      return ValidationCheck(
        name: 'Card Count',
        passed: false,
        message: 'Not enough cards ($count). Minimum: $minDeckCards',
        severity: CheckSeverity.error,
      );
    }
    if (count > maxDeckCards) {
      return ValidationCheck(
        name: 'Card Count',
        passed: false,
        message: 'Too many cards ($count). Maximum: $maxDeckCards',
        severity: CheckSeverity.warning,
      );
    }
    return ValidationCheck(
      name: 'Card Count',
      passed: true,
      message: '$count cards ✓',
      severity: CheckSeverity.success,
    );
  }

  ValidationCheck _validateCardContent(List<Flashcard> cards) {
    int lowQualityCount = 0;
    
    for (final card in cards) {
      final question = card.question ?? card.front;
      final answer = card.back;
      if (question.length < minCardQuestionLength ||
          answer.length < minCardAnswerLength) {
        lowQualityCount++;
      }
    }

    final ratio = cards.isNotEmpty ? lowQualityCount / cards.length : 0.0;

    if (ratio > 0.3) {
      return ValidationCheck(
        name: 'Card Content',
        passed: false,
        message: '$lowQualityCount cards have insufficient content',
        severity: CheckSeverity.error,
        details: 'Questions should be at least $minCardQuestionLength characters, '
            'answers at least $minCardAnswerLength characters',
      );
    }
    if (ratio > 0.1) {
      return ValidationCheck(
        name: 'Card Content',
        passed: true,
        message: '$lowQualityCount cards could use more detail',
        severity: CheckSeverity.warning,
      );
    }
    return ValidationCheck(
      name: 'Card Content',
      passed: true,
      message: 'Card content quality looks good ✓',
      severity: CheckSeverity.success,
    );
  }

  ValidationCheck _checkDuplicateCards(List<Flashcard> cards) {
    final questions = <String>{};
    int duplicates = 0;

    for (final card in cards) {
      final question = card.question ?? card.front;
      final normalized = question.toLowerCase().trim();
      if (questions.contains(normalized)) {
        duplicates++;
      } else {
        questions.add(normalized);
      }
    }

    if (duplicates > 0) {
      return ValidationCheck(
        name: 'Duplicate Cards',
        passed: duplicates < 3,
        message: '$duplicates duplicate question(s) found',
        severity: duplicates >= 3 ? CheckSeverity.warning : CheckSeverity.info,
      );
    }
    return ValidationCheck(
      name: 'Duplicate Cards',
      passed: true,
      message: 'No duplicates found ✓',
      severity: CheckSeverity.success,
    );
  }

  ValidationCheck _checkEmptyCards(List<Flashcard> cards) {
    final emptyCount = cards.where(
      (c) => (c.question ?? c.front).trim().isEmpty || c.back.trim().isEmpty,
    ).length;

    if (emptyCount > 0) {
      return ValidationCheck(
        name: 'Empty Cards',
        passed: false,
        message: '$emptyCount card(s) have empty question or answer',
        severity: CheckSeverity.error,
      );
    }
    return ValidationCheck(
      name: 'Empty Cards',
      passed: true,
      message: 'All cards have content ✓',
      severity: CheckSeverity.success,
    );
  }

  // ============================================================================
  // NOTE VALIDATION
  // ============================================================================

  /// Validate a note/PDF before publishing
  Future<ValidationResult> validateNote({
    required File file,
    required String title,
    required String description,
    required String subject,
    bool runAIAnalysis = true,
  }) async {
    final checks = <ValidationCheck>[];
    bool hasErrors = false;

    // 1. Title validation
    final titleCheck = _validateTitle(title);
    checks.add(titleCheck);
    if (titleCheck.severity == CheckSeverity.error) hasErrors = true;

    // 2. Description validation
    final descCheck = _validateDescription(description);
    checks.add(descCheck);
    if (descCheck.severity == CheckSeverity.error) hasErrors = true;

    // 3. File exists
    if (!await file.exists()) {
      checks.add(ValidationCheck(
        name: 'File Check',
        passed: false,
        message: 'File not found',
        severity: CheckSeverity.error,
      ));
      return ValidationResult(
        isValid: false,
        checks: checks,
        qualityScore: 0,
        canPublish: false,
        summary: 'File not found',
      );
    }

    // 4. File size
    final fileSize = await file.length();
    final fileSizeCheck = _validateFileSize(fileSize);
    checks.add(fileSizeCheck);
    if (fileSizeCheck.severity == CheckSeverity.error) hasErrors = true;

    // 5. File type
    final fileTypeCheck = _validateFileType(file.path);
    checks.add(fileTypeCheck);
    if (fileTypeCheck.severity == CheckSeverity.error) hasErrors = true;

    // 6. Extract and validate text content
    double qualityScore = 50.0;
    try {
      final extraction = await _pdfService.extractFromFile(file);

      if (!extraction.isSuccess) {
        checks.add(ValidationCheck(
          name: 'Content Extraction',
          passed: false,
          message: 'Could not extract text from PDF',
          severity: CheckSeverity.warning,
          details: extraction.error,
        ));
      } else {
        // Word count check
        final wordCheck = _validateWordCount(extraction.wordCount);
        checks.add(wordCheck);
        if (wordCheck.severity == CheckSeverity.error) hasErrors = true;

        // Page count check
        checks.add(ValidationCheck(
          name: 'Page Count',
          passed: extraction.pageCount >= minNotePages,
          message: '${extraction.pageCount} page(s)',
          severity: extraction.pageCount >= minNotePages
              ? CheckSeverity.success
              : CheckSeverity.warning,
        ));

        // AI quality analysis
        if (runAIAnalysis && extraction.text.isNotEmpty) {
          try {
            final analysis = await _aiQualityService.analyzeNoteQuality(
              textContent: extraction.text,
              title: title,
              subject: subject,
              pageCount: extraction.pageCount,
            );
            qualityScore = analysis.overallScore;

            checks.add(ValidationCheck(
              name: 'AI Quality Analysis',
              passed: qualityScore >= minQualityScore,
              message: 'Quality score: ${qualityScore.toStringAsFixed(1)}/100',
              severity: qualityScore >= minQualityScore
                  ? CheckSeverity.success
                  : CheckSeverity.warning,
              details: analysis.summary,
            ));
          } catch (e) {
            Logger.warning('AI analysis failed: $e');
          }
        }
      }
    } catch (e) {
      Logger.error('PDF processing failed: $e');
      checks.add(ValidationCheck(
        name: 'Content Processing',
        passed: false,
        message: 'Error processing PDF: ${e.toString()}',
        severity: CheckSeverity.warning,
      ));
    }

    return ValidationResult(
      isValid: !hasErrors,
      checks: checks,
      qualityScore: qualityScore,
      suggestedPrice: _calculateNoteSuggestedPrice(fileSize, qualityScore),
      canPublish: !hasErrors,
      summary: hasErrors
          ? 'Please fix the issues above before publishing'
          : 'Your note is ready to publish!',
    );
  }

  ValidationCheck _validateFileSize(int bytes) {
    if (bytes > maxNoteFileSize) {
      final sizeMB = bytes / (1024 * 1024);
      return ValidationCheck(
        name: 'File Size',
        passed: false,
        message: 'File too large (${sizeMB.toStringAsFixed(1)} MB). Max: 50 MB',
        severity: CheckSeverity.error,
      );
    }
    if (bytes < 1024) {
      return ValidationCheck(
        name: 'File Size',
        passed: false,
        message: 'File too small. Minimum useful size expected.',
        severity: CheckSeverity.warning,
      );
    }
    return ValidationCheck(
      name: 'File Size',
      passed: true,
      message: 'File size OK ✓',
      severity: CheckSeverity.success,
    );
  }

  ValidationCheck _validateFileType(String path) {
    final ext = path.split('.').last.toLowerCase();
    final allowedTypes = ['pdf', 'doc', 'docx', 'txt', 'md'];

    if (!allowedTypes.contains(ext)) {
      return ValidationCheck(
        name: 'File Type',
        passed: false,
        message: 'Unsupported file type: .$ext',
        severity: CheckSeverity.error,
        details: 'Allowed: ${allowedTypes.join(', ')}',
      );
    }
    return ValidationCheck(
      name: 'File Type',
      passed: true,
      message: 'File type supported ✓',
      severity: CheckSeverity.success,
    );
  }

  ValidationCheck _validateWordCount(int wordCount) {
    if (wordCount < minNoteWordCount) {
      return ValidationCheck(
        name: 'Content Length',
        passed: false,
        message: 'Not enough content ($wordCount words). Min: $minNoteWordCount',
        severity: CheckSeverity.error,
      );
    }
    return ValidationCheck(
      name: 'Content Length',
      passed: true,
      message: '$wordCount words ✓',
      severity: CheckSeverity.success,
    );
  }

  // ============================================================================
  // PRICING SUGGESTIONS
  // ============================================================================

  int _calculateSuggestedPrice(int cardCount, double qualityScore) {
    // Base: 5 LP per card
    int base = cardCount * 5;

    // Quality multiplier
    if (qualityScore >= 85) return (base * 2.0).round().clamp(100, 5000);
    if (qualityScore >= 75) return (base * 1.5).round().clamp(100, 4000);
    if (qualityScore >= 65) return (base * 1.2).round().clamp(100, 3000);
    return base.clamp(50, 2000);
  }

  int _calculateNoteSuggestedPrice(int fileSize, double qualityScore) {
    // Base on file size (rough page estimate)
    final estimatedPages = (fileSize / 50000).clamp(1, 100).toInt();
    int base = estimatedPages * 30;

    // Quality multiplier
    if (qualityScore >= 85) return (base * 2.0).round().clamp(100, 10000);
    if (qualityScore >= 75) return (base * 1.5).round().clamp(100, 7500);
    if (qualityScore >= 65) return (base * 1.2).round().clamp(100, 5000);
    return base.clamp(50, 3000);
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Severity level for validation checks
enum CheckSeverity {
  success,
  info,
  warning,
  error,
}

/// Individual validation check result
class ValidationCheck {
  final String name;
  final bool passed;
  final String message;
  final CheckSeverity severity;
  final String? details;

  ValidationCheck({
    required this.name,
    required this.passed,
    required this.message,
    required this.severity,
    this.details,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'passed': passed,
      'message': message,
      'severity': severity.name,
      'details': details,
    };
  }
}

/// Complete validation result
class ValidationResult {
  final bool isValid;
  final List<ValidationCheck> checks;
  final double qualityScore;
  final int? suggestedPrice;
  final bool canPublish;
  final String summary;

  ValidationResult({
    required this.isValid,
    required this.checks,
    required this.qualityScore,
    this.suggestedPrice,
    required this.canPublish,
    required this.summary,
  });

  /// Get counts by severity
  int get errorCount => checks.where((c) => c.severity == CheckSeverity.error).length;
  int get warningCount => checks.where((c) => c.severity == CheckSeverity.warning).length;
  int get successCount => checks.where((c) => c.severity == CheckSeverity.success).length;

  Map<String, dynamic> toMap() {
    return {
      'isValid': isValid,
      'checks': checks.map((c) => c.toMap()).toList(),
      'qualityScore': qualityScore,
      'suggestedPrice': suggestedPrice,
      'canPublish': canPublish,
      'summary': summary,
    };
  }
}

