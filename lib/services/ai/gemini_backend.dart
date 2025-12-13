import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../../config/ai_config.dart';
import '../../core/result/result.dart';
import 'ai_backend.dart';

/// Gemini backend for multimodal AI tasks (text, image, vision)
/// Uses Gemini 2.5 Flash for text and multimodal processing
/// Uses Imagen 3 for image generation (via GeminiService)
class GeminiBackend implements AIBackend {
  GeminiBackend({required String apiKey})
      : _model = GenerativeModel(
          model: AIConfig.geminiTextModel, // gemini-2.5-flash
          apiKey: apiKey,
          generationConfig: GenerationConfig(
            temperature: 0.7,
            topK: 40,
            topP: 0.95,
            maxOutputTokens: 4096,
          ),
          safetySettings: [
            SafetySetting(
              HarmCategory.harassment,
              HarmBlockThreshold.medium,
            ),
            SafetySetting(
              HarmCategory.hateSpeech,
              HarmBlockThreshold.medium,
            ),
            SafetySetting(
              HarmCategory.sexuallyExplicit,
              HarmBlockThreshold.medium,
            ),
            SafetySetting(
              HarmCategory.dangerousContent,
              HarmBlockThreshold.medium,
            ),
          ],
        ),
        // Gemini 2.5 Flash supports vision natively - no separate model needed
        _visionModel = GenerativeModel(
          model: AIConfig.geminiTextModel, // gemini-2.5-flash has vision
          apiKey: apiKey,
        );

  final GenerativeModel _model;
  final GenerativeModel _visionModel;

  @override
  String get name => 'gemini';

  @override
  bool get supportsStreaming => true;

  @override
  Future<Result<Map<String, dynamic>>> chat(
      Map<String, dynamic> requestBody) async {
    try {
      // Extract messages from request
      final messages = requestBody['messages'] as List<dynamic>? ?? [];
      if (messages.isEmpty) {
        return Result.error('No messages provided');
      }

      // Check if request contains images (multimodal)
      final hasImages = requestBody.containsKey('images') &&
          requestBody['images'] is List &&
          (requestBody['images'] as List).isNotEmpty;

      // Convert messages to Gemini format
      final content = _convertMessages(messages);

      // Use vision model if images present, otherwise standard model
      final model = hasImages ? _visionModel : _model;

      // Add images to content if present
      if (hasImages) {
        final images = requestBody['images'] as List;
        for (final imageData in images) {
          if (imageData is Map<String, dynamic>) {
            final bytes = imageData['bytes'] as Uint8List?;
            final mimeType = imageData['mimeType'] as String? ?? 'image/jpeg';
            if (bytes != null) {
              content.add(DataPart(mimeType, bytes));
            }
          }
        }
      }

      // Generate response
      final response = await model.generateContent([Content.multi(content)]);

      // Extract text from response
      final text = response.text ?? '';
      if (text.isEmpty) {
        return Result.error('Empty response from Gemini');
      }

      // Build OpenAI-compatible response format
      return Result.success({
        'choices': [
          {
            'message': {
              'role': 'assistant',
              'content': text,
            },
            'finish_reason': 'stop',
            'index': 0,
          }
        ],
        'usage': {
          'prompt_tokens': _estimateTokens(messages),
          'completion_tokens': _estimateTokens([text]),
          'total_tokens': _estimateTokens(messages) + _estimateTokens([text]),
        },
        'model': AIConfig.geminiTextModel, // gemini-2.5-flash
        'backend': 'gemini',
      });
    } catch (e, stackTrace) {
      debugPrint('Gemini backend error: $e\n$stackTrace');
      return Result.error('Gemini API error: ${e.toString()}');
    }
  }

  /// Convert OpenAI-style messages to Gemini content parts
  List<Part> _convertMessages(List<dynamic> messages) {
    final parts = <Part>[];

    for (final msg in messages) {
      if (msg is! Map<String, dynamic>) continue;

      final role = msg['role'] as String? ?? 'user';
      final content = msg['content'] as String? ?? '';

      // Gemini uses user/model roles, map assistant->model
      final geminiRole = role == 'assistant' ? 'model' : 'user';

      // Only add user messages to prompt (Gemini handles conversation differently)
      if (geminiRole == 'user' && content.isNotEmpty) {
        parts.add(TextPart(content));
      }
    }

    return parts;
  }

  /// Estimate token count (rough approximation: 1 token ≈ 4 characters)
  int _estimateTokens(List<dynamic> texts) {
    var totalChars = 0;
    for (final text in texts) {
      if (text is String) {
        totalChars += text.length;
      } else if (text is Map && text.containsKey('content')) {
        totalChars += (text['content'] as String).length;
      }
    }
    return (totalChars / 4).ceil();
  }

  /// Get model capabilities
  Map<String, dynamic> getCapabilities() {
    return {
      'multimodal': true,
      'vision': true,
      'maxContextTokens': 30720, // Gemini Pro context window
      'maxOutputTokens': 2048,
      'supportedMimeTypes': [
        'image/jpeg',
        'image/png',
        'image/webp',
        'image/heic',
        'image/heif'
      ],
      'supportedTasks': [
        'chat',
        'vision',
        'image_understanding',
        'document_analysis',
        'multimodal_reasoning',
      ],
      'costTier': 'low', // Gemini is cost-effective
    };
  }
}
