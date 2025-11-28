import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import '../config/ai_config.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';
import '../services/notifications/notification_service.dart';

/// Service for generating documents (Word, PDF, etc.) using AI
class DocumentGenerationService {
  final Dio _dio = Dio();
  final NotificationService _notificationService = NotificationService();

  /// Generate a Word document from AI conversation
  Future<GeneratedDocument?> generateWordDocument({
    required String content,
    required String title,
    String? format = 'docx',
  }) async {
    try {
      Logger.info('Generating Word document: $title');

      // Show notification that generation started
      await _notificationService.showLocalNotification(
        title: 'Generating Document',
        body: 'Creating $title...',
      );

      // Use AI to format the content for document generation
      final formattedContent = await _formatContentForDocument(content, title);

      // Generate document using external API or local generation
      final file = await _createWordDocument(
        content: formattedContent,
        title: title,
        format: format!,
      );

      if (file != null) {
        // Show completion notification
        await _notificationService.showLocalNotification(
          title: 'Document Ready! ✅',
          body: 'Tap to open $title',
          payload: file.path,
        );

        Logger.info('Document generated successfully: ${file.path}');

        return GeneratedDocument(
          title: title,
          filePath: file.path,
          fileSize: await file.length(),
          format: format,
          createdAt: DateTime.now(),
        );
      }

      return null;
    } catch (e) {
      Logger.error('Error generating Word document: $e');

      await _notificationService.showLocalNotification(
        title: 'Document Generation Failed ❌',
        body: 'Could not create $title',
      );

      return null;
    }
  }

  /// Generate a PDF document from AI conversation
  Future<GeneratedDocument?> generatePDF({
    required String content,
    required String title,
  }) async {
    try {
      Logger.info('Generating PDF: $title');

      await _notificationService.showLocalNotification(
        title: 'Generating PDF',
        body: 'Creating $title...',
      );

      final formattedContent = await _formatContentForDocument(content, title);
      final file = await _createPDFDocument(
        content: formattedContent,
        title: title,
      );

      if (file != null) {
        await _notificationService.showLocalNotification(
          title: 'PDF Ready! ✅',
          body: 'Tap to open $title',
          payload: file.path,
        );

        Logger.info('PDF generated successfully: ${file.path}');

        return GeneratedDocument(
          title: title,
          filePath: file.path,
          fileSize: await file.length(),
          format: 'pdf',
          createdAt: DateTime.now(),
        );
      }

      return null;
    } catch (e) {
      Logger.error('Error generating PDF: $e');

      await _notificationService.showLocalNotification(
        title: 'PDF Generation Failed ❌',
        body: 'Could not create $title',
      );

      return null;
    }
  }

  /// Format content using AI for better document structure
  Future<String> _formatContentForDocument(String content, String title) async {
    try {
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
                  'You are a document formatting expert. Format the given content into a well-structured document with proper headings, paragraphs, and formatting.'
            },
            {
              'role': 'user',
              'content':
                  'Format this content for a document titled "$title":\n\n$content'
            }
          ],
          'max_tokens': 4000,
        },
      );

      return response.data['choices'][0]['message']['content'] ?? content;
    } catch (e) {
      Logger.error('Error formatting content: $e');
      return content;
    }
  }

  /// Create Word document (DOCX) using external service or local generation
  Future<File?> _createWordDocument({
    required String content,
    required String title,
    required String format,
  }) async {
    try {
      // Get app documents directory
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          '${_sanitizeFileName(title)}_${DateTime.now().millisecondsSinceEpoch}.$format';
      final filePath = '${directory.path}/$fileName';

      // Use CloudConvert API or similar service for DOCX generation
      final apiKey = EnvironmentConfig.cloudConvertApiKey;
      if (apiKey == null || apiKey.isEmpty) {
        Logger.warning(
            'CloudConvert API key not configured. Using fallback text document.');
        return await _createSimpleTextDocument(
            content, filePath.replaceAll('.docx', '.txt'));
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
          'input': 'raw',
          'output_format': format,
          'filename': fileName,
          'file': content,
        },
      );

      // Download the generated file
      if (response.statusCode == 200) {
        final downloadUrl = response.data['output']['url'];
        final downloadResponse = await _dio.download(
          downloadUrl,
          filePath,
        );

        if (downloadResponse.statusCode == 200) {
          return File(filePath);
        }
      }

      // Fallback: Create a simple text-based document locally
      return await _createSimpleTextDocument(content, filePath);
    } catch (e) {
      Logger.error('Error creating Word document: $e');
      // Fallback to simple text document
      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          '${_sanitizeFileName(title)}_${DateTime.now().millisecondsSinceEpoch}.txt';
      final filePath = '${directory.path}/$fileName';
      return await _createSimpleTextDocument(content, filePath);
    }
  }

  /// Create PDF document using pdf package
  Future<File?> _createPDFDocument({
    required String content,
    required String title,
  }) async {
    try {
      // Note: You'll need to add the 'pdf' package to pubspec.yaml
      // For now, using a cloud service or falling back to text

      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          '${_sanitizeFileName(title)}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final filePath = '${directory.path}/$fileName';

      // Use a PDF generation API
      final response = await _dio.post(
        'https://api.html2pdf.app/v1/generate',
        options: Options(
          headers: {
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'html': _convertToHTML(content, title),
          'format': 'A4',
        },
      );

      if (response.statusCode == 200) {
        final file = File(filePath);
        await file.writeAsBytes(response.data);
        return file;
      }

      return null;
    } catch (e) {
      Logger.error('Error creating PDF: $e');
      return null;
    }
  }

  /// Create a simple text document as fallback
  Future<File> _createSimpleTextDocument(
      String content, String filePath) async {
    final file = File(filePath);
    await file.writeAsString(content);
    return file;
  }

  /// Convert content to HTML for PDF generation
  String _convertToHTML(String content, String title) {
    return '''
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <title>$title</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            line-height: 1.6;
            margin: 40px;
        }
        h1 {
            color: #333;
            border-bottom: 2px solid #4CAF50;
            padding-bottom: 10px;
        }
        p {
            margin: 15px 0;
        }
    </style>
</head>
<body>
    <h1>$title</h1>
    ${content.replaceAll('\n\n', '</p><p>').replaceAll('\n', '<br>')}
</body>
</html>
''';
  }

  /// Sanitize filename
  String _sanitizeFileName(String fileName) {
    return fileName
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'\s+'), '_')
        .toLowerCase();
  }

  /// Open generated document
  Future<void> openDocument(String filePath) async {
    try {
      await OpenFile.open(filePath);
    } catch (e) {
      Logger.error('Error opening document: $e');
    }
  }
}

/// Model for generated documents
class GeneratedDocument {
  final String title;
  final String filePath;
  final int fileSize;
  final String format;
  final DateTime createdAt;

  GeneratedDocument({
    required this.title,
    required this.filePath,
    required this.fileSize,
    required this.format,
    required this.createdAt,
  });

  String get formattedSize {
    if (fileSize < 1024) return '$fileSize B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    }
    if (fileSize < 1024 * 1024 * 1024) {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(fileSize / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'filePath': filePath,
      'fileSize': fileSize,
      'format': format,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory GeneratedDocument.fromMap(Map<String, dynamic> map) {
    return GeneratedDocument(
      title: map['title'] ?? '',
      filePath: map['filePath'] ?? '',
      fileSize: map['fileSize'] ?? 0,
      format: map['format'] ?? 'txt',
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}
