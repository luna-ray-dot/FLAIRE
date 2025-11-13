/// Service for detecting and parsing LaTeX expressions in text
class LaTeXService {
  static final RegExp _blockPattern = RegExp(r'\$\$(.+?)\$\$', dotAll: true);
  static final RegExp _inlinePattern = RegExp(r'\$([^\$\n]+?)\$');
  
  ParsedMessage parseMessage(String text) {
    final segments = <MessageSegment>[];
    var currentIndex = 0;
    final allMatches = <_LaTeXMatch>[];
    
    for (final match in _blockPattern.allMatches(text)) {
      allMatches.add(_LaTeXMatch(match, true, false));
    }
    for (final match in _inlinePattern.allMatches(text)) {
      allMatches.add(_LaTeXMatch(match, false, false));
    }
    
    allMatches.sort((a, b) => a.match.start.compareTo(b.match.start));
    
    final filteredMatches = <_LaTeXMatch>[];
    var lastEnd = 0;
    for (final match in allMatches) {
      if (match.match.start >= lastEnd) {
        filteredMatches.add(match);
        lastEnd = match.match.end;
      }
    }
    
    for (final latexMatch in filteredMatches) {
      final match = latexMatch.match;
      if (currentIndex < match.start) {
        final textContent = text.substring(currentIndex, match.start);
        if (textContent.isNotEmpty) {
          segments.add(TextSegment(textContent));
        }
      }
      final latex = match.group(1) ?? '';
      segments.add(LaTeXSegment(
        content: latex.trim(),
        isBlock: latexMatch.isBlock,
        startIndex: match.start,
        endIndex: match.end,
      ));
      currentIndex = match.end;
    }
    
    if (currentIndex < text.length) {
      final textContent = text.substring(currentIndex);
      if (textContent.isNotEmpty) {
        segments.add(TextSegment(textContent));
      }
    }
    
    if (segments.isEmpty) {
      segments.add(TextSegment(text));
    }
    
    return ParsedMessage(segments);
  }
  
  List<LaTeXSegment> extractLaTeX(String text) {
    final parsed = parseMessage(text);
    return parsed.segments.whereType<LaTeXSegment>().toList();
  }
}

class _LaTeXMatch {
  final RegExpMatch match;
  final bool isBlock;
  final bool isAlt;
  _LaTeXMatch(this.match, this.isBlock, this.isAlt);
}

class ParsedMessage {
  final List<MessageSegment> segments;
  ParsedMessage(this.segments);
  bool get hasLaTeX => segments.any((s) => s is LaTeXSegment);
}

abstract class MessageSegment {
  const MessageSegment();
}

class TextSegment extends MessageSegment {
  final String content;
  const TextSegment(this.content);
}

class LaTeXSegment extends MessageSegment {
  final String content;
  final bool isBlock;
  final int startIndex;
  final int endIndex;
  const LaTeXSegment({
    required this.content,
    required this.isBlock,
    required this.startIndex,
    required this.endIndex,
  });
}
