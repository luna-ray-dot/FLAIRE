import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Patterns for detecting LaTeX in mixed content
final _inlineLatexPattern = RegExp(r'\$([^$]+)\$');
final _displayLatexPattern = RegExp(r'\$\$([^$]+)\$\$');
final _latexCommandPattern = RegExp(
  r'\\(frac|sqrt|sum|int|prod|lim|sin|cos|tan|log|ln|exp|alpha|beta|gamma|delta|theta|pi|sigma|omega|infty|partial|nabla)\b',
);

/// Check if text contains LaTeX content
bool containsLatex(String text) {
  return _inlineLatexPattern.hasMatch(text) ||
      _displayLatexPattern.hasMatch(text) ||
      _latexCommandPattern.hasMatch(text);
}

/// Widget for rendering mixed text with embedded LaTeX expressions
///
/// Features:
/// - Automatically detects $inline$ and $$block$$ LaTeX
/// - Preserves regular text formatting
/// - Falls back gracefully on parse errors
class MixedContentRenderer extends StatelessWidget {
  final String content;
  final TextStyle? textStyle;
  final Color? backgroundColor;
  final bool selectable;

  const MixedContentRenderer({
    super.key,
    required this.content,
    this.textStyle,
    this.backgroundColor,
    this.selectable = false,
  });

  @override
  Widget build(BuildContext context) {
    final parts = _parseContent(content);

    if (parts.length == 1 && parts.first.type == _ContentType.text) {
      // No LaTeX, render as plain text
      return selectable
          ? SelectableText(content, style: textStyle)
          : Text(content, style: textStyle);
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: parts.map((part) => _buildPart(context, part)).toList(),
    );
  }

  Widget _buildPart(BuildContext context, _ContentPart part) {
    switch (part.type) {
      case _ContentType.text:
        return Text(part.content, style: textStyle);
      case _ContentType.inlineLatex:
        return LaTeXRenderer(
          latex: part.content,
          isBlock: false,
          textStyle: textStyle,
          showCopyButton: false,
        );
      case _ContentType.blockLatex:
        return LaTeXRenderer(
          latex: part.content,
          isBlock: true,
          textStyle: textStyle,
          backgroundColor: backgroundColor,
          showCopyButton: true,
        );
    }
  }

  List<_ContentPart> _parseContent(String text) {
    final parts = <_ContentPart>[];
    var remaining = text;

    while (remaining.isNotEmpty) {
      // Check for block LaTeX first ($$...$$)
      final blockMatch = _displayLatexPattern.firstMatch(remaining);
      if (blockMatch != null && blockMatch.start == 0) {
        parts.add(_ContentPart(_ContentType.blockLatex, blockMatch.group(1)!));
        remaining = remaining.substring(blockMatch.end);
        continue;
      }

      // Check for inline LaTeX ($...$)
      final inlineMatch = _inlineLatexPattern.firstMatch(remaining);
      if (inlineMatch != null && inlineMatch.start == 0) {
        parts
            .add(_ContentPart(_ContentType.inlineLatex, inlineMatch.group(1)!));
        remaining = remaining.substring(inlineMatch.end);
        continue;
      }

      // Find next LaTeX occurrence
      int nextLatexStart = remaining.length;
      final nextBlock = _displayLatexPattern.firstMatch(remaining);
      final nextInline = _inlineLatexPattern.firstMatch(remaining);

      if (nextBlock != null && nextBlock.start < nextLatexStart) {
        nextLatexStart = nextBlock.start;
      }
      if (nextInline != null && nextInline.start < nextLatexStart) {
        nextLatexStart = nextInline.start;
      }

      // Add text before next LaTeX
      if (nextLatexStart > 0) {
        parts.add(_ContentPart(
            _ContentType.text, remaining.substring(0, nextLatexStart)));
        remaining = remaining.substring(nextLatexStart);
      } else {
        // No more LaTeX, add remaining text
        parts.add(_ContentPart(_ContentType.text, remaining));
        break;
      }
    }

    return parts;
  }
}

enum _ContentType { text, inlineLatex, blockLatex }

class _ContentPart {
  final _ContentType type;
  final String content;

  _ContentPart(this.type, this.content);
}

/// Widget for rendering cloze deletion cards
///
/// Shows text with {{c1::hidden}} parts masked or revealed
class ClozeRenderer extends StatelessWidget {
  final String clozeText;
  final bool revealed;
  final int? revealedIndex;
  final TextStyle? textStyle;
  final Color maskColor;
  final Color revealedColor;

  const ClozeRenderer({
    super.key,
    required this.clozeText,
    this.revealed = false,
    this.revealedIndex,
    this.textStyle,
    this.maskColor = Colors.blue,
    this.revealedColor = Colors.green,
  });

  @override
  Widget build(BuildContext context) {
    final parts = _parseCloze(clozeText);

    return RichText(
      text: TextSpan(
        style: textStyle ?? Theme.of(context).textTheme.bodyLarge,
        children: parts.map((part) {
          if (part.clozeIndex == null) {
            // Regular text
            return TextSpan(text: part.content);
          }

          // Cloze deletion
          final shouldReveal = revealed ||
              (revealedIndex != null && part.clozeIndex == revealedIndex);

          return WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: shouldReveal
                    ? revealedColor.withValues(alpha: 0.2)
                    : maskColor.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: shouldReveal ? revealedColor : maskColor,
                  width: 1,
                ),
              ),
              child: Text(
                shouldReveal ? part.content : '[...]',
                style: (textStyle ?? Theme.of(context).textTheme.bodyLarge)
                    ?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: shouldReveal ? revealedColor : maskColor,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  static final _clozePattern = RegExp(r'\{\{c(\d+)::([^}]+)\}\}');

  List<_ClozePart> _parseCloze(String text) {
    final parts = <_ClozePart>[];
    var remaining = text;

    while (remaining.isNotEmpty) {
      final match = _clozePattern.firstMatch(remaining);

      if (match == null) {
        parts.add(_ClozePart(remaining));
        break;
      }

      if (match.start > 0) {
        parts.add(_ClozePart(remaining.substring(0, match.start)));
      }

      final clozeIndex = int.tryParse(match.group(1) ?? '1') ?? 1;
      final clozeContent = match.group(2) ?? '';
      parts.add(_ClozePart(clozeContent, clozeIndex: clozeIndex));

      remaining = remaining.substring(match.end);
    }

    return parts;
  }
}

class _ClozePart {
  final String content;
  final int? clozeIndex;

  _ClozePart(this.content, {this.clozeIndex});
}

/// Widget for rendering LaTeX mathematical expressions
///
/// Features:
/// - Inline and block rendering
/// - Copy LaTeX source
/// - Error handling with fallback
/// - Theme integration
/// - Touch-friendly on mobile
class LaTeXRenderer extends StatefulWidget {
  final String latex;
  final bool isBlock;
  final TextStyle? textStyle;
  final Color? backgroundColor;
  final bool showCopyButton;
  final VoidCallback? onError;

  const LaTeXRenderer({
    super.key,
    required this.latex,
    this.isBlock = false,
    this.textStyle,
    this.backgroundColor,
    this.showCopyButton = true,
    this.onError,
  });

  @override
  State<LaTeXRenderer> createState() => _LaTeXRendererState();
}

class _LaTeXRendererState extends State<LaTeXRenderer> {
  bool _showCopy = false;
  bool _hasError = false;

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      return _buildErrorFallback();
    }

    if (widget.isBlock) {
      return _buildBlockMath();
    } else {
      return _buildInlineMath();
    }
  }

  Widget _buildInlineMath() {
    return MouseRegion(
      onEnter: (_) => setState(() => _showCopy = true),
      onExit: (_) => setState(() => _showCopy = false),
      child: GestureDetector(
        onLongPress: widget.showCopyButton ? _copyToClipboard : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Flexible(
                child: _buildMathView(),
              ),
              if (_showCopy && widget.showCopyButton)
                _buildCopyButton(isInline: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBlockMath() {
    return MouseRegion(
      onEnter: (_) => setState(() => _showCopy = true),
      onExit: (_) => setState(() => _showCopy = false),
      child: GestureDetector(
        onLongPress: widget.showCopyButton ? _copyToClipboard : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: widget.backgroundColor ??
                Theme.of(context).cardColor.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1,
            ),
          ),
          child: Stack(
            children: [
              Center(child: _buildMathView()),
              if (_showCopy && widget.showCopyButton)
                Positioned(
                  top: 0,
                  right: 0,
                  child: _buildCopyButton(isInline: false),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMathView() {
    try {
      return Math.tex(
        widget.latex,
        mathStyle: widget.isBlock ? MathStyle.display : MathStyle.text,
        textStyle: _getTextStyle(),
        onErrorFallback: (err) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() => _hasError = true);
              widget.onError?.call();
            }
          });
          return _buildErrorFallback();
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('LaTeX rendering error: $e');
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _hasError = true);
          widget.onError?.call();
        }
      });
      return _buildErrorFallback();
    }
  }

  Widget _buildCopyButton({required bool isInline}) {
    return Container(
      margin: isInline ? const EdgeInsets.only(left: 4) : EdgeInsets.zero,
      child: IconButton(
        icon: Icon(
          Icons.content_copy,
          size: isInline ? 14 : 18,
          color: Colors.white.withValues(alpha: 0.7),
        ),
        onPressed: _copyToClipboard,
        tooltip: 'Copy LaTeX',
        padding: EdgeInsets.all(isInline ? 2 : 4),
        constraints: BoxConstraints(
          minWidth: isInline ? 20 : 32,
          minHeight: isInline ? 20 : 32,
        ),
      ),
    );
  }

  Widget _buildErrorFallback() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: Colors.red.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            color: Colors.red[300],
            size: 16,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'LaTeX Error',
                  style: TextStyle(
                    color: Colors.red[300],
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.latex,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          if (widget.showCopyButton) ...[
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(
                Icons.content_copy,
                size: 14,
                color: Colors.white.withValues(alpha: 0.5),
              ),
              onPressed: _copyToClipboard,
              tooltip: 'Copy LaTeX',
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(
                minWidth: 24,
                minHeight: 24,
              ),
            ),
          ],
        ],
      ),
    );
  }

  TextStyle _getTextStyle() {
    final baseStyle = widget.textStyle ??
        Theme.of(context).textTheme.bodyLarge ??
        const TextStyle();

    return baseStyle.copyWith(
      fontSize: widget.isBlock
          ? (baseStyle.fontSize ?? 16) * 1.25
          : baseStyle.fontSize,
    );
  }

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: widget.latex));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('LaTeX copied to clipboard'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green.withValues(alpha: 0.9),
        ),
      );
    }
  }
}
