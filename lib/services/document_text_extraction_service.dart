import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    as mlkit;
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../utils/logger.dart';

/// Service for extracting text from various document formats
/// Supports: PDF, TXT, JPG, JPEG, PNG
class DocumentTextExtractionService {
  factory DocumentTextExtractionService() => _instance;
  DocumentTextExtractionService._internal();
  static final DocumentTextExtractionService _instance =
      DocumentTextExtractionService._internal();

  final mlkit.TextRecognizer _textRecognizer = mlkit.TextRecognizer();

  /// Extract text from a document file
  /// Automatically detects file type and uses appropriate extraction method
  Future<String> extractText(File file) async {
    try {
      final extension = file.path.split('.').last.toLowerCase();

      switch (extension) {
        case 'pdf':
          return await _extractTextFromPDF(file);
        case 'txt':
          return await _extractTextFromTxt(file);
        case 'jpg':
        case 'jpeg':
        case 'png':
          return await _extractTextFromImage(file);
        default:
          throw UnsupportedError(
              'Unsupported file type: $extension. Supported formats: PDF, TXT, JPG, PNG');
      }
    } catch (e) {
      Logger.error('Error extracting text from file: $e');
      rethrow;
    }
  }

  /// Extract text from PDF file
  Future<String> _extractTextFromPDF(File file) async {
    try {
      // Load the PDF document from file
      final PdfDocument document =
          PdfDocument(inputBytes: await file.readAsBytes());

      // Create a text extractor
      final PdfTextExtractor extractor = PdfTextExtractor(document);

      // Extract text from all pages
      final String extractedText = extractor.extractText();

      // Dispose the document
      document.dispose();

      if (extractedText.trim().isEmpty) {
        throw Exception(
            'No text could be extracted from PDF. The file may contain only images or be corrupted.');
      }

      Logger.info(
          'Successfully extracted ${extractedText.length} characters from PDF');
      return extractedText;
    } catch (e) {
      Logger.error('Error extracting text from PDF: $e');
      throw Exception('Failed to extract text from PDF: $e');
    }
  }

  /// Extract text from plain text file
  Future<String> _extractTextFromTxt(File file) async {
    try {
      final String content = await file.readAsString();

      if (content.isEmpty) {
        throw Exception('Text file is empty');
      }

      Logger.info(
          'Successfully extracted ${content.length} characters from TXT file');
      return content;
    } catch (e) {
      Logger.error('Error reading text file: $e');
      throw Exception('Failed to read text file: $e');
    }
  }

  /// Extract text from image using OCR (Optical Character Recognition)
  Future<String> _extractTextFromImage(File file) async {
    try {
      final mlkit.InputImage inputImage = mlkit.InputImage.fromFile(file);
      final mlkit.RecognizedText recognizedText =
          await _textRecognizer.processImage(inputImage);

      // Extract all text blocks
      final StringBuffer extractedText = StringBuffer();

      for (mlkit.TextBlock block in recognizedText.blocks) {
        for (mlkit.TextLine line in block.lines) {
          extractedText.writeln(line.text);
        }
      }

      final String result = extractedText.toString().trim();

      if (result.isEmpty) {
        throw Exception(
            'No text could be recognized in the image. The image may be too blurry, too small, or contain no text.');
      }

      Logger.info(
          'Successfully extracted ${result.length} characters from image using OCR');
      return result;
    } catch (e) {
      Logger.error('Error extracting text from image: $e');
      throw Exception('Failed to extract text from image: $e');
    }
  }

  /// Extract text with metadata (page numbers, sections, etc.)
  /// Returns a structured result with additional information
  Future<ExtractionResult> extractTextWithMetadata(File file) async {
    try {
      final extension = file.path.split('.').last.toLowerCase();
      final String text = await extractText(file);
      final DateTime extractedAt = DateTime.now();

      // Get file info
      final int fileSize = await file.length();
      final DateTime fileModified = await file.lastModified();

      int pageCount = 1;
      String fileType = extension.toUpperCase();

      // Get page count for PDFs
      if (extension == 'pdf') {
        try {
          final PdfDocument doc =
              PdfDocument(inputBytes: await file.readAsBytes());
          pageCount = doc.pages.count;
          doc.dispose();
        } catch (e) {
          Logger.warning('Could not get PDF page count: $e');
        }
      }

      return ExtractionResult(
        text: text,
        fileName: file.path.split('/').last,
        fileType: fileType,
        fileSize: fileSize,
        pageCount: pageCount,
        extractedAt: extractedAt,
        fileModified: fileModified,
        characterCount: text.length,
        wordCount: _countWords(text),
        lineCount: _countLines(text),
      );
    } catch (e) {
      Logger.error('Error extracting text with metadata: $e');
      rethrow;
    }
  }

  /// Count words in text
  int _countWords(String text) {
    return text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).length;
  }

  /// Count lines in text
  int _countLines(String text) {
    return text.split('\n').where((line) => line.trim().isNotEmpty).length;
  }

  /// Validate if file is supported
  bool isSupportedFile(File file) {
    final extension = file.path.split('.').last.toLowerCase();
    return ['pdf', 'txt', 'jpg', 'jpeg', 'png'].contains(extension);
  }

  /// Get supported file extensions
  List<String> getSupportedExtensions() {
    return ['pdf', 'txt', 'jpg', 'jpeg', 'png'];
  }

  /// Cleanup resources
  void dispose() {
    _textRecognizer.close();
  }
}

/// Result of text extraction with metadata
class ExtractionResult {
  const ExtractionResult({
    required this.text,
    required this.fileName,
    required this.fileType,
    required this.fileSize,
    required this.pageCount,
    required this.extractedAt,
    required this.fileModified,
    required this.characterCount,
    required this.wordCount,
    required this.lineCount,
  });

  final String text;
  final String fileName;
  final String fileType;
  final int fileSize;
  final int pageCount;
  final DateTime extractedAt;
  final DateTime fileModified;
  final int characterCount;
  final int wordCount;
  final int lineCount;

  /// Convert to map for storage
  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'fileName': fileName,
      'fileType': fileType,
      'fileSize': fileSize,
      'pageCount': pageCount,
      'extractedAt': extractedAt.toIso8601String(),
      'fileModified': fileModified.toIso8601String(),
      'characterCount': characterCount,
      'wordCount': wordCount,
      'lineCount': lineCount,
    };
  }

  /// Create from map
  factory ExtractionResult.fromMap(Map<String, dynamic> map) {
    return ExtractionResult(
      text: map['text'] ?? '',
      fileName: map['fileName'] ?? '',
      fileType: map['fileType'] ?? '',
      fileSize: map['fileSize'] ?? 0,
      pageCount: map['pageCount'] ?? 1,
      extractedAt: DateTime.parse(
          map['extractedAt'] ?? DateTime.now().toIso8601String()),
      fileModified: DateTime.parse(
          map['fileModified'] ?? DateTime.now().toIso8601String()),
      characterCount: map['characterCount'] ?? 0,
      wordCount: map['wordCount'] ?? 0,
      lineCount: map['lineCount'] ?? 0,
    );
  }

  /// Get formatted file size
  String getFormattedFileSize() {
    if (fileSize < 1024) {
      return '$fileSize B';
    } else if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(2)} KB';
    } else {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
  }

  /// Get summary string
  String getSummary() {
    return '''
File: $fileName ($fileType)
Size: ${getFormattedFileSize()}
Pages: $pageCount
Words: $wordCount
Lines: $lineCount
Characters: $characterCount
Extracted: ${extractedAt.toString()}
''';
  }
}
