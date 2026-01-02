import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../utils/logger.dart';

/// PDF Text Extraction Service
///
/// Extracts text content from PDF files for quality analysis.
/// Uses multiple extraction strategies for robustness.
class PDFTextExtractionService {
  factory PDFTextExtractionService() => _instance;
  PDFTextExtractionService._internal();
  static final PDFTextExtractionService _instance =
      PDFTextExtractionService._internal();

  /// Extract text from a PDF file
  ///
  /// Returns extracted text content along with metadata.
  Future<PDFExtractionResult> extractFromFile(File file) async {
    try {
      Logger.info('Starting PDF text extraction: ${file.path}');

      final bytes = await file.readAsBytes();
      return extractFromBytes(bytes);
    } catch (e) {
      Logger.error('PDF extraction from file failed: $e');
      return PDFExtractionResult.failed(
        error: 'Failed to read PDF file: $e',
      );
    }
  }

  /// Extract text from PDF bytes
  Future<PDFExtractionResult> extractFromBytes(Uint8List bytes) async {
    try {
      // Validate PDF header
      if (!_isPDFValid(bytes)) {
        return PDFExtractionResult.failed(
          error: 'Invalid PDF file format',
        );
      }

      // Use compute for CPU-intensive work
      final result = await compute(_extractPDFText, bytes);

      return result;
    } catch (e) {
      Logger.error('PDF extraction from bytes failed: $e');
      return PDFExtractionResult.failed(
        error: 'Failed to extract text from PDF: $e',
      );
    }
  }

  /// Validate PDF file format
  bool _isPDFValid(Uint8List bytes) {
    if (bytes.length < 5) return false;

    // Check for PDF magic number (%PDF-)
    final header = String.fromCharCodes(bytes.take(5));
    return header == '%PDF-';
  }

  /// Static function for compute isolate - extracts text from PDF
  static PDFExtractionResult _extractPDFText(Uint8List bytes) {
    try {
      final pdfContent = String.fromCharCodes(
          bytes, 0, bytes.length > 100000 ? 100000 : bytes.length);

      final extractedText = StringBuffer();
      int pageCount = 0;
      int wordCount = 0;
      final sections = <String>[];

      // Strategy 1: Extract text between stream/endstream markers
      final streamRegex =
          RegExp(r'stream\s*(.*?)\s*endstream', multiLine: true, dotAll: true);

      for (final match in streamRegex.allMatches(pdfContent)) {
        final streamContent = match.group(1) ?? '';

        // Try to extract readable text from stream
        final textContent = _extractReadableText(streamContent);
        if (textContent.isNotEmpty && textContent.length > 10) {
          extractedText.writeln(textContent);
        }
      }

      // Strategy 2: Extract text from BT/ET text blocks
      final textBlockRegex =
          RegExp(r'BT\s*(.*?)\s*ET', multiLine: true, dotAll: true);

      for (final match in textBlockRegex.allMatches(pdfContent)) {
        final blockContent = match.group(1) ?? '';

        // Extract text from Tj/TJ operators
        final tjRegex = RegExp(r'\[(.*?)\]\s*TJ|\((.*?)\)\s*Tj');
        for (final tjMatch in tjRegex.allMatches(blockContent)) {
          final text = tjMatch.group(1) ?? tjMatch.group(2) ?? '';
          final cleanText = _cleanPDFText(text);
          if (cleanText.isNotEmpty) {
            extractedText.write(cleanText);
            extractedText.write(' ');
          }
        }
      }

      // Strategy 3: Simple text pattern extraction
      final simpleTextRegex = RegExp(r'\(((?:[^()\\]|\\.)+)\)');
      for (final match in simpleTextRegex.allMatches(pdfContent)) {
        final text = match.group(1) ?? '';
        if (_isLikelyReadableText(text)) {
          extractedText.write(_cleanPDFText(text));
          extractedText.write(' ');
        }
      }

      // Count pages (look for /Page or /Pages objects)
      final pageCountMatch = RegExp(r'/Count\s+(\d+)').firstMatch(pdfContent);
      if (pageCountMatch != null) {
        pageCount = int.tryParse(pageCountMatch.group(1) ?? '0') ?? 0;
      }

      // Fallback page count from /Page occurrences
      if (pageCount == 0) {
        pageCount = RegExp(r'/Type\s*/Page\b').allMatches(pdfContent).length;
      }
      if (pageCount == 0) pageCount = 1;

      // Get final text
      final finalText = extractedText.toString().trim();

      // Clean up the extracted text
      final cleanedText = _postProcessText(finalText);

      // Count words
      wordCount =
          cleanedText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

      // Try to identify sections/headings
      final headingRegex = RegExp(r'^[A-Z][A-Za-z\s]{2,50}$', multiLine: true);
      for (final match in headingRegex.allMatches(cleanedText)) {
        final heading = match.group(0)?.trim() ?? '';
        if (heading.length > 3 && heading.length < 50) {
          sections.add(heading);
        }
      }

      Logger.info(
          'PDF extraction complete: $wordCount words, $pageCount pages, ${sections.length} sections');

      return PDFExtractionResult(
        text: cleanedText,
        pageCount: pageCount,
        wordCount: wordCount,
        sections: sections.take(20).toList(),
        isSuccess: cleanedText.length > 50,
        confidence: _calculateConfidence(cleanedText),
      );
    } catch (e) {
      return PDFExtractionResult.failed(
        error: 'Extraction error: $e',
      );
    }
  }

  /// Extract readable text from stream content
  static String _extractReadableText(String content) {
    // Look for ASCII readable portions
    final readable = StringBuffer();

    for (int i = 0; i < content.length; i++) {
      final code = content.codeUnitAt(i);
      // Keep printable ASCII characters
      if (code >= 32 && code <= 126) {
        readable.writeCharCode(code);
      } else if (code == 10 || code == 13) {
        readable.write(' ');
      }
    }

    return readable.toString().trim();
  }

  /// Clean extracted PDF text
  static String _cleanPDFText(String text) {
    return text
        // Remove escape sequences
        .replaceAll(RegExp(r'\\[nrtbf]'), ' ')
        // Remove hex codes
        .replaceAll(RegExp(r'\\[0-9]{1,3}'), '')
        // Remove PDF operators that might have slipped through
        .replaceAll(RegExp(r'\b(Tf|Td|Tm|TD|TL|Tw|Tc|Tz|TJ|Tj)\b'), '')
        // Remove numbers that are clearly formatting
        .replaceAll(RegExp(r'-?\d+\.\d+ -?\d+\.\d+ -?\d+\.\d+'), '')
        // Clean up whitespace
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Check if text is likely readable content
  static bool _isLikelyReadableText(String text) {
    if (text.length < 3) return false;

    // Count letter characters
    final letters =
        text.split('').where((c) => RegExp(r'[a-zA-Z]').hasMatch(c)).length;

    // At least 50% should be letters for readable text
    return letters / text.length > 0.5;
  }

  /// Post-process extracted text
  static String _postProcessText(String text) {
    return text
        // Normalize whitespace
        .replaceAll(RegExp(r'\s+'), ' ')
        // Remove very long runs of single characters (likely encoding artifacts)
        .replaceAll(RegExp(r'(.)\1{5,}'), ' ')
        // Remove isolated single characters
        .replaceAll(RegExp(r'\s[a-zA-Z]\s'), ' ')
        // Clean up punctuation spacing
        .replaceAll(RegExp(r'\s+([.,;:!?])'), r'$1')
        // Remove extra spaces
        .replaceAll(RegExp(r'  +'), ' ')
        .trim();
  }

  /// Calculate extraction confidence based on text quality
  static double _calculateConfidence(String text) {
    if (text.isEmpty) return 0.0;

    double confidence = 0.5; // Base confidence

    // Length bonus
    if (text.length > 1000) confidence += 0.1;
    if (text.length > 5000) confidence += 0.1;

    // Word formation check
    final words = text.split(RegExp(r'\s+'));
    final validWords = words
        .where((w) =>
            w.length >= 2 &&
            w.length <= 30 &&
            RegExp(r'^[a-zA-Z]+$').hasMatch(w))
        .length;

    final wordRatio = validWords / (words.isEmpty ? 1 : words.length);
    confidence += wordRatio * 0.2;

    // Punctuation check (should have some)
    final hasPunctuation = RegExp(r'[.,;:!?]').hasMatch(text);
    if (hasPunctuation) confidence += 0.1;

    return confidence.clamp(0.0, 1.0);
  }

  /// Get estimated quality metrics from extracted text
  PDFQualityMetrics getQualityMetrics(PDFExtractionResult result) {
    if (!result.isSuccess) {
      return PDFQualityMetrics.empty();
    }

    // Calculate metrics
    final avgWordLength =
        result.wordCount > 0 ? result.text.length / result.wordCount : 0.0;

    // Sentence count (approximate)
    final sentenceCount = RegExp(r'[.!?]').allMatches(result.text).length;

    // Vocabulary diversity (unique words / total words)
    final words = result.text.toLowerCase().split(RegExp(r'\s+'));
    final uniqueWords = words.toSet();
    final diversity =
        words.isNotEmpty ? uniqueWords.length / words.length : 0.0;

    return PDFQualityMetrics(
      wordCount: result.wordCount,
      pageCount: result.pageCount,
      sentenceCount: sentenceCount,
      avgWordLength: avgWordLength,
      vocabularyDiversity: diversity,
      sectionCount: result.sections.length,
      extractionConfidence: result.confidence,
    );
  }
}

/// Result of PDF text extraction
class PDFExtractionResult {
  final String text;
  final int pageCount;
  final int wordCount;
  final List<String> sections;
  final bool isSuccess;
  final double confidence;
  final String? error;

  PDFExtractionResult({
    required this.text,
    required this.pageCount,
    required this.wordCount,
    required this.sections,
    required this.isSuccess,
    required this.confidence,
    this.error,
  });

  factory PDFExtractionResult.failed({required String error}) {
    return PDFExtractionResult(
      text: '',
      pageCount: 0,
      wordCount: 0,
      sections: [],
      isSuccess: false,
      confidence: 0.0,
      error: error,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'pageCount': pageCount,
      'wordCount': wordCount,
      'sections': sections,
      'isSuccess': isSuccess,
      'confidence': confidence,
      'error': error,
    };
  }
}

/// Quality metrics derived from PDF extraction
class PDFQualityMetrics {
  final int wordCount;
  final int pageCount;
  final int sentenceCount;
  final double avgWordLength;
  final double vocabularyDiversity;
  final int sectionCount;
  final double extractionConfidence;

  PDFQualityMetrics({
    required this.wordCount,
    required this.pageCount,
    required this.sentenceCount,
    required this.avgWordLength,
    required this.vocabularyDiversity,
    required this.sectionCount,
    required this.extractionConfidence,
  });

  factory PDFQualityMetrics.empty() {
    return PDFQualityMetrics(
      wordCount: 0,
      pageCount: 0,
      sentenceCount: 0,
      avgWordLength: 0,
      vocabularyDiversity: 0,
      sectionCount: 0,
      extractionConfidence: 0,
    );
  }

  /// Estimate overall quality score (0-100)
  double get estimatedQualityScore {
    double score = 50.0;

    // Word count bonus
    if (wordCount >= 5000) {
      score += 15;
    } else if (wordCount >= 2000) {
      score += 10;
    } else if (wordCount >= 1000) {
      score += 5;
    }

    // Page count bonus
    if (pageCount >= 20) {
      score += 10;
    } else if (pageCount >= 10) {
      score += 5;
    }

    // Vocabulary diversity bonus
    if (vocabularyDiversity >= 0.6) {
      score += 10;
    } else if (vocabularyDiversity >= 0.4) {
      score += 5;
    }

    // Section count bonus
    if (sectionCount >= 5) {
      score += 5;
    }

    // Confidence penalty
    if (extractionConfidence < 0.5) {
      score -= 10;
    }

    return score.clamp(0, 100);
  }

  Map<String, dynamic> toMap() {
    return {
      'wordCount': wordCount,
      'pageCount': pageCount,
      'sentenceCount': sentenceCount,
      'avgWordLength': avgWordLength,
      'vocabularyDiversity': vocabularyDiversity,
      'sectionCount': sectionCount,
      'extractionConfidence': extractionConfidence,
      'estimatedQualityScore': estimatedQualityScore,
    };
  }
}
