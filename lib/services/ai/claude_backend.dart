import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../config/ai_config.dart';
import '../../core/result/result.dart';
import 'ai_backend.dart';

/// OpenAI backend for creative and empathetic AI tasks
/// Note: File named "claude_backend.dart" for compatibility but uses OpenAI API
/// Leverages OpenAI's GPT-4o for nuanced conversations
class ClaudeBackend implements AIBackend {
  ClaudeBackend({
    required String apiKey,
    Dio? dio,
  }) : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: AIConfig.openAIBaseUrl,
              headers: {
                'Authorization': 'Bearer $apiKey',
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

      final model =
          requestBody['model'] as String? ?? AIConfig.openAIModel; // gpt-4o
      final maxTokens = requestBody['max_tokens'] as int? ?? 4096;
      final temperature =
          (requestBody['temperature'] as num?)?.toDouble() ?? 0.7;

      // Build request payload (OpenAI format is already correct)
      final payload = {
        'model': model,
        'max_tokens': maxTokens,
        'temperature': temperature,
        'messages': messages,
      };

      // Make API request
      final response = await _dio.post('/chat/completions', data: payload);

      // Response is already in OpenAI format
      final data = response.data as Map<String, dynamic>;

      // Validate response
      final choices = data['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        return Result.error('Empty response from OpenAI');
      }

      // Add backend identifier
      data['backend'] = 'claude'; // Keep name for compatibility

      return Result.success(data);
    } on DioException catch (e) {
      debugPrint('OpenAI API error: ${e.response?.data ?? e.message}');
      return Result.error(
          'OpenAI API error: ${e.response?.data?['error']?['message'] ?? e.message}');
    } catch (e, stackTrace) {
      debugPrint('OpenAI backend error: $e\n$stackTrace');
      return Result.error('OpenAI error: ${e.toString()}');
    }
  }

  /// Get model capabilities
  Map<String, dynamic> getCapabilities() {
    return {
      'multimodal': true,
      'vision': true,
      'maxContextTokens': 128000, // GPT-4o context window
      'maxOutputTokens': 16384,
      'supportedTasks': [
        'creative_writing',
        'tutoring',
        'empathetic_conversation',
        'detailed_explanations',
        'long_context_analysis',
        'code_generation',
        'vision_analysis',
      ],
      'strengths': [
        'Nuanced understanding',
        'Long-form content',
        'Empathetic responses',
        'Technical accuracy',
        'Vision capabilities',
      ],
      'costTier': 'medium',
    };
  }
}
