import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/vs2015.dart';
import 'package:flutter_highlight/themes/github.dart';
import 'package:flutter_highlight/themes/monokai.dart';

/// Widget for displaying code with syntax highlighting
class CodeBlockWidget extends StatefulWidget {
  final String code;
  final String? language;
  final String? filename;
  final String theme;

  const CodeBlockWidget({
    super.key,
    required this.code,
    this.language,
    this.filename,
    this.theme = 'vs-dark',
  });

  @override
  State<CodeBlockWidget> createState() => _CodeBlockWidgetState();
}

class _CodeBlockWidgetState extends State<CodeBlockWidget> {
  bool _showLineNumbers = false;
  bool _wordWrap = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildToolbar(),
          _buildCodeView(),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.05),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          _buildLanguageBadge(),
          const Spacer(),
          _buildToggleButton(
            icon: Icons.format_list_numbered,
            isActive: _showLineNumbers,
            onPressed: () =>
                setState(() => _showLineNumbers = !_showLineNumbers),
            tooltip: 'Toggle line numbers',
          ),
          const SizedBox(width: 8),
          _buildToggleButton(
            icon: Icons.wrap_text,
            isActive: _wordWrap,
            onPressed: () => setState(() => _wordWrap = !_wordWrap),
            tooltip: 'Toggle word wrap',
          ),
          const SizedBox(width: 8),
          _buildCopyButton(),
        ],
      ),
    );
  }

  Widget _buildLanguageBadge() {
    final lang = widget.language ?? 'plaintext';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        lang.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildToggleButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onPressed,
    required String tooltip,
  }) {
    return IconButton(
      icon: Icon(
        icon,
        size: 16,
        color:
            isActive ? const Color(0xFF6366F1) : Colors.white.withValues(alpha: 0.5),
      ),
      onPressed: onPressed,
      tooltip: tooltip,
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(
        minWidth: 32,
        minHeight: 32,
      ),
    );
  }

  Widget _buildCopyButton() {
    return IconButton(
      icon: Icon(
        Icons.content_copy,
        size: 16,
        color: Colors.white.withValues(alpha: 0.7),
      ),
      onPressed: _copyCode,
      tooltip: 'Copy code',
      padding: const EdgeInsets.all(8),
      constraints: const BoxConstraints(
        minWidth: 32,
        minHeight: 32,
      ),
    );
  }

  Widget _buildCodeView() {
    final lines = widget.code.split('\n');

    return SingleChildScrollView(
      scrollDirection: _wordWrap ? Axis.vertical : Axis.horizontal,
      child: Container(
        padding: const EdgeInsets.all(16),
        child: _showLineNumbers
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Line numbers
                  Container(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: lines.asMap().entries.map((entry) {
                        return SizedBox(
                          height: 19.5, // Match code line height (13px * 1.5)
                          child: Text(
                            '${entry.key + 1}',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              height: 1.5,
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  // Code content
                  Flexible(
                    child: HighlightView(
                      widget.code,
                      language: widget.language ?? 'plaintext',
                      theme: _getTheme(),
                      padding: EdgeInsets.zero,
                      textStyle: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              )
            : HighlightView(
                widget.code,
                language: widget.language ?? 'plaintext',
                theme: _getTheme(),
                padding: EdgeInsets.zero,
                textStyle: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
      ),
    );
  }

  Map<String, TextStyle> _getTheme() {
    switch (widget.theme) {
      case 'github':
        return githubTheme;
      case 'monokai':
        return monokaiTheme;
      default:
        return vs2015Theme;
    }
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.code));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Code copied to clipboard'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green.withValues(alpha: 0.9),
        ),
      );
    }
  }
}

/// Inline code widget
class InlineCodeWidget extends StatelessWidget {
  final String code;

  const InlineCodeWidget({
    super.key,
    required this.code,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        code,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          color: Colors.lightGreen[300],
          height: 1.4,
        ),
      ),
    );
  }
}
