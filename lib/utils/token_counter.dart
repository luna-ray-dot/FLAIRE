/// Utility for estimating token counts in text
/// 
/// This provides approximate token counts using simple heuristics.
/// For production, consider using tiktoken or similar libraries.
class TokenCounter {
  TokenCounter._();

  /// Estimate token count for text (approximation)
  /// 
  /// Rule of thumb: 1 token ≈ 4 characters or 0.75 words
  /// This is a rough estimate and may vary by model
  static int estimateTokens(String text) {
    if (text.isEmpty) return 0;
    
    // Remove extra whitespace
    final cleanText = text.trim();
    
    // Count by characters (1 token ≈ 4 chars)
    final charCount = cleanText.length;
    final charTokens = (charCount / 4).ceil();
    
    // Count by words (1 token ≈ 0.75 words)
    final wordCount = cleanText.split(RegExp(r'\s+')).length;
    final wordTokens = (wordCount / 0.75).ceil();
    
    // Use average of both methods for better accuracy
    return ((charTokens + wordTokens) / 2).ceil();
  }

  /// Estimate tokens for a list of messages
  static int estimateMessagesTokens(List<String> messages) {
    if (messages.isEmpty) return 0;
    
    int total = 0;
    for (final message in messages) {
      total += estimateTokens(message);
      // Add overhead for message formatting (role, delimiters, etc.)
      total += 4; // Approximate overhead per message
    }
    
    return total;
  }

  /// Format token count for display
  static String formatTokenCount(int tokens) {
    if (tokens < 1000) {
      return '$tokens';
    } else if (tokens < 1000000) {
      final k = (tokens / 1000).toStringAsFixed(1);
      return '${k}K';
    } else {
      final m = (tokens / 1000000).toStringAsFixed(2);
      return '${m}M';
    }
  }

  /// Calculate percentage of context window used
  static double calculateContextUsage(int tokens, int contextWindow) {
    if (contextWindow == 0) return 0;
    return (tokens / contextWindow) * 100;
  }

  /// Format context usage for display
  static String formatContextUsage(int tokens, int contextWindow) {
    final percentage = calculateContextUsage(tokens, contextWindow);
    return '${percentage.toStringAsFixed(1)}%';
  }

  /// Get warning level for context usage
  /// Returns: 'safe' (< 50%), 'warning' (50-80%), 'danger' (> 80%)
  static String getUsageWarningLevel(int tokens, int contextWindow) {
    final percentage = calculateContextUsage(tokens, contextWindow);
    
    if (percentage < 50) {
      return 'safe';
    } else if (percentage < 80) {
      return 'warning';
    } else {
      return 'danger';
    }
  }

  /// Get color for context usage indicator
  static int getUsageColor(int tokens, int contextWindow) {
    final level = getUsageWarningLevel(tokens, contextWindow);
    
    switch (level) {
      case 'safe':
        return 0xFF4CAF50; // Green
      case 'warning':
        return 0xFFFF9800; // Orange
      case 'danger':
        return 0xFFF44336; // Red
      default:
        return 0xFF9E9E9E; // Grey
    }
  }

  /// Estimate tokens for code blocks (usually more dense)
  static int estimateCodeTokens(String code) {
    if (code.isEmpty) return 0;
    
    // Code is usually more token-dense
    // Use 1 token ≈ 3 characters for code
    final charCount = code.trim().length;
    return (charCount / 3).ceil();
  }

  /// Estimate total tokens including system prompts
  static int estimateTotalWithSystem({
    required List<String> messages,
    required String systemPrompt,
  }) {
    int total = 0;
    
    // System prompt tokens
    total += estimateTokens(systemPrompt);
    
    // Message tokens
    total += estimateMessagesTokens(messages);
    
    // Add overhead for API formatting
    total += 10; // Base API overhead
    
    return total;
  }
}
