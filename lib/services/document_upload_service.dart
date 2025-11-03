import 'dart:io';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;
import 'package:hive/hive.dart';
import 'package:crypto/crypto.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';

/// Document processing progress callback
typedef ProgressCallback = void Function(double progress, String message);

/// Document types supported for upload and processing
enum DocumentType {
  pdf,
  docx,
  doc,
  txt,
  pptx,
  unknown,
}

/// Processed document result
class ProcessedDocument {
  final String originalFileName;
  final DocumentType type;
  final String extractedText;
  final int pageCount;
  final int wordCount;
  final List<String> chapters;
  final Map<String, dynamic> metadata;
  final DateTime processedAt;

  ProcessedDocument({
    required this.originalFileName,
    required this.type,
    required this.extractedText,
    required this.pageCount,
    required this.wordCount,
    required this.chapters,
    required this.metadata,
    required this.processedAt,
  });

  Map<String, dynamic> toJson() => {
        'originalFileName': originalFileName,
        'type': type.name,
        'extractedText': extractedText,
        'pageCount': pageCount,
        'wordCount': wordCount,
        'chapters': chapters,
        'metadata': metadata,
        'processedAt': processedAt.toIso8601String(),
      };

  factory ProcessedDocument.fromJson(Map<String, dynamic> json) {
    return ProcessedDocument(
      originalFileName: json['originalFileName'] as String,
      type: DocumentType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => DocumentType.unknown,
      ),
      extractedText: json['extractedText'] as String,
      pageCount: json['pageCount'] as int,
      wordCount: json['wordCount'] as int,
      chapters: List<String>.from(json['chapters'] as List),
      metadata: json['metadata'] as Map<String, dynamic>,
      processedAt: DateTime.parse(json['processedAt'] as String),
    );
  }
}

/// Comprehensive document upload and processing service
/// Supports PDF text extraction (PDF.co) and DOCX conversion (CloudConvert)
class DocumentUploadService {
  static final DocumentUploadService _instance =
      DocumentUploadService._internal();
  factory DocumentUploadService() => _instance;
  DocumentUploadService._internal();

  // API clients
  late final Dio _dio;

  // Cache for processed documents
  Box<String>? _cacheBox;
  static const String _cacheBoxName = 'document_cache';

  // Retry configuration
  static const int _maxRetries = 3;
  static const Duration _retryDelay = Duration(seconds: 2);

  // API endpoints
  static const String _pdfCoBaseUrl = 'https://api.pdf.co/v1';
  static const String _cloudConvertBaseUrl = 'https://api.cloudconvert.com/v2';

  // Configuration
  late final String? _pdfCoApiKey;
  late final String? _cloudConvertApiKey;
  bool _isInitialized = false;

  /// Initialize the service
  Future<void> initialize() async {
    if (_isInitialized) return;

    _pdfCoApiKey = EnvironmentConfig.pdfCoApiKey;
    _cloudConvertApiKey = EnvironmentConfig.cloudConvertApiKey;

    _dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout:
          const Duration(minutes: 5), // Long timeout for large files
      headers: {
        'Content-Type': 'application/json',
      },
    ));

    // Initialize cache
    try {
      _cacheBox = await Hive.openBox<String>(_cacheBoxName);
      Logger.info('✅ Document cache initialized');
    } catch (e) {
      Logger.error('⚠️ Failed to open cache box, caching disabled', null, e);
    }

    _isInitialized = true;
    Logger.info('✅ DocumentUploadService initialized');
    Logger.info(
        '   PDF.co: ${_pdfCoApiKey != null ? "✅ Available" : "❌ Not configured"}');
    Logger.info(
        '   CloudConvert: ${_cloudConvertApiKey != null ? "✅ Available" : "❌ Not configured"}');
  }

  /// Check if PDF extraction is available
  bool get isPdfExtractionAvailable =>
      _pdfCoApiKey != null && _pdfCoApiKey!.isNotEmpty;

  /// Check if DOCX conversion is available
  bool get isDocxConversionAvailable =>
      _cloudConvertApiKey != null && _cloudConvertApiKey!.isNotEmpty;

  /// Get document type from file extension
  DocumentType getDocumentType(String fileName) {
    final ext = path.extension(fileName).toLowerCase();

    switch (ext) {
      case '.pdf':
        return DocumentType.pdf;
      case '.docx':
        return DocumentType.docx;
      case '.doc':
        return DocumentType.doc;
      case '.txt':
        return DocumentType.txt;
      case '.pptx':
        return DocumentType.pptx;
      default:
        return DocumentType.unknown;
    }
  }

  /// Process a document (upload and extract text)
  ///
  /// [file] - The document file to process
  /// [onProgress] - Optional callback for progress updates
  /// [useCache] - Whether to use cached results (default: true)
  /// [forceOCR] - Force OCR even if text extraction works (for scanned PDFs)
  Future<ProcessedDocument> processDocument(
    File file, {
    ProgressCallback? onProgress,
    bool useCache = true,
    bool forceOCR = false,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    final fileName = path.basename(file.path);
    final docType = getDocumentType(fileName);

    Logger.info('📄 Processing document: $fileName (type: ${docType.name})');
    onProgress?.call(0.1, 'Validating file...');

    // Check cache first
    if (useCache && _cacheBox != null) {
      final cacheKey = await _getCacheKey(file);
      final cachedJson = _cacheBox!.get(cacheKey);

      if (cachedJson != null) {
        Logger.info('✅ Using cached result for: $fileName');
        onProgress?.call(1.0, 'Loaded from cache');
        return ProcessedDocument.fromJson(jsonDecode(cachedJson));
      }
    }

    try {
      String extractedText;
      int pageCount = 1;

      onProgress?.call(0.2, 'Processing document...');

      switch (docType) {
        case DocumentType.pdf:
          if (!isPdfExtractionAvailable) {
            throw Exception(
                'PDF extraction not available. PDF_CO_API_KEY not configured. '
                'Get your API key from https://app.pdf.co/api-keys');
          }

          onProgress?.call(0.3, 'Extracting text from PDF...');

          // Try standard text extraction first
          Map<String, dynamic> pdfResult;
          try {
            pdfResult = await _extractTextFromPdfWithRetry(file,
                onProgress: onProgress);
            extractedText = pdfResult['text'] as String;
            pageCount = pdfResult['pageCount'] as int;

            // If text is very short or empty, might be scanned - try OCR
            if (forceOCR || extractedText.trim().length < 100) {
              Logger.info('⚠️ Low text content detected, attempting OCR...');
              onProgress?.call(0.5, 'Running OCR (this may take a while)...');
              pdfResult =
                  await _extractTextWithOCR(file, onProgress: onProgress);
              extractedText = pdfResult['text'] as String;
              pageCount = pdfResult['pageCount'] as int;
            }
          } catch (e) {
            Logger.error(
                '❌ Standard extraction failed, trying OCR...', null, e);
            onProgress?.call(0.5, 'Trying OCR extraction...');
            pdfResult = await _extractTextWithOCR(file, onProgress: onProgress);
            extractedText = pdfResult['text'] as String;
            pageCount = pdfResult['pageCount'] as int;
          }
          break;

        case DocumentType.docx:
        case DocumentType.doc:
          if (!isDocxConversionAvailable) {
            throw Exception(
                'DOCX conversion not available. CLOUDCONVERT_API_KEY not configured. '
                'Get your API key from https://cloudconvert.com/dashboard/api/v2/keys');
          }

          onProgress?.call(0.3, 'Converting DOCX to PDF...');

          // Convert to PDF first, then extract text
          final convertedPdf =
              await _convertDocxToPdfWithRetry(file, onProgress: onProgress);

          onProgress?.call(0.7, 'Extracting text from converted PDF...');
          final pdfResult = await _extractTextFromPdfWithRetry(convertedPdf,
              onProgress: onProgress);
          extractedText = pdfResult['text'] as String;
          pageCount = pdfResult['pageCount'] as int;

          // Clean up temp file
          try {
            await convertedPdf.delete();
          } catch (e) {
            Logger.error('Failed to delete temp file', null, e);
          }
          break;

        case DocumentType.txt:
          onProgress?.call(0.5, 'Reading text file...');
          extractedText = await file.readAsString();
          pageCount = 1;
          break;

        case DocumentType.pptx:
          // For now, PPTX not supported - would need additional service
          throw Exception(
              'PowerPoint files not yet supported. Please convert to PDF first.');

        case DocumentType.unknown:
          throw Exception(
              'Unsupported file type. Supported: PDF, DOCX, DOC, TXT');
      }

      onProgress?.call(0.8, 'Analyzing document...');

      // Process extracted text
      final wordCount = _countWords(extractedText);
      final chapters = _extractChapters(extractedText);
      final metadata = _extractMetadata(extractedText);

      final result = ProcessedDocument(
        originalFileName: fileName,
        type: docType,
        extractedText: extractedText,
        pageCount: pageCount,
        wordCount: wordCount,
        chapters: chapters,
        metadata: metadata,
        processedAt: DateTime.now(),
      );

      // Cache the result
      if (_cacheBox != null) {
        try {
          final cacheKey = await _getCacheKey(file);
          await _cacheBox!.put(cacheKey, jsonEncode(result.toJson()));
          Logger.info('✅ Document cached successfully');
        } catch (e) {
          Logger.error('Failed to cache document', null, e);
        }
      }

      onProgress?.call(1.0, 'Processing complete!');

      Logger.info('✅ Document processed successfully:');
      Logger.info('   Pages: $pageCount');
      Logger.info('   Words: $wordCount');
      Logger.info('   Chapters: ${chapters.length}');

      return result;
    } catch (e, stackTrace) {
      Logger.error(
          '❌ Failed to process document: $fileName', null, e, stackTrace);
      onProgress?.call(0.0, 'Error: ${e.toString()}');
      rethrow;
    }
  }

  /// Generate cache key for a file based on its content hash
  Future<String> _getCacheKey(File file) async {
    final bytes = await file.readAsBytes();
    final hash = sha256.convert(bytes);
    return hash.toString();
  }

  /// Clear document cache
  Future<void> clearCache() async {
    if (_cacheBox != null) {
      await _cacheBox!.clear();
      Logger.info('✅ Document cache cleared');
    }
  }

  /// Extract text from PDF with retry logic
  Future<Map<String, dynamic>> _extractTextFromPdfWithRetry(
    File pdfFile, {
    ProgressCallback? onProgress,
  }) async {
    Exception? lastError;

    for (int attempt = 1; attempt <= _maxRetries; attempt++) {
      try {
        return await _extractTextFromPdf(pdfFile);
      } catch (e) {
        lastError = e as Exception;
        Logger.error('⚠️ PDF extraction attempt $attempt failed', null, e);

        if (attempt < _maxRetries) {
          onProgress?.call(
            0.3 + (attempt * 0.1),
            'Retrying... (attempt ${attempt + 1}/$_maxRetries)',
          );
          await Future.delayed(_retryDelay * attempt); // Exponential backoff
        }
      }
    }

    throw lastError ??
        Exception('PDF extraction failed after $_maxRetries attempts');
  }

  /// Extract text from scanned PDF using OCR (PDF.co)
  Future<Map<String, dynamic>> _extractTextWithOCR(
    File pdfFile, {
    ProgressCallback? onProgress,
  }) async {
    Logger.info('🔄 Extracting text from scanned PDF using OCR...');

    try {
      // Read file as bytes
      final bytes = await pdfFile.readAsBytes();
      final base64Pdf = base64Encode(bytes);

      onProgress?.call(0.55, 'Uploading for OCR processing...');

      // Call PDF.co OCR API
      final response = await _dio.post(
        '$_pdfCoBaseUrl/pdf/makesearchable',
        options: Options(
          headers: {
            'x-api-key': _pdfCoApiKey,
          },
        ),
        data: {
          'file': 'data:application/pdf;base64,$base64Pdf',
          'async': false,
          'encrypt': false,
          'language': 'English', // Can be made configurable
        },
      );

      if (response.statusCode != 200) {
        throw Exception('PDF.co OCR API error: ${response.statusCode}');
      }

      final result = response.data as Map<String, dynamic>;

      if (result['error'] == true) {
        throw Exception('PDF.co OCR error: ${result['message']}');
      }

      onProgress?.call(0.75, 'Downloading OCR result...');

      // Download the searchable PDF
      final ocrPdfUrl = result['url'] as String;
      final ocrPdfResponse = await _dio.get(
        ocrPdfUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      // Save OCR PDF to temp file
      final tempDir = Directory.systemTemp;
      final tempOcrPath = path.join(
        tempDir.path,
        'ocr_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      final tempOcrFile = File(tempOcrPath);
      await tempOcrFile.writeAsBytes(ocrPdfResponse.data as List<int>);

      onProgress?.call(0.85, 'Extracting text from OCR result...');

      // Now extract text from the searchable PDF
      final textResult = await _extractTextFromPdf(tempOcrFile);

      // Clean up temp file
      try {
        await tempOcrFile.delete();
      } catch (e) {
        Logger.error('Failed to delete temp OCR file', null, e);
      }

      Logger.info('✅ OCR extraction successful');
      return textResult;
    } catch (e) {
      Logger.error('❌ OCR extraction failed', null, e);
      rethrow;
    }
  }

  /// Convert DOCX to PDF with retry logic and progress tracking
  Future<File> _convertDocxToPdfWithRetry(
    File docxFile, {
    ProgressCallback? onProgress,
  }) async {
    Exception? lastError;

    for (int attempt = 1; attempt <= _maxRetries; attempt++) {
      try {
        return await _convertDocxToPdf(docxFile, onProgress: onProgress);
      } catch (e) {
        lastError = e as Exception;
        Logger.error('⚠️ DOCX conversion attempt $attempt failed', null, e);

        if (attempt < _maxRetries) {
          onProgress?.call(
            0.3 + (attempt * 0.1),
            'Retrying conversion... (attempt ${attempt + 1}/$_maxRetries)',
          );
          await Future.delayed(_retryDelay * attempt);
        }
      }
    }

    throw lastError ??
        Exception('DOCX conversion failed after $_maxRetries attempts');
  }

  /// Extract text from PDF using PDF.co API
  Future<Map<String, dynamic>> _extractTextFromPdf(File pdfFile) async {
    Logger.info('🔄 Extracting text from PDF using PDF.co...');

    try {
      // Read file as bytes
      final bytes = await pdfFile.readAsBytes();
      final base64Pdf = base64Encode(bytes);

      // Call PDF.co text extraction API
      final response = await _dio.post(
        '$_pdfCoBaseUrl/pdf/convert/to/text',
        options: Options(
          headers: {
            'x-api-key': _pdfCoApiKey,
          },
        ),
        data: {
          'file': 'data:application/pdf;base64,$base64Pdf',
          'inline': true,
          'pages': '', // All pages
          'async': false,
        },
      );

      if (response.statusCode != 200) {
        throw Exception('PDF.co API error: ${response.statusCode}');
      }

      final result = response.data as Map<String, dynamic>;

      if (result['error'] == true) {
        throw Exception('PDF.co error: ${result['message']}');
      }

      final extractedText = result['text'] as String? ?? '';
      final pageCount = result['pageCount'] as int? ?? 1;

      return {
        'text': extractedText,
        'pageCount': pageCount,
      };
    } catch (e) {
      Logger.error('❌ PDF text extraction failed', null, e);
      rethrow;
    }
  }

  /// Convert DOCX to PDF using CloudConvert API
  Future<File> _convertDocxToPdf(
    File docxFile, {
    ProgressCallback? onProgress,
  }) async {
    Logger.info('🔄 Converting DOCX to PDF using CloudConvert...');

    // Validate file format before conversion
    final fileName = path.basename(docxFile.path);
    final ext = path.extension(fileName).toLowerCase();
    if (ext != '.docx' && ext != '.doc') {
      throw Exception(
          'Invalid file format for conversion: $ext. Expected .docx or .doc');
    }

    // Check file size (CloudConvert has limits)
    final fileSizeBytes = docxFile.lengthSync();
    final fileSizeMB = fileSizeBytes / (1024 * 1024);
    if (fileSizeMB > 100) {
      throw Exception(
          'File too large for conversion: ${fileSizeMB.toStringAsFixed(1)}MB (max: 100MB)');
    }

    try {
      onProgress?.call(0.35, 'Creating conversion job...');

      // Step 1: Create a job
      final createJobResponse = await _dio.post(
        '$_cloudConvertBaseUrl/jobs',
        options: Options(
          headers: {
            'Authorization': 'Bearer $_cloudConvertApiKey',
          },
        ),
        data: {
          'tasks': {
            'upload-docx': {
              'operation': 'import/upload',
            },
            'convert-to-pdf': {
              'operation': 'convert',
              'input': 'upload-docx',
              'output_format': 'pdf',
              'engine': 'office', // Use office engine for better quality
              'pdf_a': false,
            },
            'export-pdf': {
              'operation': 'export/url',
              'input': 'convert-to-pdf',
            },
          },
        },
      );

      final jobData = createJobResponse.data['data'] as Map<String, dynamic>;
      final uploadTask = (jobData['tasks'] as List).firstWhere(
        (task) => task['name'] == 'upload-docx',
      );

      onProgress?.call(0.4, 'Uploading document...');

      // Step 2: Upload the DOCX file
      final uploadUrl = uploadTask['result']['form']['url'] as String;
      final uploadParameters =
          uploadTask['result']['form']['parameters'] as Map<String, dynamic>;

      final formData = FormData.fromMap({
        ...uploadParameters,
        'file': await MultipartFile.fromFile(docxFile.path),
      });

      await _dio.post(uploadUrl, data: formData);

      onProgress?.call(0.5, 'Converting to PDF...');

      // Step 3: Wait for conversion to complete with progress updates
      String jobId = jobData['id'] as String;
      Map<String, dynamic>? completedJob;

      for (int i = 0; i < 30; i++) {
        // Max 30 attempts (1 minute)
        await Future.delayed(const Duration(seconds: 2));

        final statusResponse = await _dio.get(
          '$_cloudConvertBaseUrl/jobs/$jobId',
          options: Options(
            headers: {
              'Authorization': 'Bearer $_cloudConvertApiKey',
            },
          ),
        );

        completedJob = statusResponse.data['data'] as Map<String, dynamic>;
        final status = completedJob['status'] as String;

        // Update progress based on job status
        if (status == 'processing') {
          final progress =
              0.5 + (i * 0.01); // Gradually increase from 0.5 to 0.8
          onProgress?.call(progress, 'Converting... ${i * 2}s');
        } else if (status == 'finished') {
          onProgress?.call(0.8, 'Conversion complete, downloading...');
          break;
        } else if (status == 'error') {
          final errorMessage =
              completedJob['message'] as String? ?? 'Unknown error';
          throw Exception('CloudConvert job failed: $errorMessage');
        }
      }

      if (completedJob == null || completedJob['status'] != 'finished') {
        throw Exception('CloudConvert job timeout - conversion took too long');
      }

      // Step 4: Download the converted PDF
      final exportTask = (completedJob['tasks'] as List).firstWhere(
        (task) => task['name'] == 'export-pdf',
      );

      if (exportTask['result'] == null ||
          exportTask['result']['files'] == null) {
        throw Exception('No output file in conversion result');
      }

      final pdfUrl = exportTask['result']['files'][0]['url'] as String;

      onProgress?.call(0.85, 'Downloading converted PDF...');

      final pdfResponse = await _dio.get(
        pdfUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      // Save to temporary file
      final tempDir = Directory.systemTemp;
      final tempPdfPath = path.join(tempDir.path,
          'converted_${DateTime.now().millisecondsSinceEpoch}.pdf');
      final tempPdfFile = File(tempPdfPath);
      await tempPdfFile.writeAsBytes(pdfResponse.data as List<int>);

      Logger.info('✅ DOCX converted to PDF successfully');
      return tempPdfFile;
    } catch (e) {
      Logger.error('❌ DOCX to PDF conversion failed', null, e);
      rethrow;
    }
  }

  /// Count words in text
  int _countWords(String text) {
    return text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
  }

  /// Extract chapter headings from text
  List<String> _extractChapters(String text) {
    final chapters = <String>[];
    final lines = text.split('\n');

    // Simple heuristic: lines that are short, capitalized, or numbered
    for (final line in lines) {
      final trimmed = line.trim();

      // Check for chapter patterns
      if (trimmed.isEmpty) continue;

      // Pattern 1: "Chapter 1", "Chapter One", etc.
      if (RegExp(r'^Chapter\s+\d+', caseSensitive: false).hasMatch(trimmed)) {
        chapters.add(trimmed);
      }
      // Pattern 2: Roman numerals "I.", "II.", etc.
      else if (RegExp(r'^[IVX]+\.\s+').hasMatch(trimmed)) {
        chapters.add(trimmed);
      }
      // Pattern 3: Numbers followed by period "1.", "2.", etc.
      else if (RegExp(r'^\d+\.\s+[A-Z]').hasMatch(trimmed) &&
          trimmed.length < 100) {
        chapters.add(trimmed);
      }
      // Pattern 4: All caps short lines (likely headings)
      else if (trimmed == trimmed.toUpperCase() &&
          trimmed.length > 3 &&
          trimmed.length < 80 &&
          !trimmed.contains('.')) {
        chapters.add(trimmed);
      }
    }

    return chapters;
  }

  /// Extract metadata from document text
  Map<String, dynamic> _extractMetadata(String text) {
    final metadata = <String, dynamic>{};

    // Extract potential topics/subjects (simple keyword extraction)
    final keywords = _extractKeywords(text);
    metadata['keywords'] = keywords;

    // Estimate reading time (average 200 words per minute)
    final wordCount = _countWords(text);
    final readingMinutes = (wordCount / 200).ceil();
    metadata['estimatedReadingTime'] = readingMinutes;

    // Detect language (basic heuristic)
    metadata['detectedLanguage'] = _detectLanguage(text);

    return metadata;
  }

  /// Extract keywords from text (simple frequency-based)
  List<String> _extractKeywords(String text, {int limit = 10}) {
    final words = text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((word) => word.length > 4) // Skip short words
        .toList();

    // Count frequency
    final wordFreq = <String, int>{};
    for (final word in words) {
      final cleaned = word.replaceAll(RegExp(r'[^\w]'), '');
      if (cleaned.isNotEmpty) {
        wordFreq[cleaned] = (wordFreq[cleaned] ?? 0) + 1;
      }
    }

    // Sort by frequency and take top N
    final sorted = wordFreq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(limit).map((e) => e.key).toList();
  }

  /// Detect document language (basic heuristic)
  String _detectLanguage(String text) {
    final sample =
        text.toLowerCase().substring(0, text.length > 500 ? 500 : text.length);

    // Very simple detection based on common words
    if (sample.contains('the ') &&
        sample.contains(' and ') &&
        sample.contains(' is ')) {
      return 'English';
    } else if (sample.contains(' el ') ||
        sample.contains(' la ') ||
        sample.contains(' es ')) {
      return 'Spanish';
    } else if (sample.contains(' le ') ||
        sample.contains(' la ') ||
        sample.contains(' est ')) {
      return 'French';
    }

    return 'Unknown';
  }

  /// Validate file size and type before upload
  bool validateFile(File file, {int maxSizeMB = 50}) {
    // Check file exists
    if (!file.existsSync()) {
      throw Exception('File does not exist');
    }

    // Check file size
    final fileSizeBytes = file.lengthSync();
    final fileSizeMB = fileSizeBytes / (1024 * 1024);

    if (fileSizeMB > maxSizeMB) {
      throw Exception(
          'File too large: ${fileSizeMB.toStringAsFixed(1)}MB (max: ${maxSizeMB}MB)');
    }

    // Check file type
    final docType = getDocumentType(path.basename(file.path));
    if (docType == DocumentType.unknown) {
      throw Exception('Unsupported file type. Supported: PDF, DOCX, DOC, TXT');
    }

    return true;
  }
}
