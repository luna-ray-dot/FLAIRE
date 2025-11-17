import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Service for extracting text from various document formats
/// Supports: PDF, DOCX, TXT, MD
class DocumentExtractionService {
  factory DocumentExtractionService() => _instance;
  DocumentExtractionService._internal();
  static final DocumentExtractionService _instance =
      DocumentExtractionService._internal();

  /// Pick a document file and extract its text content
  Future<DocumentResult?> pickAndExtractDocument() async {
    try {
      // Pick file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'md'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        return null;
      }

      final file = result.files.first;
      final filePath = file.path;

      if (filePath == null) {
        throw Exception('File path is null');
      }

      // Use extractFromFile to do the actual extraction
      return await extractFromFile(File(filePath));
    } catch (e) {
      debugPrint('❌ Document extraction error: $e');
      rethrow;
    }
  }

  /// Extract text from a File object
  Future<DocumentResult> extractFromFile(File file) async {
    try {
      final filePath = file.path;
      final fileName = filePath.split('/').last;
      final extension = fileName.split('.').last.toLowerCase();
      final fileSize = await file.length();

      // Extract text based on file type
      String extractedText;

      switch (extension) {
        case 'txt':
        case 'md':
          extractedText = await _extractFromTextFile(filePath);
          break;
        case 'pdf':
          extractedText = await _extractFromPDF(filePath);
          break;
        case 'doc':
        case 'docx':
          extractedText = await _extractFromDOCX(filePath);
          break;
        default:
          throw Exception('Unsupported file type: $extension');
      }

      return DocumentResult(
        fileName: fileName,
        filePath: filePath,
        fileSize: fileSize,
        fileType: extension,
        extractedText: extractedText,
        wordCount: _countWords(extractedText),
        characterCount: extractedText.length,
      );
    } catch (e) {
      debugPrint('❌ Document extraction error: $e');
      rethrow;
    }
  }

  /// Extract text from plain text files (TXT, MD)
  Future<String> _extractFromTextFile(String filePath) async {
    final file = File(filePath);
    return await file.readAsString();
  }

  /// Extract text from PDF files
  /// Note: This is a simplified implementation. For production, use a proper PDF parsing library
  Future<String> _extractFromPDF(String filePath) async {
    try {
      final file = File(filePath);
      final bytes = await file.readAsBytes();

      // Simple text extraction from PDF
      // For production, integrate pdf_text package or similar
      final pdfString = String.fromCharCodes(bytes);

      // Extract text between stream objects
      final textPattern = RegExp(r'stream\s*(.*?)\s*endstream', dotAll: true);
      final matches = textPattern.allMatches(pdfString);

      final buffer = StringBuffer();
      for (final match in matches) {
        final content = match.group(1) ?? '';
        // Remove binary data and keep readable text
        final readable = content.replaceAll(RegExp(r'[^\x20-\x7E\n\r]'), '');
        if (readable.trim().isNotEmpty) {
          buffer.writeln(readable.trim());
        }
      }

      String result = buffer.toString().trim();

      // If extraction failed, try alternative method
      if (result.isEmpty || result.length < 100) {
        // Try to extract any readable text
        result = pdfString.replaceAll(RegExp(r'[^\x20-\x7E\n\r]'), ' ');
        result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
      }

      return result.isEmpty
          ? 'Unable to extract text from PDF. Please try a different format or use OCR.'
          : result;
    } catch (e) {
      debugPrint('⚠️  PDF extraction error: $e');
      return 'Error extracting PDF content. Please try a text-based PDF or convert to TXT format.';
    }
  }

  /// Extract text from DOCX files
  /// Note: This is a simplified implementation. For production, use docx package
  Future<String> _extractFromDOCX(String filePath) async {
    try {
      final file = File(filePath);

      // DOCX is a ZIP file containing XML files
      // For basic extraction, try to read as text
      final bytes = await file.readAsBytes();
      final content = String.fromCharCodes(bytes);

      // Try to extract text from XML structure
      final textPattern = RegExp(r'<w:t[^>]*>(.*?)</w:t>', dotAll: true);
      final matches = textPattern.allMatches(content);

      final buffer = StringBuffer();
      for (final match in matches) {
        final text = match.group(1) ?? '';
        if (text.trim().isNotEmpty) {
          buffer.write(text);
          buffer.write(' ');
        }
      }

      String result = buffer.toString().trim();

      // If extraction failed, try alternative method
      if (result.isEmpty || result.length < 50) {
        result = content.replaceAll(RegExp(r'[^\x20-\x7E\n\r]'), ' ');
        result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
      }

      return result.isEmpty
          ? 'Unable to extract text from DOCX. Please try saving as TXT format.'
          : result;
    } catch (e) {
      debugPrint('⚠️  DOCX extraction error: $e');
      return 'Error extracting DOCX content. Please save as TXT format and try again.';
    }
  }

  /// Count words in text
  int _countWords(String text) {
    if (text.isEmpty) return 0;
    return text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }

  /// Validate if text is sufficient for question generation
  bool validateTextForQuestions(String text, {int minWords = 100}) {
    final wordCount = _countWords(text);
    return wordCount >= minWords;
  }

  /// Get estimated question count from text
  int estimateQuestionCount(String text) {
    final wordCount = _countWords(text);
    // Roughly 1 question per 150-200 words
    return (wordCount / 175).floor().clamp(1, 50);
  }
}

/// Result of document extraction
class DocumentResult {
  final String fileName;
  final String filePath;
  final int fileSize;
  final String fileType;
  final String extractedText;
  final int wordCount;
  final int characterCount;

  DocumentResult({
    required this.fileName,
    required this.filePath,
    required this.fileSize,
    required this.fileType,
    required this.extractedText,
    required this.wordCount,
    required this.characterCount,
  });

  /// Get human-readable file size
  String get fileSizeFormatted {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Alias for extractedText (for convenience)
  String get text => extractedText;

  @override
  String toString() {
    return '''
Document: $fileName
Type: $fileType
Size: $fileSizeFormatted
Words: $wordCount
Characters: $characterCount
''';
  }
}
