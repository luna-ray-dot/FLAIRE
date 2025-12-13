import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../config/ai_config.dart';
import '../../core/result/result.dart';
import 'ai_backend.dart';

/// Claude backend for creative and empathetic AI tasks
/// Leverages Anthropic's Claude Sonnet 4.5 for nuanced conversations
class ClaudeBackend implements AIBackend {
  ClaudeBackend({
    required String apiKey,
    Dio? dio,
  }) : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: AIConfig.claudeBaseUrl,
              headers: {
                'x-api-key': apiKey,
                'anthropic-version': AIConfig.claudeVersion,
                'Content-Type': 'application/json',
              },
              connectTimeout: const Duration(seconds: 30),
              receiveTimeout: const Duration(seconds: 60),
            ));

  final Dio _dio;

  @override
  String get name => 'claude';

  @override
  bool get supportsStreaming => true;

  @override
  Future<Result<Map<String, dynamic>>> chat(
      Map<String, dynamic> requestBody) async {
    try {
      // Extract parameters
      final messages = requestBody['messages'] as List<dynamic>? ?? [];
      if (messages.isEmpty) {
        return Result.error('No messages provided');
      }

      final model = requestBody['model'] as String? ??
          AIConfig.claudeModel; // claude-sonnet-4-20250514
      final maxTokens = requestBody['max_tokens'] as int? ?? 4096;
      final temperature =
          (requestBody['temperature'] as num?)?.toDouble() ?? 0.7;

      // Convert OpenAI-style messages to Claude format
      final claudeMessages = _convertMessages(messages);
      if (claudeMessages.isEmpty) {
        return Result.error('No valid messages to send');
      }

      // Extract system message if present
      String? systemMessage;
      for (final msg in messages) {
        if (msg is Map<String, dynamic> && msg['role'] == 'system') {
          systemMessage = msg['content'] as String?;
          break;
        }
      }

      // Build request payload
      final payload = {
        'model': model,
        'max_tokens': maxTokens,
        'temperature': temperature,
        'messages': claudeMessages,
        if (systemMessage != null) 'system': systemMessage,
      };

      // Make API request
      final response = await _dio.post('/messages', data: payload);

      // Extract response
      final data = response.data as Map<String, dynamic>;
      final content = data['content'] as List<dynamic>? ?? [];

      if (content.isEmpty) {
        return Result.error('Empty response from Claude');
      }

      // Extract text from content blocks
      final textContent = content
          .where((block) =>
              block is Map<String, dynamic> && block['type'] == 'text')
          .map((block) => (block as Map<String, dynamic>)['text'] as String)
          .join('\n');

      if (textContent.isEmpty) {
        return Result.error('No text content in Claude response');
      }

      // Convert to OpenAI-compatible format
      final usage = data['usage'] as Map<String, dynamic>? ?? {};
      return Result.success({
        'choices': [
          {
            'message': {
              'role': 'assistant',
              'content': textContent,
            },
            'finish_reason': data['stop_reason'] ?? 'stop',
            'index': 0,
          }
        ],
        'usage': {
          'prompt_tokens': usage['input_tokens'] ?? 0,
          'completion_tokens': usage['output_tokens'] ?? 0,
          'total_tokens':
              (usage['input_tokens'] ?? 0) + (usage['output_tokens'] ?? 0),
        },
        'model': model,
        'backend': 'claude',
      });
    } on DioException catch (e) {
      debugPrint('Claude API error: ${e.response?.data ?? e.message}');
      return Result.error(
          'Claude API error: ${e.response?.data?['error']?['message'] ?? e.message}');
    } catch (e, stackTrace) {
      debugPrint('Claude backend error: $e\n$stackTrace');
      return Result.error('Claude error: ${e.toString()}');
    }
  }

  /// Convert OpenAI-style messages to Claude format
  List<Map<String, dynamic>> _convertMessages(List<dynamic> messages) {
    final claudeMessages = <Map<String, dynamic>>[];

    for (final msg in messages) {
      if (msg is! Map<String, dynamic>) continue;

      final role = msg['role'] as String? ?? 'user';
      final content = msg['content'] as String? ?? '';

      // Skip system messages (handled separately)
      if (role == 'system') continue;

      // Map assistant role
      final claudeRole = role == 'assistant' ? 'assistant' : 'user';

      if (content.isNotEmpty) {
        claudeMessages.add({
          'role': claudeRole,
          'content': content,
        });
      }
    }

    return claudeMessages;
  }

  /// Get model capabilities
  Map<String, dynamic> getCapabilities() {
    return {
      'multimodal': false,
      'vision': false,
      'maxContextTokens': 200000, // Claude 3.5 Sonnet context window
      'maxOutputTokens': 8192,
      'supportedTasks': [
        'creative_writing',
        'tutoring',
        'empathetic_conversation',
        'detailed_explanations',
        'long_context_analysis',
        'code_generation',
      ],
      'strengths': [
        'Nuanced understanding',
        'Long-form content',
        'Empathetic responses',
        'Technical accuracy',
      ],
      'costTier': 'medium',
    };
  }
}
