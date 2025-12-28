import '../utils/logger.dart';
import 'ai_proxy_service.dart';

/// Service for automatically generating conversation titles using AI
class ChatTitleGenerationService {
  final AIProxyService _aiProxy = AIProxyService();

  /// Generate a title for a conversation based on the first few messages
  /// Uses advanced AI prompt engineering to match ChatGPT/Claude quality
  Future<String> generateConversationTitle({
    required List<Map<String, String>> messages,
    int maxMessages = 3,
  }) async {
    try {
      if (messages.isEmpty) {
        return 'New Conversation';
      }

      // Take first few messages for context
      final contextMessages = messages.take(maxMessages).toList();
      final conversationContext = contextMessages
          .map((msg) => '${msg['role']}: ${msg['content']}')
          .join('\n\n');

      Logger.info('Generating intelligent title for conversation...');

      // Use AI Proxy with enhanced prompt matching ChatGPT/Claude quality
      final response = await _aiProxy.openaiChat(
        messages: [
          {
            'role': 'system',
            'content':
                '''You are a conversation title generator that creates titles exactly like ChatGPT and Claude do.

CRITICAL RULES:
1. Create a SHORT, SPECIFIC title (2-5 words maximum)
2. Focus on the MAIN TOPIC or ACTION the user wants
3. Use natural, descriptive language
4. NO quotes, NO punctuation at end, NO emojis
5. Start with capital letter, use title case
6. Be SPECIFIC - avoid generic titles

EXAMPLES OF PERFECT TITLES:
- "How do I solve quadratic equations?" → "Solving Quadratic Equations"
- "What's the best way to learn Python?" → "Learning Python Tips"
- "Explain photosynthesis to me" → "Photosynthesis Explained"
- "Help me with my calculus homework" → "Calculus Homework Help"
- "Can you write a poem about love?" → "Love Poem Request"
- "What are the planets in our solar system?" → "Solar System Planets"
- "Debug this JavaScript code" → "JavaScript Debugging"
- "Create a meal plan for weight loss" → "Weight Loss Meal Plan"
- "History of World War II" → "World War II History"
- "Tips for job interview" → "Job Interview Tips"

BAD TITLES TO AVOID:
- "New Chat" (too generic)
- "Question about topic" (too vague)
- "Help with something" (not specific)
- "User asking about..." (awkward phrasing)
- "Conversation about..." (unnecessary prefix)

Return ONLY the title, nothing else. No explanations.'''
          },
          {
            'role': 'user',
            'content':
                'Create a short, specific title for this conversation:\n\n$conversationContext'
          }
        ],
        model: 'gpt-4o-mini', // Use GPT-4o-mini for better quality
        maxTokens: 20,
        temperature: 0.2, // Lower temperature for more consistent quality
      );

      final title = response.content.trim();

      if (title.isNotEmpty && title.length > 2) {
        Logger.info('Generated intelligent title: $title');
        return _cleanTitle(title);
      }

      return _generateFallbackTitle(messages.first['content'] ?? '');
    } catch (e) {
      Logger.error('Error generating conversation title: $e');
      return _generateFallbackTitle(messages.first['content'] ?? '');
    }
  }

  /// Generate title from user's first message (fallback)
  /// Smart extraction that mimics ChatGPT/Claude style
  String _generateFallbackTitle(String firstMessage) {
    if (firstMessage.isEmpty) {
      return 'New Conversation';
    }

    // Remove common question words and clean up
    String title = firstMessage
        .replaceFirst(
            RegExp(
                r'^(how do i|how to|can you|could you|please|help me|explain|what is|what are|tell me about|i want to|i need to|i would like to)\s+',
                caseSensitive: false),
            '')
        .split(RegExp(r'[.!?]'))
        .first
        .trim();

    // Capitalize first letter of each major word (title case)
    title = _toTitleCase(title);

    // Limit length smartly
    if (title.length > 40) {
      // Try to cut at word boundary
      final words = title.substring(0, 50).split(' ');
      words.removeLast(); // Remove potentially cut-off word
      title = '${words.join(' ')}...';
    }

    return title.isNotEmpty
        ? title
        : firstMessage.substring(0, firstMessage.length.clamp(0, 40));
  }

  /// Convert string to title case (capitalize first letter of each word)
  String _toTitleCase(String text) {
    if (text.isEmpty) return text;

    final words = text.split(' ');
    final titleCased = words.map((word) {
      if (word.isEmpty) return word;

      // Don't capitalize small words unless they're first
      final smallWords = {
        'a',
        'an',
        'and',
        'as',
        'at',
        'but',
        'by',
        'for',
        'in',
        'of',
        'on',
        'or',
        'the',
        'to',
        'with'
      };
      if (word != words.first && smallWords.contains(word.toLowerCase())) {
        return word.toLowerCase();
      }

      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).toList();

    return titleCased.join(' ');
  }

  /// Clean and format the generated title to match Gemini/ChatGPT style
  String _cleanTitle(String title) {
    // Remove quotes if present (single or double)
    title = title.replaceAll(RegExp(r'''^["'`]+|["'`]+$'''), '');

    // Remove common AI-added prefixes
    title = title.replaceAll(
        RegExp(r'^(Title:|Topic:|Subject:|Conversation:|Chat:)\s*',
            caseSensitive: false),
        '');

    // Remove trailing punctuation (periods, exclamation marks, question marks)
    title = title.replaceAll(RegExp(r'[.!?]+$'), '');

    // Remove "A conversation about" or "Discussion about" type prefixes
    title = title.replaceAll(
        RegExp(
            r'^(A conversation (about|on)|Discussion (about|on)|Chat (about|on))\s+',
            caseSensitive: false),
        '');

    // Capitalize first letter (rest stays as AI generated)
    if (title.isNotEmpty) {
      title = title[0].toUpperCase() + title.substring(1);
    }

    // Limit length smartly (at word boundary)
    if (title.length > 60) {
      final words = title.substring(0, 60).split(' ');
      if (words.length > 1) {
        words.removeLast(); // Remove potentially cut-off word
        title = words.join(' ');
      } else {
        title = title.substring(0, 57);
      }
      title = '$title...';
    }

    return title.trim();
  }

  /// Update conversation title in database
  Future<void> updateConversationTitle({
    required String conversationId,
    required String title,
    required Function(String, String) onTitleUpdated,
  }) async {
    try {
      await onTitleUpdated(conversationId, title);
      Logger.info('Conversation title updated: $conversationId -> $title');
    } catch (e) {
      Logger.error('Error updating conversation title: $e');
    }
  }

  /// Generate title from conversation summary
  Future<String> generateTitleFromSummary(String summary) async {
    try {
      final response = await _aiProxy.openaiChat(
        messages: [
          {
            'role': 'system',
            'content':
                'Create a very short title (3-5 words max) that captures the essence of this summary. Return only the title.'
          },
          {'role': 'user', 'content': summary}
        ],
        model: 'gpt-3.5-turbo',
        maxTokens: 15,
        temperature: 0.5,
      );

      final title = response.content.trim();
      return _cleanTitle(title);
    } catch (e) {
      Logger.error('Error generating title from summary: $e');
      return 'Conversation';
    }
  }

  /// Batch generate titles for multiple conversations
  Future<Map<String, String>> batchGenerateTitles({
    required Map<String, List<Map<String, String>>> conversations,
  }) async {
    final Map<String, String> titles = {};

    for (final entry in conversations.entries) {
      final conversationId = entry.key;
      final messages = entry.value;

      try {
        final title = await generateConversationTitle(messages: messages);
        titles[conversationId] = title;

        // Add small delay to avoid rate limiting
        await Future.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        Logger.error('Error generating title for $conversationId: $e');
        titles[conversationId] = 'New Conversation';
      }
    }

    return titles;
  }
}
