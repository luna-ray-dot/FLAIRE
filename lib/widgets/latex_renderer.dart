import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_math_fork/flutter_math.dart';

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
                Theme.of(context).cardColor.withOpacity(0.5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Colors.white.withOpacity(0.1),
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
          color: Colors.white.withOpacity(0.7),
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
        color: Colors.red.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: Colors.red.withOpacity(0.3),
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
                    color: Colors.white.withOpacity(0.7),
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
                color: Colors.white.withOpacity(0.5),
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
          backgroundColor: Colors.green.withOpacity(0.9),
        ),
      );
    }
  }
}
