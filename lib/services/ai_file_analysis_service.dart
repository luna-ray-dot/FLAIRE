import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import '../config/ai_config.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';
import '../models/uploaded_file.dart';

/// Service for analyzing uploaded files using AI
class AIFileAnalysisService {
  final Dio _dio = Dio();

  /// Analyze an image using GPT-4 Vision
  Future<String> analyzeImage({
    required String imageUrl,
    required String userQuery,
  }) async {
    try {
      Logger.info('Analyzing image with AI...');

      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AIConfig.openAIKey}',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'gpt-4-vision-preview',
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'text',
                  'text': userQuery.isEmpty
                      ? 'Describe this image in detail.'
                      : userQuery
                },
                {
                  'type': 'image_url',
                  'image_url': {'url': imageUrl, 'detail': 'high'}
                }
              ]
            }
          ],
          'max_tokens': 1000,
        },
      );

      final analysis = response.data['choices'][0]['message']['content'] ?? '';
      Logger.info('Image analysis complete');
      return analysis;
    } catch (e) {
      Logger.error('Error analyzing image: $e');
      return 'Sorry, I couldn\'t analyze the image. Error: $e';
    }
  }

  /// Analyze a document (PDF, Word, etc.)
  Future<String> analyzeDocument({
    required UploadedFile file,
    required String userQuery,
  }) async {
    try {
      Logger.info('Analyzing document: ${file.name}');

      // Extract text from document
      final String documentText = await _extractDocumentText(file);

      if (documentText.isEmpty) {
        return 'Could not extract text from the document.';
      }

      // Send to AI for analysis
      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AIConfig.openAIKey}',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'gpt-4',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are a document analysis expert. Analyze the provided document and answer user questions about it.'
            },
            {
              'role': 'user',
              'content':
                  'Document content:\n\n$documentText\n\nUser question: ${userQuery.isEmpty ? "Summarize this document." : userQuery}'
            }
          ],
          'max_tokens': 2000,
        },
      );

      final analysis = response.data['choices'][0]['message']['content'] ?? '';
      Logger.info('Document analysis complete');
      return analysis;
    } catch (e) {
      Logger.error('Error analyzing document: $e');
      return 'Sorry, I couldn\'t analyze the document. Error: $e';
    }
  }

  /// Extract text from uploaded document
  Future<String> _extractDocumentText(UploadedFile file) async {
    try {
      // For text files, read directly
      if (file.mimeType?.contains('text/plain') ?? false) {
        final response = await http.get(Uri.parse(file.downloadUrl ?? ''));
        return utf8.decode(response.bodyBytes);
      }

      // For PDFs, use a PDF extraction service
      if (file.mimeType?.contains('pdf') ?? false) {
        return await _extractPDFText(file.downloadUrl ?? '');
      }

      // For Word documents, use conversion service
      if ((file.mimeType?.contains('word') ?? false) ||
          (file.mimeType?.contains('officedocument') ?? false)) {
        return await _extractWordDocumentText(file.downloadUrl ?? '');
      }

      return 'Document type not supported for text extraction: ${file.mimeType}';
    } catch (e) {
      Logger.error('Error extracting document text: $e');
      return '';
    }
  }

  /// Extract text from PDF using external service
  Future<String> _extractPDFText(String pdfUrl) async {
    try {
      // Using a PDF extraction API (you can replace with your preferred service)
      final apiKey = EnvironmentConfig.pdfCoApiKey;
      if (apiKey == null || apiKey.isEmpty) {
        Logger.warning(
            'PDF.co API key not configured. PDF extraction disabled.');
        return '';
      }

      final response = await _dio.post(
        'https://api.pdf.co/v1/pdf/convert/to/text',
        options: Options(
          headers: {
            'x-api-key': apiKey,
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'url': pdfUrl,
        },
      );

      if (response.statusCode == 200) {
        return response.data['text'] ?? '';
      }

      return '';
    } catch (e) {
      Logger.error('Error extracting PDF text: $e');
      return '';
    }
  }

  /// Extract text from Word document
  Future<String> _extractWordDocumentText(String docUrl) async {
    try {
      // Using CloudConvert or similar service
      final apiKey = EnvironmentConfig.cloudConvertApiKey;
      if (apiKey == null || apiKey.isEmpty) {
        Logger.warning(
            'CloudConvert API key not configured. DOCX extraction disabled.');
        return '';
      }

      final response = await _dio.post(
        'https://api.cloudconvert.com/v2/convert',
        options: Options(
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'input': 'url',
          'file': docUrl,
          'output_format': 'txt',
        },
      );

      if (response.statusCode == 200) {
        final textUrl = response.data['output']['url'];
        final textResponse = await http.get(Uri.parse(textUrl));
        return utf8.decode(textResponse.bodyBytes);
      }

      return '';
    } catch (e) {
      Logger.error('Error extracting Word document text: $e');
      return '';
    }
  }

  /// Analyze multiple files together
  Future<String> analyzeMultipleFiles({
    required List<UploadedFile> files,
    required String userQuery,
  }) async {
    try {
      Logger.info('Analyzing ${files.length} files...');

      final List<String> fileDescriptions = [];

      for (final file in files) {
        if (file.fileType == FileType.image) {
          final analysis = await analyzeImage(
            imageUrl: file.downloadUrl ?? '',
            userQuery: 'Describe this image briefly.',
          );
          fileDescriptions.add('${file.name}: $analysis');
        } else {
          final text = await _extractDocumentText(file);
          fileDescriptions.add(
              '${file.name}: ${text.substring(0, text.length > 500 ? 500 : text.length)}...');
        }
      }

      // Send combined analysis to AI
      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AIConfig.openAIKey}',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'gpt-4',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are analyzing multiple files. Provide a comprehensive response based on all the files provided.'
            },
            {
              'role': 'user',
              'content':
                  'Files:\n\n${fileDescriptions.join('\n\n')}\n\nUser query: $userQuery'
            }
          ],
          'max_tokens': 2000,
        },
      );

      final analysis = response.data['choices'][0]['message']['content'] ?? '';
      Logger.info('Multi-file analysis complete');
      return analysis;
    } catch (e) {
      Logger.error('Error analyzing multiple files: $e');
      return 'Sorry, I couldn\'t analyze the files. Error: $e';
    }
  }

  /// Generate summary of a file
  Future<String> generateFileSummary(UploadedFile file) async {
    try {
      if (file.fileType == FileType.image) {
        return await analyzeImage(
          imageUrl: file.downloadUrl ?? '',
          userQuery: 'Provide a concise summary of what\'s in this image.',
        );
      } else {
        return await analyzeDocument(
          file: file,
          userQuery: 'Provide a concise summary of this document.',
        );
      }
    } catch (e) {
      Logger.error('Error generating file summary: $e');
      return 'Could not generate summary.';
    }
  }

  /// Extract data from structured documents (invoices, forms, etc.)
  Future<Map<String, dynamic>> extractStructuredData({
    required UploadedFile file,
    required String dataSchema,
  }) async {
    try {
      final documentText = await _extractDocumentText(file);

      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AIConfig.openAIKey}',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'gpt-4',
          'messages': [
            {
              'role': 'system',
              'content':
                  'Extract structured data from the document in JSON format according to the given schema. Return only valid JSON.'
            },
            {
              'role': 'user',
              'content':
                  'Document:\n\n$documentText\n\nExtract data according to this schema:\n$dataSchema'
            }
          ],
          'max_tokens': 1500,
        },
      );

      final jsonString =
          response.data['choices'][0]['message']['content'] ?? '{}';
      return json.decode(jsonString);
    } catch (e) {
      Logger.error('Error extracting structured data: $e');
      return {};
    }
  }
}
