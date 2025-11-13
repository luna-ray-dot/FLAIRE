import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../models/chat_message.dart';
import 'latex_service.dart' as latex;
import 'code_highlight_service.dart' as code;

/// Export format options
enum ExportFormat {
  pdf,
  markdown,
  plainText,
}

/// Date range helper for exports
class ExportDateRange {
  final DateTime start;
  final DateTime end;
  ExportDateRange({required this.start, required this.end});
}

/// Export options configuration
class ExportOptions {
  final ExportFormat format;
  final bool includeTimestamps;
  final bool includeSystemMessages;
  final ExportDateRange? dateRange;
  final String? title;
  final bool preserveFormatting;

  const ExportOptions({
    required this.format,
    this.includeTimestamps = true,
    this.includeSystemMessages = false,
    this.dateRange,
    this.title,
    this.preserveFormatting = true,
  });
}

/// Service for exporting chat conversations in multiple formats
class ExportService {
  final latex.LaTeXService _latexService = latex.LaTeXService();
  final code.CodeHighlightService _codeService = code.CodeHighlightService();

  /// Main export method - routes to format-specific handler
  Future<File> exportConversation(
    List<ChatMessage> messages,
    ExportOptions options,
  ) async {
    // Filter messages by date range if specified
    final filteredMessages = _filterMessagesByDateRange(messages, options);

    // Export all messages (no system message filter needed for ChatMessage)
    final exportMessages = filteredMessages;

    // Route to appropriate export method
    switch (options.format) {
      case ExportFormat.pdf:
        return exportToPDF(exportMessages, options);
      case ExportFormat.markdown:
        return exportToMarkdown(exportMessages, options);
      case ExportFormat.plainText:
        return exportToText(exportMessages, options);
    }
  }

  /// Export conversation to PDF format
  Future<File> exportToPDF(
    List<ChatMessage> messages,
    ExportOptions options,
  ) async {
    final pdf = pw.Document();
    final title = options.title ?? 'AI Chat Conversation';
    final exportDate = DateFormat('MMMM d, yyyy').format(DateTime.now());

    // Build PDF pages
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Exported: $exportDate',
                  style: const pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.Divider(thickness: 2),
                pw.SizedBox(height: 16),
              ],
            ),

            // Messages
            ...messages.asMap().entries.map((entry) {
              final index = entry.key;
              final message = entry.value;

              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Message header (sender + timestamp)
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Row(
                        children: [
                          pw.Container(
                            width: 24,
                            height: 24,
                            decoration: pw.BoxDecoration(
                              color: message.isUser
                                  ? PdfColors.blue200
                                  : PdfColors.green200,
                              shape: pw.BoxShape.circle,
                            ),
                            child: pw.Center(
                              child: pw.Text(
                                message.isUser ? 'U' : 'AI',
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.grey900,
                                ),
                              ),
                            ),
                          ),
                          pw.SizedBox(width: 8),
                          pw.Text(
                            message.isUser ? 'User' : 'AI Assistant',
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      if (options.includeTimestamps)
                        pw.Text(
                          DateFormat('HH:mm').format(message.timestamp),
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey600,
                          ),
                        ),
                    ],
                  ),
                  pw.SizedBox(height: 8),

                  // Message content
                  pw.Container(
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color:
                          message.isUser ? PdfColors.blue50 : PdfColors.grey100,
                      borderRadius:
                          const pw.BorderRadius.all(pw.Radius.circular(8)),
                    ),
                    child: _buildPDFMessageContent(message.content),
                  ),

                  // Spacing between messages
                  pw.SizedBox(height: index < messages.length - 1 ? 16 : 0),
                  if (index < messages.length - 1)
                    pw.Divider(color: PdfColors.grey300),
                  pw.SizedBox(height: index < messages.length - 1 ? 16 : 0),
                ],
              );
            }),
          ];
        },
        footer: (pw.Context context) {
          return pw.Container(
            alignment: pw.Alignment.centerRight,
            margin: const pw.EdgeInsets.only(top: 8),
            child: pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(
                fontSize: 10,
                color: PdfColors.grey600,
              ),
            ),
          );
        },
      ),
    );

    // Save PDF to file
    final output = await getTemporaryDirectory();
    final filename = _generateFilename('chat', 'pdf');
    final file = File('${output.path}/$filename');
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  /// Build PDF message content with code/LaTeX handling
  pw.Widget _buildPDFMessageContent(String content) {
    // Check for code blocks first
    final codeResult = _codeService.parseMessage(content);

    if (codeResult.segments.isNotEmpty) {
      return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: codeResult.segments.map((segment) {
          if (segment is code.CodeSegment) {
            // Code block
            final lang = segment.language ?? '';
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 8),
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey800,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  if (lang.isNotEmpty)
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.blue700,
                        borderRadius:
                            const pw.BorderRadius.all(pw.Radius.circular(4)),
                      ),
                      child: pw.Text(
                        lang.toUpperCase(),
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.white,
                        ),
                      ),
                    ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    segment.code,
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.white,
                    ),
                  ),
                ],
              ),
            );
          } else if (segment is code.TextSegment) {
            // Regular text - check for LaTeX
            final latexResult = _latexService.parseMessage(segment.content);
            if (latexResult.segments.isNotEmpty) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: latexResult.segments.map((latexSeg) {
                  if (latexSeg is latex.LaTeXSegment) {
                    // LaTeX - show as raw text in PDF
                    final latexText = latexSeg.content;
                    return pw.Text(
                      latexSeg.isBlock
                          ? '\n\$\$$latexText\$\$\n'
                          : '\$$latexText\$',
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.blue800,
                      ),
                    );
                  } else if (latexSeg is latex.TextSegment) {
                    return pw.Text(
                      latexSeg.content,
                      style: const pw.TextStyle(fontSize: 11),
                    );
                  }
                  return pw.SizedBox();
                }).toList(),
              );
            } else {
              return pw.Text(
                segment.content,
                style: const pw.TextStyle(fontSize: 11),
              );
            }
          }
          return pw.SizedBox();
        }).toList(),
      );
    } else {
      // No code, check for LaTeX
      final latexResult = _latexService.parseMessage(content);
      if (latexResult.segments.isNotEmpty) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: latexResult.segments.map((segment) {
            if (segment is latex.LaTeXSegment) {
              final latexText = segment.content;
              return pw.Text(
                segment.isBlock ? '\n\$\$$latexText\$\$\n' : '\$$latexText\$',
                style: const pw.TextStyle(
                  fontSize: 11,
                  color: PdfColors.blue800,
                ),
              );
            } else if (segment is latex.TextSegment) {
              return pw.Text(
                segment.content,
                style: const pw.TextStyle(fontSize: 11),
              );
            }
            return pw.SizedBox();
          }).toList(),
        );
      } else {
        // Plain text
        return pw.Text(
          content,
          style: const pw.TextStyle(fontSize: 11),
        );
      }
    }
  }

  /// Export conversation to Markdown format
  Future<File> exportToMarkdown(
    List<ChatMessage> messages,
    ExportOptions options,
  ) async {
    final buffer = StringBuffer();
    final title = options.title ?? 'AI Chat Conversation';
    final exportDate = DateFormat('MMMM d, yyyy').format(DateTime.now());

    // Header
    buffer.writeln('# $title');
    buffer.writeln('**Exported:** $exportDate');
    buffer.writeln();
    buffer.writeln('---');
    buffer.writeln();

    // Messages
    for (var i = 0; i < messages.length; i++) {
      final message = messages[i];
      final messageNum = i + 1;

      buffer.writeln('## Message $messageNum');
      buffer.write('**${message.isUser ? 'User' : 'AI Assistant'}**');

      if (options.includeTimestamps) {
        buffer.write(' - ${DateFormat('h:mm a').format(message.timestamp)}');
      }
      buffer.writeln();
      buffer.writeln();

      // Message content (preserve code blocks and LaTeX)
      buffer.writeln(message.content);
      buffer.writeln();

      if (i < messages.length - 1) {
        buffer.writeln('---');
        buffer.writeln();
      }
    }

    // Save to file
    final output = await getTemporaryDirectory();
    final filename = _generateFilename('chat', 'md');
    final file = File('${output.path}/$filename');
    await file.writeAsString(buffer.toString());

    return file;
  }

  /// Export conversation to plain text format
  Future<File> exportToText(
    List<ChatMessage> messages,
    ExportOptions options,
  ) async {
    final buffer = StringBuffer();
    final title = options.title ?? 'AI Chat Conversation';
    final exportDate = DateFormat('MMMM d, yyyy').format(DateTime.now());

    // Header
    buffer.writeln(title);
    buffer.writeln('Exported: $exportDate');
    buffer.writeln();
    buffer.writeln('=' * 60);
    buffer.writeln();

    // Messages
    for (var i = 0; i < messages.length; i++) {
      final message = messages[i];

      buffer.write('[${message.isUser ? 'User' : 'AI'}');
      if (options.includeTimestamps) {
        buffer.write(' - ${DateFormat('h:mm a').format(message.timestamp)}');
      }
      buffer.writeln(']');

      // Strip formatting from content
      final plainContent = _stripFormatting(message.content);
      buffer.writeln(plainContent);
      buffer.writeln();

      if (i < messages.length - 1) {
        buffer.writeln('-' * 60);
        buffer.writeln();
      }
    }

    buffer.writeln('=' * 60);

    // Save to file
    final output = await getTemporaryDirectory();
    final filename = _generateFilename('chat', 'txt');
    final file = File('${output.path}/$filename');
    await file.writeAsString(buffer.toString());

    return file;
  }

  /// Share exported file using native share dialog
  Future<void> shareExport(File file) async {
    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'AI Chat Conversation',
    );
  }

  /// Get export file path
  Future<String> getExportPath(String filename) async {
    final directory = await getTemporaryDirectory();
    return '${directory.path}/$filename';
  }

  /// Generate filename with timestamp
  String _generateFilename(String prefix, String extension) {
    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    return '${prefix}_$timestamp.$extension';
  }

  /// Filter messages by date range
  List<ChatMessage> _filterMessagesByDateRange(
    List<ChatMessage> messages,
    ExportOptions options,
  ) {
    if (options.dateRange == null) return messages;

    return messages.where((message) {
      final timestamp = message.timestamp;
      return timestamp.isAfter(options.dateRange!.start) &&
          timestamp.isBefore(options.dateRange!.end);
    }).toList();
  }

  /// Strip formatting for plain text export
  String _stripFormatting(String content) {
    // Remove code block markers
    String result = content.replaceAll(RegExp(r'```[a-zA-Z0-9+#]*\n'), '');
    result = result.replaceAll('```', '');

    // Remove inline code backticks
    result = result.replaceAll(RegExp(r'`([^`]+)`'), r'$1');

    // Remove LaTeX delimiters
    result = result.replaceAll(RegExp(r'\$\$([^$]+)\$\$'), r'$1');
    result = result.replaceAll(RegExp(r'\$([^$]+)\$'), r'$1');

    // Remove bold/italic markers
    result = result.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1');
    result = result.replaceAll(RegExp(r'\*([^*]+)\*'), r'$1');
    result = result.replaceAll(RegExp(r'_([^_]+)_'), r'$1');

    return result;
  }

  /// Estimate export file size
  int estimateFileSize(List<ChatMessage> messages, ExportFormat format) {
    final totalChars = messages.fold<int>(
      0,
      (sum, msg) => sum + msg.content.length,
    );

    switch (format) {
      case ExportFormat.pdf:
        return (totalChars * 2.5).round(); // PDF overhead
      case ExportFormat.markdown:
        return (totalChars * 1.2).round(); // Markdown formatting
      case ExportFormat.plainText:
        return totalChars; // Plain text, no overhead
    }
  }
}
