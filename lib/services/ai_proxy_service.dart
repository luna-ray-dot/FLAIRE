import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';
import '../config/ai_config.dart';
import 'image_generation_service.dart';
import 'input_sanitization_service.dart';

/// Secure AI Proxy Service
///
/// This service routes all AI API calls through Firebase Cloud Functions,
/// keeping API keys secure on the backend. It provides:
/// - Unified interface for Claude, OpenAI, and Gemini
/// - Automatic rate limit handling with retry
/// - Usage tracking and cost estimation
/// - Fallback between providers
/// - Type-safe response handling
/// - Prompt injection protection on all inputs
class AIProxyService {
  factory AIProxyService() => _instance;
  AIProxyService._internal();
  static final AIProxyService _instance = AIProxyService._internal();

  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ImageGenerationService _imageService = ImageGenerationService();
  final InputSanitizationService _sanitizer = InputSanitizationService();

  // Cache for rate limit info
  final Map<String, _RateLimitInfo> _rateLimitCache = {};

  // ============================================================================
  // PROVIDER ENUM
  // ============================================================================

  /// Supported AI providers
  static const String providerClaude = 'claude';
  static const String providerOpenAI = 'openai';
  static const String providerGemini = 'gemini';

  // ============================================================================
  // AUTHENTICATION CHECK
  // ============================================================================

  void _ensureAuthenticated() {
    if (_auth.currentUser == null) {
      throw AIProxyException('User must be authenticated to use AI services');
    }
  }

  // ============================================================================
  // CLAUDE API (Primary AI Core)
  // ============================================================================

  /// Send a chat message to Claude (Sonnet 4.5)
  ///
  /// [messages] - List of conversation messages with 'role' and 'content'
  /// [model] - Model to use (default: claude-sonnet-4-20250514)
  /// [systemPrompt] - System instruction for the AI
  /// [maxTokens] - Maximum response tokens (default: 4096)
  /// [temperature] - Response randomness 0-1 (default: 0.7)
  Future<AIResponse> claudeChat({
    required List<Map<String, String>> messages,
    String? model,
    String? systemPrompt,
    int maxTokens = 4096,
    double temperature = 0.7,
  }) async {
    _ensureAuthenticated();

    try {
      // SECURITY: Sanitize all user messages against prompt injection
      final sanitizedMessages = messages.map((msg) {
        if (msg['role'] == 'user') {
          final content = msg['content'] ?? '';
          final sanitized = _sanitizer.sanitizeForAI(content);
          if (sanitized != content) {
            Logger.warning('AIProxyService: User message was sanitized for security');
          }
          return {'role': msg['role']!, 'content': sanitized};
        }
        return msg;
      }).toList();
      
      final callable = _functions.httpsCallable('claudeChat');
      final result = await callable.call<Map<String, dynamic>>({
        'messages': sanitizedMessages,
        'model': model ?? 'claude-sonnet-4-20250514',
        'systemPrompt': systemPrompt,
        'maxTokens': maxTokens,
        'temperature': temperature,
      });

      final data = result.data;
      _updateRateLimitCache('claude', data['rateLimitRemaining'] as int?);

      return AIResponse(
        content: data['content'] as String? ?? '',
        provider: providerClaude,
        model: data['model'] as String? ?? model ?? 'claude-sonnet-4',
        usage: AIUsage.fromMap(data['usage'] as Map<String, dynamic>?),
        rateLimitRemaining: data['rateLimitRemaining'] as int?,
      );
    } on FirebaseFunctionsException catch (e) {
      return _handleFunctionsError(e, 'claudeChat');
    } catch (e) {
      Logger.error('Claude chat error: $e');
      throw AIProxyException('Failed to send message to Claude: $e');
    }
  }

  // ============================================================================
  // OPENAI API (Fallback)
  // ============================================================================

  /// Send a chat message to OpenAI (GPT-4 Turbo)
  Future<AIResponse> openaiChat({
    required List<Map<String, String>> messages,
    String? model,
    int maxTokens = 4096,
    double temperature = 0.7,
    List<Map<String, dynamic>>? functions,
  }) async {
    _ensureAuthenticated();

    try {
      // SECURITY: Sanitize all user messages against prompt injection
      final sanitizedMessages = messages.map((msg) {
        if (msg['role'] == 'user') {
          final content = msg['content'] ?? '';
          final sanitized = _sanitizer.sanitizeForAI(content);
          if (sanitized != content) {
            Logger.warning('AIProxyService: OpenAI user message was sanitized for security');
          }
          return {'role': msg['role']!, 'content': sanitized};
        }
        return msg;
      }).toList();
      
      final callable = _functions.httpsCallable('openaiChat');
      final result = await callable.call<Map<String, dynamic>>({
        'messages': sanitizedMessages,
        'model': model ?? 'gpt-5-mini',
        'maxTokens': maxTokens,
        'temperature': temperature,
        if (functions != null) 'functions': functions,
      });

      final data = result.data;
      _updateRateLimitCache('openai', data['rateLimitRemaining'] as int?);

      return AIResponse(
        content: data['content'] as String? ?? '',
        provider: providerOpenAI,
        model: data['model'] as String? ?? model ?? 'gpt-5-mini',
        usage: AIUsage.fromMap(data['usage'] as Map<String, dynamic>?),
        functionCall: data['functionCall'] as Map<String, dynamic>?,
        rateLimitRemaining: data['rateLimitRemaining'] as int?,
      );
    } on FirebaseFunctionsException catch (e) {
      return _handleFunctionsError(e, 'openaiChat');
    } catch (e) {
      Logger.error('OpenAI chat error: $e');
      throw AIProxyException('Failed to send message to OpenAI: $e');
    }
  }

  // ============================================================================
  // GEMINI API (Multimodal + Media Generation)
  // ============================================================================

  /// Send a chat message to Gemini
  Future<AIResponse> geminiChat({
    required List<Map<String, dynamic>> contents,
    String? model,
    int maxTokens = 4096,
    double temperature = 0.7,
  }) async {
    _ensureAuthenticated();

    try {
      // SECURITY: Sanitize all user content against prompt injection
      final sanitizedContents = contents.map((content) {
        if (content['role'] == 'user' && content['parts'] != null) {
          final parts = (content['parts'] as List).map((part) {
            if (part is Map && part['text'] != null) {
              final sanitized = _sanitizer.sanitizeForAI(part['text'].toString());
              return {'text': sanitized};
            }
            return part;
          }).toList();
          return {...content, 'parts': parts};
        }
        return content;
      }).toList();
      
      final callable = _functions.httpsCallable('geminiChat');
      final result = await callable.call<Map<String, dynamic>>({
        'contents': sanitizedContents,
        'model': model ?? AIConfig.geminiTextModel,
        'maxTokens': maxTokens,
        'temperature': temperature,
      });

      final data = result.data;
      _updateRateLimitCache('gemini', data['rateLimitRemaining'] as int?);

      return AIResponse(
        content: data['content'] as String? ?? '',
        provider: providerGemini,
        model: data['model'] as String? ?? model ?? 'gemini-2.0-flash',
        rateLimitRemaining: data['rateLimitRemaining'] as int?,
      );
    } on FirebaseFunctionsException catch (e) {
      return _handleFunctionsError(e, 'geminiChat');
    } catch (e) {
      Logger.error('Gemini chat error: $e');
      throw AIProxyException('Failed to send message to Gemini: $e');
    }
  }

  // ============================================================================
  // IMAGE GENERATION (DALL-E 3 via ImageGenerationService)
  // ============================================================================

  /// Generate images using DALL-E 3 with subject-aware educational optimization
  ///
  /// [prompt] - Description of the image to generate
  /// [aspectRatio] - Image aspect ratio (default: '1:1', options: '1:1', '16:9', '9:16')
  /// [subject] - Educational subject context (e.g., 'biology', 'chemistry', 'physics')
  /// [quality] - Image quality ('standard' or 'hd')
  Future<ImageGenerationResponse> generateImage({
    required String prompt,
    String aspectRatio = '1:1',
    String subject = 'default',
    String quality = 'standard',
  }) async {
    _ensureAuthenticated();

    try {
      Logger.info('🎨 Generating image with DALL-E 3: $prompt');
      Logger.info('📚 Subject: $subject, Quality: $quality');

      // Map aspect ratio to dimensions
      int width = 1024;
      int height = 1024;

      if (aspectRatio == '16:9') {
        width = 1792;
        height = 1024;
      } else if (aspectRatio == '9:16') {
        width = 1024;
        height = 1792;
      }

      // Use ImageGenerationService which has DALL-E 3 with subject-aware styling and caching
      final imagePath = await _imageService.generateImage(
        prompt: prompt,
        width: width,
        height: height,
        enhance: true,
        subject: subject,
        useCache: true, // Enable caching for faster subsequent generations
      );

      if (imagePath == null) {
        throw AIProxyException('Image generation returned null path');
      }

      // Read file and convert to base64 for response
      final file = await _readImageAsBase64(imagePath);

      final image = GeneratedImage(
        base64Data: file,
        mimeType: 'image/png',
      );

      Logger.info('✅ Image generated successfully with DALL-E 3');

      return ImageGenerationResponse(
        images: [image],
        rateLimitRemaining: null, // DALL-E 3 has different rate limiting
      );
    } catch (e) {
      Logger.error('❌ Image generation error: $e');
      throw AIProxyException('Failed to generate image: $e');
    }
  }

  /// Helper to read image file as base64
  Future<String> _readImageAsBase64(String filePath) async {
    try {
      final file = await File(filePath).readAsBytes();
      return base64Encode(file);
    } catch (e) {
      Logger.error('Failed to read image file: $e');
      rethrow;
    }
  }

  // ============================================================================
  // VIDEO GENERATION (Gemini Veo 3)
  // ============================================================================

  /// Start video generation using Gemini Veo 3
  ///
  /// Returns an operation ID to poll for completion
  Future<VideoGenerationResponse> startVideoGeneration({
    required String prompt,
    int duration = 5,
    String aspectRatio = '16:9',
  }) async {
    _ensureAuthenticated();

    try {
      final callable = _functions.httpsCallable('geminiGenerateVideo');
      final result = await callable.call<Map<String, dynamic>>({
        'prompt': prompt,
        'duration': duration,
        'aspectRatio': aspectRatio,
      });

      final data = result.data;
      _updateRateLimitCache('veo', data['rateLimitRemaining'] as int?);

      return VideoGenerationResponse(
        operationId: data['operationId'] as String? ?? '',
        status: data['status'] as String? ?? 'processing',
        rateLimitRemaining: data['rateLimitRemaining'] as int?,
      );
    } on FirebaseFunctionsException catch (e) {
      throw _handleFunctionsErrorThrow(e, 'startVideoGeneration');
    } catch (e) {
      Logger.error('Video generation error: $e');
      throw AIProxyException('Failed to start video generation: $e');
    }
  }

  /// Check video generation status
  Future<VideoStatusResponse> checkVideoStatus(String operationId) async {
    _ensureAuthenticated();

    try {
      final callable = _functions.httpsCallable('checkVideoStatus');
      final result = await callable.call<Map<String, dynamic>>({
        'operationId': operationId,
      });

      final data = result.data;
      return VideoStatusResponse(
        done: data['done'] as bool? ?? false,
        videoUrl: data['video']?['uri'] as String?,
        error: data['error'] as String?,
      );
    } catch (e) {
      Logger.error('Video status check error: $e');
      throw AIProxyException('Failed to check video status: $e');
    }
  }

  /// Wait for video generation to complete (with polling)
  Future<VideoStatusResponse> waitForVideo(
    String operationId, {
    Duration pollInterval = const Duration(seconds: 5),
    Duration timeout = const Duration(minutes: 10),
  }) async {
    final startTime = DateTime.now();

    while (DateTime.now().difference(startTime) < timeout) {
      final status = await checkVideoStatus(operationId);
      if (status.done) {
        return status;
      }
      if (status.error != null) {
        throw AIProxyException('Video generation failed: ${status.error}');
      }
      await Future.delayed(pollInterval);
    }

    throw AIProxyException('Video generation timed out');
  }

  // ============================================================================
  // UNIFIED AI COMPLETION (Auto-selects best provider)
  // ============================================================================

  /// Send a completion request, automatically selecting the best provider
  ///
  /// This is the recommended method for most use cases. It will:
  /// 1. Try the preferred provider first (if specified)
  /// 2. Fall back to other providers if the first fails
  /// 3. Handle rate limits gracefully
  Future<AIResponse> completion({
    required String prompt,
    String? systemPrompt,
    String? preferredProvider,
    int maxTokens = 4096,
    double temperature = 0.7,
  }) async {
    _ensureAuthenticated();

    try {
      // SECURITY: Sanitize prompt against injection attacks
      final sanitizedPrompt = _sanitizer.sanitizeForAI(prompt);
      if (sanitizedPrompt != prompt) {
        Logger.warning('AIProxyService: Completion prompt was sanitized for security');
      }
      
      final callable = _functions.httpsCallable('aiCompletion');
      final result = await callable.call<Map<String, dynamic>>({
        'prompt': sanitizedPrompt,
        'systemPrompt': systemPrompt,
        'preferredProvider': preferredProvider,
        'maxTokens': maxTokens,
        'temperature': temperature,
      });

      final data = result.data;
      final provider = data['provider'] as String? ?? 'unknown';
      _updateRateLimitCache(provider, data['rateLimitRemaining'] as int?);

      return AIResponse(
        content: data['content'] as String? ?? '',
        provider: provider,
        model: data['model'] as String? ?? 'unknown',
        rateLimitRemaining: data['rateLimitRemaining'] as int?,
      );
    } on FirebaseFunctionsException catch (e) {
      return _handleFunctionsError(e, 'completion');
    } catch (e) {
      Logger.error('AI completion error: $e');
      throw AIProxyException('Failed to complete AI request: $e');
    }
  }

  // ============================================================================
  // CONVENIENCE METHODS
  // ============================================================================

  /// Quick chat with automatic provider selection
  Future<String> chat(String message, {String? systemPrompt}) async {
    final response = await completion(
      prompt: message,
      systemPrompt: systemPrompt,
    );
    return response.content;
  }

  /// Generate study content
  Future<String> generateStudyContent({
    required String topic,
    required String subject,
    String difficulty = 'intermediate',
  }) async {
    final response = await completion(
      prompt:
          'Generate comprehensive study content about $topic in $subject at $difficulty level.',
      systemPrompt: 'You are an expert AI tutor for the Flaire study platform. '
          'Generate clear, educational content with examples and explanations.',
    );
    return response.content;
  }

  /// Generate exam questions
  Future<String> generateQuestions({
    required String topic,
    required String subject,
    int count = 5,
    String difficulty = 'medium',
  }) async {
    final response = await completion(
      prompt:
          '''Generate $count multiple choice questions about $topic in $subject.
Difficulty: $difficulty

Format as JSON array with: question, options (4), correctAnswer, explanation.''',
      systemPrompt: 'You are an expert exam question generator. '
          'Create high-quality, educational multiple choice questions.',
    );
    return response.content;
  }

  /// Explain a concept
  Future<String> explainConcept(String concept, {String? context}) async {
    final response = await completion(
      prompt:
          'Explain this concept clearly: $concept${context != null ? '\nContext: $context' : ''}',
      systemPrompt: 'You are a patient, expert tutor. Explain concepts clearly '
          'with examples, analogies, and step-by-step breakdowns.',
    );
    return response.content;
  }

  // ============================================================================
  // USAGE STATS
  // ============================================================================

  /// Get AI usage statistics for the current user
  Future<AIUsageStats> getUsageStats(
      {DateTime? startDate, DateTime? endDate}) async {
    _ensureAuthenticated();

    try {
      final callable = _functions.httpsCallable('getAIUsageStats');
      final result = await callable.call<Map<String, dynamic>>({
        if (startDate != null) 'startDate': startDate.toIso8601String(),
        if (endDate != null) 'endDate': endDate.toIso8601String(),
      });

      return AIUsageStats.fromMap(result.data);
    } catch (e) {
      Logger.error('Get usage stats error: $e');
      throw AIProxyException('Failed to get usage stats: $e');
    }
  }

  // ============================================================================
  // RATE LIMIT HELPERS
  // ============================================================================

  void _updateRateLimitCache(String provider, int? remaining) {
    if (remaining != null) {
      _rateLimitCache[provider] = _RateLimitInfo(
        remaining: remaining,
        checkedAt: DateTime.now(),
      );
    }
  }

  /// Check if a provider is likely rate limited
  bool isLikelyRateLimited(String provider) {
    final info = _rateLimitCache[provider];
    if (info == null) return false;

    // Cache expires after 1 minute
    if (DateTime.now().difference(info.checkedAt).inMinutes > 1) return false;

    return info.remaining <= 0;
  }

  /// Get remaining requests for a provider
  int? getRateLimitRemaining(String provider) {
    final info = _rateLimitCache[provider];
    if (info == null) return null;
    if (DateTime.now().difference(info.checkedAt).inMinutes > 1) return null;
    return info.remaining;
  }

  // ============================================================================
  // ERROR HANDLING
  // ============================================================================

  AIResponse _handleFunctionsError(
      FirebaseFunctionsException e, String method) {
    Logger.error(
        'Firebase Functions error in $method: ${e.code} - ${e.message}');

    switch (e.code) {
      case 'unauthenticated':
        throw AIProxyException('Please sign in to use AI features');
      case 'resource-exhausted':
        throw RateLimitException(e.message ?? 'Rate limit exceeded');
      case 'unavailable':
        throw AIProxyException('AI service is temporarily unavailable');
      case 'invalid-argument':
        throw AIProxyException('Invalid request: ${e.message}');
      default:
        throw AIProxyException('AI request failed: ${e.message}');
    }
  }

  AIProxyException _handleFunctionsErrorThrow(
      FirebaseFunctionsException e, String method) {
    Logger.error(
        'Firebase Functions error in $method: ${e.code} - ${e.message}');

    switch (e.code) {
      case 'unauthenticated':
        return AIProxyException('Please sign in to use AI features');
      case 'resource-exhausted':
        return RateLimitException(e.message ?? 'Rate limit exceeded');
      case 'unavailable':
        return AIProxyException('AI service is temporarily unavailable');
      case 'invalid-argument':
        return AIProxyException('Invalid request: ${e.message}');
      default:
        return AIProxyException('AI request failed: ${e.message}');
    }
  }
}

// ============================================================================
// DATA CLASSES
// ============================================================================

class _RateLimitInfo {
  final int remaining;
  final DateTime checkedAt;

  _RateLimitInfo({required this.remaining, required this.checkedAt});
}

/// AI response from any provider
class AIResponse {
  final String content;
  final String provider;
  final String model;
  final AIUsage? usage;
  final Map<String, dynamic>? functionCall;
  final int? rateLimitRemaining;

  AIResponse({
    required this.content,
    required this.provider,
    required this.model,
    this.usage,
    this.functionCall,
    this.rateLimitRemaining,
  });

  @override
  String toString() => 'AIResponse(provider: $provider, model: $model, '
      'content: ${content.length > 100 ? '${content.substring(0, 100)}...' : content})';
}

/// Token usage information
class AIUsage {
  final int inputTokens;
  final int outputTokens;
  final int totalTokens;

  AIUsage({
    required this.inputTokens,
    required this.outputTokens,
    required this.totalTokens,
  });

  factory AIUsage.fromMap(Map<String, dynamic>? map) {
    if (map == null) {
      return AIUsage(inputTokens: 0, outputTokens: 0, totalTokens: 0);
    }
    return AIUsage(
      inputTokens: (map['input_tokens'] ?? map['prompt_tokens'] ?? 0) as int,
      outputTokens:
          (map['output_tokens'] ?? map['completion_tokens'] ?? 0) as int,
      totalTokens: (map['total_tokens'] ?? 0) as int,
    );
  }
}

/// Image generation response
class ImageGenerationResponse {
  final List<GeneratedImage> images;
  final int? rateLimitRemaining;

  ImageGenerationResponse({
    required this.images,
    this.rateLimitRemaining,
  });
}

/// Generated image data
class GeneratedImage {
  final String? base64Data;
  final String? mimeType;
  final String? uri;

  GeneratedImage({this.base64Data, this.mimeType, this.uri});

  factory GeneratedImage.fromMap(Map<String, dynamic> map) {
    return GeneratedImage(
      base64Data: map['bytesBase64Encoded'] as String?,
      mimeType: map['mimeType'] as String?,
      uri: map['uri'] as String?,
    );
  }
}

/// Video generation response
class VideoGenerationResponse {
  final String operationId;
  final String status;
  final int? rateLimitRemaining;

  VideoGenerationResponse({
    required this.operationId,
    required this.status,
    this.rateLimitRemaining,
  });
}

/// Video status response
class VideoStatusResponse {
  final bool done;
  final String? videoUrl;
  final String? error;

  VideoStatusResponse({
    required this.done,
    this.videoUrl,
    this.error,
  });
}

/// AI usage statistics
class AIUsageStats {
  final int totalRequests;
  final double totalCost;
  final Map<String, ServiceUsage> byService;

  AIUsageStats({
    required this.totalRequests,
    required this.totalCost,
    required this.byService,
  });

  factory AIUsageStats.fromMap(Map<String, dynamic> map) {
    final byService = <String, ServiceUsage>{};
    final byServiceMap = map['byService'] as Map<String, dynamic>?;
    byServiceMap?.forEach((key, value) {
      byService[key] = ServiceUsage.fromMap(value as Map<String, dynamic>);
    });

    return AIUsageStats(
      totalRequests: (map['totalRequests'] ?? 0) as int,
      totalCost: (map['totalCost'] ?? 0.0) as double,
      byService: byService,
    );
  }
}

/// Per-service usage stats
class ServiceUsage {
  final int requests;
  final double cost;
  final int tokens;

  ServiceUsage({
    required this.requests,
    required this.cost,
    required this.tokens,
  });

  factory ServiceUsage.fromMap(Map<String, dynamic> map) {
    return ServiceUsage(
      requests: (map['requests'] ?? 0) as int,
      cost: (map['cost'] ?? 0.0) as double,
      tokens: (map['tokens'] ?? 0) as int,
    );
  }
}

// ============================================================================
// EXCEPTIONS
// ============================================================================

/// Base exception for AI proxy errors
class AIProxyException implements Exception {
  final String message;
  AIProxyException(this.message);

  @override
  String toString() => 'AIProxyException: $message';
}

/// Rate limit exceeded exception
class RateLimitException extends AIProxyException {
  RateLimitException(super.message);

  @override
  String toString() => 'RateLimitException: $message';
}
