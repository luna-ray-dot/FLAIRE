import 'package:dio/dio.dart';
import '../config/ai_config.dart';
import '../utils/logger.dart';

/// Service for automatically generating conversation titles using AI
class ChatTitleGenerationService {
  final Dio _dio = Dio();

  /// Generate a title for a conversation based on the first few messages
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
          .join('\n');

      Logger.info('Generating title for conversation...');

      // Use AI to generate a concise title
      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AIConfig.openAIKey}',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system',
              'content':
                  'Generate a short, descriptive title (max 5 words) for this conversation. Return only the title, nothing else. Make it concise and relevant to the main topic.'
            },
            {
              'role': 'user',
              'content':
                  'Generate a title for this conversation:\n\n$conversationContext'
            }
          ],
          'max_tokens': 20,
          'temperature': 0.7,
        },
      );

      final title =
          response.data['choices'][0]['message']['content']?.trim() ?? '';

      if (title.isNotEmpty) {
        Logger.info('Generated title: $title');
        return _cleanTitle(title);
      }

      return _generateFallbackTitle(messages.first['content'] ?? '');
    } catch (e) {
      Logger.error('Error generating conversation title: $e');
      return _generateFallbackTitle(messages.first['content'] ?? '');
    }
  }

  /// Generate title from user's first message (fallback)
  String _generateFallbackTitle(String firstMessage) {
    if (firstMessage.isEmpty) {
      return 'New Conversation';
    }

    // Take first sentence or first 40 characters
    String title = firstMessage.split(RegExp(r'[.!?]')).first.trim();

    if (title.length > 40) {
      title = '${title.substring(0, 37)}...';
    }

    return title;
  }

  /// Clean and format the generated title
  String _cleanTitle(String title) {
    // Remove quotes if present
    title = title.replaceAll(RegExp(r'''^["']+|["']+$'''), '');

    // Remove "Title:" prefix if AI added it
    title = title.replaceAll(
        RegExp(r'^(Title:|Topic:)\s*', caseSensitive: false), '');

    // Capitalize first letter
    if (title.isNotEmpty) {
      title = title[0].toUpperCase() + title.substring(1);
    }

    // Limit length
    if (title.length > 50) {
      title = '${title.substring(0, 47)}...';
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
      final response = await _dio.post(
        'https://api.openai.com/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AIConfig.openAIKey}',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'system',
              'content':
                  'Create a very short title (3-5 words max) that captures the essence of this summary. Return only the title.'
            },
            {'role': 'user', 'content': summary}
          ],
          'max_tokens': 15,
          'temperature': 0.5,
        },
      );

      final title =
          response.data['choices'][0]['message']['content']?.trim() ?? '';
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
