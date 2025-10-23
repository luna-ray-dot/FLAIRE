import 'package:flutter/foundation.dart';
import '../../core/result/result.dart';
import 'ai_backend.dart';

class AIRouter {
  AIRouter({required List<AIBackend> backends}) : _backends = backends;

  final List<AIBackend> _backends;

  /// Intelligent backend selection based on task classification
  /// Task routing heuristics:
  /// - 'creative' | 'tutoring' | 'empathetic' → Claude (nuanced understanding)
  /// - 'multimodal' | 'vision' | 'image' → Gemini (vision capabilities)
  /// - 'factual' | 'summarization' | 'qa' → OpenAI (reliable factual responses)
  /// - 'transcription' | 'voice' → Whisper (speech-to-text)
  /// - 'image_generation' | 'visual' → DALL-E (text-to-image)
  AIBackend _pickBackend(Map<String, dynamic> request) {
    // Extract task type if specified
    final task = request['task'] as String?;
    final messages = request['messages'] as List<dynamic>? ?? [];
    final hasImages = request.containsKey('images') &&
        request['images'] is List &&
        (request['images'] as List).isNotEmpty;

    // Task-based routing
    if (task != null) {
      final taskLower = task.toLowerCase();

      // Creative/Empathetic tasks → Claude
      if (_isCreativeTask(taskLower)) {
        final claude = _findBackend('claude');
        if (claude != null) {
          debugPrint('AIRouter: Routing $task to Claude (creative/empathetic)');
          return claude;
        }
      }

      // Multimodal/Vision tasks → Gemini
      if (_isMultimodalTask(taskLower) || hasImages) {
        final gemini = _findBackend('gemini');
        if (gemini != null) {
          debugPrint('AIRouter: Routing $task to Gemini (multimodal/vision)');
          return gemini;
        }
      }

      // Image generation → DALL-E
      if (_isImageGenerationTask(taskLower)) {
        final dalle = _findBackend('dalle');
        if (dalle != null) {
          debugPrint('AIRouter: Routing $task to DALL-E (image generation)');
          return dalle;
        }
      }

      // Transcription → Whisper
      if (_isTranscriptionTask(taskLower)) {
        final whisper = _findBackend('whisper');
        if (whisper != null) {
          debugPrint('AIRouter: Routing $task to Whisper (transcription)');
          return whisper;
        }
      }
    }

    // Content-based routing (analyze message keywords)
    if (messages.isNotEmpty) {
      final lastMessage = messages.last;
      if (lastMessage is Map<String, dynamic>) {
        final content = (lastMessage['content'] as String? ?? '').toLowerCase();

        // Check for creative keywords
        if (_containsCreativeKeywords(content)) {
          final claude = _findBackend('claude');
          if (claude != null) {
            debugPrint(
                'AIRouter: Content analysis → Claude (creative keywords)');
            return claude;
          }
        }

        // Check for visual keywords when images present
        if (hasImages && _containsVisualKeywords(content)) {
          final gemini = _findBackend('gemini');
          if (gemini != null) {
            debugPrint(
                'AIRouter: Content analysis → Gemini (visual keywords + images)');
            return gemini;
          }
        }
      }
    }

    // Image content routing
    if (hasImages) {
      final gemini = _findBackend('gemini');
      if (gemini != null) {
        debugPrint('AIRouter: Images detected → Gemini (multimodal)');
        return gemini;
      }
    }

    // Default fallback: OpenAI (reliable general-purpose model)
    final openai = _findBackend('openai');
    if (openai != null) {
      debugPrint(
          'AIRouter: Default routing → OpenAI (general-purpose fallback)');
      return openai;
    }

    // Ultimate fallback: first available backend
    debugPrint(
        'AIRouter: Fallback to first available backend: ${_backends.first.name}');
    return _backends.first;
  }

  /// Find backend by name
  AIBackend? _findBackend(String name) {
    try {
      return _backends
          .firstWhere((b) => b.name.toLowerCase() == name.toLowerCase());
    } catch (_) {
      return null;
    }
  }

  /// Check if task is creative/empathetic
  bool _isCreativeTask(String task) {
    const creativeKeywords = [
      'creative',
      'story',
      'essay',
      'tutoring',
      'tutor',
      'explain',
      'empathetic',
      'conversation',
      'discussion',
      'detailed',
      'elaborate',
    ];
    return creativeKeywords.any((keyword) => task.contains(keyword));
  }

  /// Check if task is multimodal/vision
  bool _isMultimodalTask(String task) {
    const multimodalKeywords = [
      'multimodal',
      'vision',
      'image',
      'photo',
      'picture',
      'visual',
      'analyze',
      'describe',
      'identify',
    ];
    return multimodalKeywords.any((keyword) => task.contains(keyword));
  }

  /// Check if task is image generation
  bool _isImageGenerationTask(String task) {
    const imageGenKeywords = [
      'generate',
      'create',
      'draw',
      'visualize',
      'image_generation',
      'visual',
      'diagram',
      'illustration',
    ];
    return imageGenKeywords.any((keyword) => task.contains(keyword));
  }

  /// Check if task is transcription
  bool _isTranscriptionTask(String task) {
    const transcriptionKeywords = [
      'transcribe',
      'transcription',
      'voice',
      'audio',
      'speech',
      'stt',
    ];
    return transcriptionKeywords.any((keyword) => task.contains(keyword));
  }

  /// Check if content contains creative keywords
  bool _containsCreativeKeywords(String content) {
    const creativeKeywords = [
      'explain',
      'elaborate',
      'describe',
      'tell me',
      'why',
      'how',
      'discuss',
      'write',
      'essay',
      'story',
    ];
    return creativeKeywords.any((keyword) => content.contains(keyword));
  }

  /// Check if content contains visual keywords
  bool _containsVisualKeywords(String content) {
    const visualKeywords = [
      'image',
      'photo',
      'picture',
      'what do you see',
      'describe',
      'analyze',
      'identify',
      'recognize',
    ];
    return visualKeywords.any((keyword) => content.contains(keyword));
  }

  /// Route chat request through intelligent backend selection
  Future<Result<Map<String, dynamic>>> chat(
      Map<String, dynamic> requestBody) async {
    final backend = _pickBackend(requestBody);

    // Try primary backend with fallback chain
    var result = await backend.chat(requestBody);

    // If primary fails, try fallback chain
    if (!result.isSuccess) {
      debugPrint(
          'AIRouter: Primary backend ${backend.name} failed, trying fallbacks');

      // Try remaining backends in order
      for (final fallback in _backends) {
        if (fallback.name == backend.name) continue; // Skip primary

        debugPrint('AIRouter: Attempting fallback to ${fallback.name}');
        result = await fallback.chat(requestBody);

        if (result.isSuccess) {
          debugPrint('AIRouter: Fallback to ${fallback.name} succeeded');
          break;
        }
      }
    }

    return result;
  }

  /// Get available backend names
  List<String> getAvailableBackends() {
    return _backends.map((b) => b.name).toList();
  }

  /// Get backend by name
  AIBackend? getBackend(String name) {
    return _findBackend(name);
  }
}
