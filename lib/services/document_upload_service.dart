import 'dart:io';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;
import 'package:docx_to_text/docx_to_text.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';
import '../utils/network_helper.dart';
import '../utils/retry_helper.dart';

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
  final NetworkHelper _networkHelper = NetworkHelper();
  final RetryHelper _retryHelper = RetryHelper();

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
  Future<ProcessedDocument> processDocument(File file) async {
    if (!_isInitialized) {
      await initialize();
    }

    final fileName = path.basename(file.path);
    final docType = getDocumentType(fileName);

    Logger.info('📄 Processing document: $fileName (type: ${docType.name})');

    // Check network connectivity before starting
    final isConnected = await _networkHelper.isConnected();
    if (!isConnected) {
      final connectivityType = await _networkHelper.getConnectivityStatus();
      throw NetworkUnavailableException(
        'No internet connection. Please check your network settings and try again.',
        connectivityType: connectivityType,
      );
    }

    try {
      String extractedText;
      int pageCount = 1;

      switch (docType) {
        case DocumentType.pdf:
          if (!isPdfExtractionAvailable) {
            throw Exception(
                'PDF extraction not available. PDF_CO_API_KEY not configured. '
                'Get your API key from https://app.pdf.co/api-keys');
          }
          final pdfResult = await _extractTextFromPdf(file);
          extractedText = pdfResult['text'] as String;
          pageCount = pdfResult['pageCount'] as int;
          break;

        case DocumentType.docx:
        case DocumentType.doc:
          try {
            // Primary method: Use local extraction (FREE, FAST, OFFLINE)
            Logger.info('🚀 Using local DOCX extraction (no API costs)...');
            extractedText = await _extractTextFromDocxLocally(file);
            pageCount = 1;
          } catch (e) {
            // Fallback: Use CloudConvert if local extraction fails
            Logger.info(
                '⚠️ Local DOCX extraction failed, trying CloudConvert fallback...');
            Logger.info('   Error: $e');

            if (!isDocxConversionAvailable) {
              throw Exception(
                  'DOCX extraction failed and CloudConvert not available. '
                  'Error: $e');
            }

            Logger.info('🔄 Falling back to CloudConvert API...');
            final convertedPdf = await _convertDocxToPdf(file);
            final pdfResult = await _extractTextFromPdf(convertedPdf);
            extractedText = pdfResult['text'] as String;
            pageCount = pdfResult['pageCount'] as int;
          }
          break;

        case DocumentType.txt:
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

      Logger.info('✅ Document processed successfully:');
      Logger.info('   Pages: $pageCount');
      Logger.info('   Words: $wordCount');
      Logger.info('   Chapters: ${chapters.length}');

      return result;
    } on NetworkUnavailableException {
      Logger.error('❌ Network unavailable: $fileName');
      rethrow;
    } catch (e, stackTrace) {
      Logger.error(
          '❌ Failed to process document: $fileName', null, e, stackTrace);

      // Provide user-friendly error message with more context
      if (e is DioException) {
        Logger.error('❌ DioException details:', null, e);
        Logger.error('   Type: ${e.type}');
        Logger.error('   Message: ${e.message}');
        Logger.error('   Response: ${e.response?.data}');
        Logger.error('   Status Code: ${e.response?.statusCode}');
        throw _handleDioException(e);
      }

      // Log the actual exception type for debugging
      Logger.error('❌ Exception type: ${e.runtimeType}');
      Logger.error('❌ Exception message: $e');

      rethrow;
    }
  }

  /// Handle Dio exceptions and provide user-friendly messages
  Exception _handleDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
        return Exception(
          'Connection timeout. The server took too long to respond. '
          'Please check your internet connection and try again.',
        );

      case DioExceptionType.sendTimeout:
        return Exception(
          'Upload timeout. Your file may be too large or your connection is too slow. '
          'Please try again with a better internet connection.',
        );

      case DioExceptionType.receiveTimeout:
        return Exception(
          'Download timeout. The response took too long to arrive. '
          'Please try again.',
        );

      case DioExceptionType.connectionError:
        return NetworkUnavailableException(
          'Connection error. Please check your internet connection and try again.',
        );

      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        if (statusCode != null && statusCode >= 500) {
          return Exception(
            'Server error ($statusCode). The service is temporarily unavailable. '
            'Please try again in a few moments.',
          );
        } else if (statusCode == 401 || statusCode == 403) {
          return Exception(
            'Authentication error. Please check your API credentials.',
          );
        } else {
          return Exception(
            'Server error ($statusCode). Please try again later.',
          );
        }

      case DioExceptionType.cancel:
        return Exception('Upload cancelled.');

      default:
        if (error.message != null &&
            (error.message!.toLowerCase().contains('connection') ||
                error.message!.toLowerCase().contains('network'))) {
          return NetworkUnavailableException(
            'Network error: ${error.message}',
          );
        }
        return Exception('Upload failed: ${error.message ?? "Unknown error"}');
    }
  }

  /// Extract text from PDF using PDF.co API
  Future<Map<String, dynamic>> _extractTextFromPdf(File pdfFile) async {
    Logger.info('🔄 Extracting text from PDF using PDF.co...');
    Logger.info('📄 PDF file size: ${await pdfFile.length()} bytes');

    try {
      // Check if API key is configured
      if (_pdfCoApiKey == null || _pdfCoApiKey!.isEmpty) {
        throw Exception(
            'PDF.co API key not configured. Please set PDF_CO_API_KEY in .env.development');
      }

      // Step 1: Upload file to PDF.co to get a temporary URL
      Logger.info('📤 PDF.co Step 1: Uploading PDF file...');
      final bytes = await pdfFile.readAsBytes();
      final base64Pdf = base64Encode(bytes);
      final fileName = pdfFile.path.split('/').last;
      Logger.info(
          '📦 Base64 size: ${base64Pdf.length} chars, filename: $fileName');

      final uploadResponse = await _dio.post(
        '$_pdfCoBaseUrl/file/upload/base64',
        options: Options(
          headers: {
            'x-api-key': _pdfCoApiKey!,
            'Content-Type': 'application/json',
          },
          validateStatus: (status) => true,
        ),
        data: {
          'file': 'data:application/pdf;base64,$base64Pdf',
          'name': fileName,
        },
      );

      Logger.info('📤 Upload response status: ${uploadResponse.statusCode}');
      Logger.info('📤 Upload response data: ${uploadResponse.data}');

      if (uploadResponse.statusCode != 200) {
        Logger.error('❌ PDF.co upload error: ${uploadResponse.data}');
        throw Exception(
            'PDF.co upload error: ${uploadResponse.data['message'] ?? 'Unknown error'}');
      }

      final uploadResult = uploadResponse.data as Map<String, dynamic>;
      if (uploadResult['error'] == true) {
        throw Exception('PDF.co upload error: ${uploadResult['message']}');
      }

      final fileUrl = uploadResult['url'] as String;
      Logger.info(
          '✅ File uploaded successfully! URL: ${fileUrl.substring(0, 50)}...');

      // Step 2: Extract text using the uploaded file URL
      Logger.info('📝 PDF.co Step 2: Converting PDF to text...');
      final response = await _dio.post(
        '$_pdfCoBaseUrl/pdf/convert/to/text',
        options: Options(
          headers: {
            'x-api-key': _pdfCoApiKey!,
            'Content-Type': 'application/json',
          },
          validateStatus: (status) => true,
        ),
        data: {
          'url': fileUrl,
          'inline': true,
          'pages': '', // All pages
          'async': false,
        },
      );

      Logger.info('📡 Convert response status: ${response.statusCode}');

      if (response.statusCode != 200) {
        final errorData = response.data;
        Logger.error('❌ PDF.co API error response: $errorData');
        throw Exception(
            'PDF.co API error (${response.statusCode}): ${errorData['message'] ?? errorData['error'] ?? 'Unknown error'}');
      }

      final result = response.data as Map<String, dynamic>;

      if (result['error'] == true) {
        throw Exception('PDF.co error: ${result['message']}');
      }

      final extractedText =
          result['body'] as String? ?? result['text'] as String? ?? '';
      final pageCount = result['pageCount'] as int? ?? 1;

      Logger.info(
          '✅ Extracted ${extractedText.length} characters from $pageCount pages');

      return {
        'text': extractedText,
        'pageCount': pageCount,
      };
    } catch (e, stackTrace) {
      Logger.error('❌ PDF text extraction failed: $e', null, e, stackTrace);
      rethrow;
    }
  }

  /// Extract text directly from DOCX file using local parser (FREE & OFFLINE)
  /// This method eliminates the need for CloudConvert API, saving costs and improving speed
  Future<String> _extractTextFromDocxLocally(File docxFile) async {
    Logger.info('📄 Extracting text from DOCX locally (no API needed)...');

    try {
      final bytes = await docxFile.readAsBytes();
      final text = docxToText(bytes);

      if (text.trim().isEmpty) {
        throw Exception(
            'No text could be extracted from DOCX file. The file may be empty or corrupted.');
      }

      Logger.info('✅ Extracted ${text.length} characters from DOCX locally');
      return text;
    } catch (e, stackTrace) {
      Logger.error('❌ Local DOCX extraction failed: $e', null, e, stackTrace);
      rethrow;
    }
  }

  /// Convert DOCX to PDF using CloudConvert API (with retry)
  /// NOTE: This is now a FALLBACK method. Primary extraction uses _extractTextFromDocxLocally
  Future<File> _convertDocxToPdf(File docxFile) async {
    Logger.info('🔄 Converting DOCX to PDF using CloudConvert...');

    return await _retryHelper.execute(
      operation: () => _convertDocxToPdfInternal(docxFile),
      operationName: 'DOCX to PDF conversion',
      config: RetryConfig.aggressive,
      shouldRetry: (exception) => RetryHelper.isRetryableException(exception),
    );
  }

  /// Internal method for DOCX to PDF conversion
  Future<File> _convertDocxToPdfInternal(File docxFile) async {
    try {
      Logger.info('📝 CloudConvert Step 1: Creating conversion job...');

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
            },
            'export-pdf': {
              'operation': 'export/url',
              'input': 'convert-to-pdf',
            },
          },
        },
      );

      Logger.info('✅ CloudConvert job created successfully');
      final jobData = createJobResponse.data['data'] as Map<String, dynamic>;
      final uploadTask = (jobData['tasks'] as List).firstWhere(
        (task) => task['name'] == 'upload-docx',
      );

      Logger.info('📝 CloudConvert Step 2: Uploading DOCX file...');

      // Step 2: Upload the DOCX file
      final uploadUrl = uploadTask['result']['form']['url'] as String;
      final uploadParameters =
          uploadTask['result']['form']['parameters'] as Map<String, dynamic>;

      final formData = FormData.fromMap({
        ...uploadParameters,
        'file': await MultipartFile.fromFile(docxFile.path),
      });

      await _dio.post(uploadUrl, data: formData);
      Logger.info('✅ DOCX file uploaded to CloudConvert');

      Logger.info('📝 CloudConvert Step 3: Waiting for conversion...');

      // Step 3: Wait for conversion to complete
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

        Logger.info('   Conversion status: $status (attempt ${i + 1}/30)');

        if (status == 'finished') {
          Logger.info('✅ Conversion completed successfully');
          break;
        }
        if (status == 'error') {
          final errorMsg =
              completedJob['message'] ?? 'Unknown CloudConvert error';
          Logger.error('❌ CloudConvert job failed: $errorMsg');
          throw Exception('CloudConvert job failed: $errorMsg');
        }
      }

      if (completedJob!['status'] != 'finished') {
        throw Exception(
            'CloudConvert conversion timeout - job did not complete in 60 seconds');
      }

      Logger.info('📝 CloudConvert Step 4: Downloading converted PDF...');

      // Step 4: Download the converted PDF
      final exportTask = (completedJob['tasks'] as List).firstWhere(
        (task) => task['name'] == 'export-pdf',
      );

      final pdfUrl = exportTask['result']['files'][0]['url'] as String;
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
