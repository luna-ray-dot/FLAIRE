/// Service for detecting and parsing code blocks in text
class CodeHighlightService {
  // Fenced code block pattern: ```language\ncode\n```
  static final RegExp _fencedPattern = RegExp(
    r'```([a-zA-Z0-9+#]*)\n([\s\S]*?)```',
    multiLine: true,
  );
  
  // Inline code pattern: `code`
  static final RegExp _inlinePattern = RegExp(r'`([^`\n]+)`');
  
  /// Parse message into segments (text, code, etc.)
  ParsedMessageWithCode parseMessage(String text) {
    final segments = <MessageSegment>[];
    var currentIndex = 0;
    final allMatches = <_CodeMatch>[];
    
    // Find fenced code blocks (higher priority)
    for (final match in _fencedPattern.allMatches(text)) {
      allMatches.add(_CodeMatch(match, true, match.group(1)));
    }
    
    // Find inline code
    for (final match in _inlinePattern.allMatches(text)) {
      allMatches.add(_CodeMatch(match, false, null));
    }
    
    // Sort by position
    allMatches.sort((a, b) => a.match.start.compareTo(b.match.start));
    
    // Remove overlaps
    final filteredMatches = <_CodeMatch>[];
    var lastEnd = 0;
    for (final match in allMatches) {
      if (match.match.start >= lastEnd) {
        filteredMatches.add(match);
        lastEnd = match.match.end;
      }
    }
    
    // Build segments
    for (final codeMatch in filteredMatches) {
      final match = codeMatch.match;
      
      // Add text before code
      if (currentIndex < match.start) {
        final textContent = text.substring(currentIndex, match.start);
        if (textContent.isNotEmpty) {
          segments.add(TextSegment(textContent));
        }
      }
      
      // Add code segment
      final code = codeMatch.isBlock ? (match.group(2) ?? '') : (match.group(1) ?? '');
      segments.add(CodeSegment(
        code: code.trim(),
        language: codeMatch.language,
        isBlock: codeMatch.isBlock,
        startIndex: match.start,
        endIndex: match.end,
      ));
      
      currentIndex = match.end;
    }
    
    // Add remaining text
    if (currentIndex < text.length) {
      final textContent = text.substring(currentIndex);
      if (textContent.isNotEmpty) {
        segments.add(TextSegment(textContent));
      }
    }
    
    if (segments.isEmpty) {
      segments.add(TextSegment(text));
    }
    
    return ParsedMessageWithCode(segments);
  }
  
  /// Extract all code blocks
  List<CodeSegment> extractCodeBlocks(String text) {
    final parsed = parseMessage(text);
    return parsed.segments.whereType<CodeSegment>().toList();
  }
  
  /// Normalize language name
  String normalizeLanguage(String? lang) {
    if (lang == null || lang.isEmpty) return 'plaintext';
    
    final lower = lang.toLowerCase();
    const aliases = {
      'js': 'javascript',
      'ts': 'typescript',
      'py': 'python',
      'rb': 'ruby',
      'sh': 'bash',
      'yml': 'yaml',
      'md': 'markdown',
    };
    
    return aliases[lower] ?? lower;
  }
}

/// Helper class
class _CodeMatch {
  final RegExpMatch match;
  final bool isBlock;
  final String? language;
  _CodeMatch(this.match, this.isBlock, this.language);
}

/// Parsed message with code
class ParsedMessageWithCode {
  final List<MessageSegment> segments;
  ParsedMessageWithCode(this.segments);
  bool get hasCode => segments.any((s) => s is CodeSegment);
}

/// Code segment
class CodeSegment extends MessageSegment {
  final String code;
  final String? language;
  final bool isBlock;
  final int startIndex;
  final int endIndex;
  
  const CodeSegment({
    required this.code,
    this.language,
    required this.isBlock,
    required this.startIndex,
    required this.endIndex,
  });
}

/// Base message segment class (reuse from latex_service)
abstract class MessageSegment {
  const MessageSegment();
}

/// Text segment
class TextSegment extends MessageSegment {
  final String content;
  const TextSegment(this.content);
}
