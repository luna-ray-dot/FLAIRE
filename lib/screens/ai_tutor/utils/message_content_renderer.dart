import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../services/code_highlight_service.dart' as code;
import '../../../services/latex_service.dart' as latex;
import '../../../widgets/code_block_widget.dart';
import '../../../widgets/latex_renderer.dart';
import '../../../widgets/web_answer_message.dart';
import '../../../utils/logger.dart';

/// 📝 Message Content Renderer
///
/// Renders AI chat message content with support for:
/// - Web search answers
/// - Code blocks (syntax highlighted)
/// - LaTeX equations (inline and block)
/// - Plain text
///
/// **Features:**
/// - Automatic content type detection
/// - Priority: Web answers → Code → LaTeX → Plain text
/// - Rich formatting and styling
/// - Interactive elements (copy, open links)
///
/// **Usage:**
/// ```dart
/// MessageContentRenderer.build(
///   content: message.content,
///   onOpenSource: (source) => _launchURL(source.url),
///   onOpenSourceInApp: (source) => _openReader(source.url),
/// )
/// ```
class MessageContentRenderer {
  static final code.CodeHighlightService _codeService =
      code.CodeHighlightService();
  static final latex.LaTeXService _latexService = latex.LaTeXService();

  /// Builds the message content widget based on content type
  static Widget build({
    required String content,
    required Function(WebAnswerSource) onOpenSource,
    required Function(WebAnswerSource) onOpenSourceInApp,
  }) {
    // Special renderer for web-search answer messages.
    final web = WebAnswerMessageParser.tryParse(content);
    if (web != null) {
      return WebAnswerMessageWidget(
        data: web,
        onOpenSource: (source) async {
          final uri = Uri.tryParse(source.url);
          if (uri == null) return;
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        },
        onOpenSourceInApp: (source) async {
          await onOpenSourceInApp(source);
        },
      );
    }

    // First check for code blocks (higher priority)
    final parsedCode = _codeService.parseMessage(content);

    // If has code blocks, process segments
    if (parsedCode.hasCode) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: parsedCode.segments.map((segment) {
          if (segment is code.CodeSegment) {
            if (segment.isBlock) {
              return CodeBlockWidget(
                code: segment.code,
                language: _codeService.normalizeLanguage(segment.language),
                theme: 'vs-dark',
              );
            } else {
              return InlineCodeWidget(code: segment.code);
            }
          } else if (segment is code.TextSegment) {
            // Check if this text segment has LaTeX
            final parsedLaTeX = _latexService.parseMessage(segment.content);
            if (parsedLaTeX.hasLaTeX) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: parsedLaTeX.segments.map((latexSeg) {
                  if (latexSeg is latex.LaTeXSegment) {
                    return Padding(
                      padding: latexSeg.isBlock
                          ? EdgeInsets.zero
                          : const EdgeInsets.symmetric(vertical: 2),
                      child: LaTeXRenderer(
                        latex: latexSeg.content,
                        isBlock: latexSeg.isBlock,
                        textStyle: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.4,
                        ),
                        showCopyButton: true,
                        onError: () {
                          Logger.error('LaTeX error: ${latexSeg.content}');
                        },
                      ),
                    );
                  } else if (latexSeg is latex.TextSegment) {
                    return Text(
                      latexSeg.content,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    );
                  }
                  return const SizedBox.shrink();
                }).toList(),
              );
            } else {
              return Text(
                segment.content,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.4,
                ),
              );
            }
          }
          return const SizedBox.shrink();
        }).toList(),
      );
    }

    // No code, check for LaTeX
    final parsedLaTeX = _latexService.parseMessage(content);
    if (parsedLaTeX.hasLaTeX) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: parsedLaTeX.segments.map((segment) {
          if (segment is latex.LaTeXSegment) {
            return Padding(
              padding: segment.isBlock
                  ? EdgeInsets.zero
                  : const EdgeInsets.symmetric(vertical: 2),
              child: LaTeXRenderer(
                latex: segment.content,
                isBlock: segment.isBlock,
                textStyle: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.4,
                ),
                showCopyButton: true,
                onError: () {
                  Logger.error('LaTeX error: ${segment.content}');
                },
              ),
            );
          } else if (segment is latex.TextSegment) {
            return Text(
              segment.content,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
            );
          }
          return const SizedBox.shrink();
        }).toList(),
      );
    }

    // Plain text
    return Text(
      content,
      style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.4),
    );
  }
}
