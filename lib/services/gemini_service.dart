import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:dio/dio.dart';
import '../config/ai_config.dart';
import '../core/result/result.dart';
import '../utils/retry.dart';
import 'image_generation_service.dart';

/// Gemini Service for media generation using Google's Imagen 4 and Veo 3
///
/// Features:
/// - Image generation via Imagen 4 (imagen-4.0-generate-001) with fallback chain
/// - Video generation via Veo 3 (veo-3.0-generate-preview)
/// - Multimodal chat and vision capabilities
/// - Cost-effective media generation
class GeminiService {
  GeminiService({String? apiKey})
      : _apiKey = apiKey ?? AIConfig.geminiAPIKey,
        _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(minutes: 5), // Video gen takes time
          validateStatus: (status) => status != null && status < 500,
        )),
        _imageService = ImageGenerationService();

  final String _apiKey;
  final Dio _dio;
  final ImageGenerationService _imageService;

  // =========================================================================
  // IMAGEN 4 - IMAGE GENERATION
  // =========================================================================

  /// Generate image using Imagen 4 model with fallback chain
  /// Fallback order: Direct Imagen 4 API → Cloud Function
  ///
  /// Example:
  /// ```dart
  /// final result = await geminiService.generateImage(
  ///   prompt: "A futuristic classroom with holographic displays",
  ///   aspectRatio: ImageAspectRatio.landscape,
  /// );
  /// ```
  Future<Result<ImageGenerationResult>> generateImage({
    required String prompt,
    ImageAspectRatio aspectRatio = ImageAspectRatio.square,
    int numberOfImages = 1,
    ImageSafetyLevel safetyLevel = ImageSafetyLevel.medium,
  }) async {
    try {
      debugPrint('🎨 Generating image with Imagen 4: $prompt');

      if (_apiKey.isEmpty || _apiKey == 'YOUR_GEMINI_API_KEY_HERE') {
        return Result.error(
          'Gemini API key not configured. Add GEMINI_API_KEY to .env.development',
        );
      }

      // Use Google AI Studio REST API for Imagen 4
      // Imagen 4 uses the :predict endpoint with instances/parameters format
      final apiUrl =
          'https://generativelanguage.googleapis.com/v1beta/models/${AIConfig.geminiImageModel}:predict';
      debugPrint('📡 Calling Imagen 4 API: $apiUrl');
      debugPrint('📝 Prompt: $prompt');

      final response = await Retry.run(
        () => _dio.post(
          apiUrl,
          queryParameters: {'key': _apiKey},
          data: {
            'instances': [
              {'prompt': prompt}
            ],
            'parameters': {
              'sampleCount': numberOfImages.clamp(1, 4),
              'aspectRatio': _getAspectRatioString(aspectRatio),
              'safetySetting': _getSafetyLevelString(safetyLevel),
              'personGeneration': 'allow_adult', // Allow person generation
            },
          },
        ),
        shouldRetry: (error) {
          final s = error.toString().toLowerCase();
          return s.contains('socketexception') ||
              s.contains('connection reset') ||
              s.contains('timeout') ||
              s.contains('503');
        },
      );

      debugPrint('📥 Response status: ${response.statusCode}');
      debugPrint('📦 Response data keys: ${response.data?.keys?.toList()}');

      if (response.statusCode != 200) {
        final errorData = response.data;
        final error =
            errorData?['error']?['message'] ?? 'Image generation failed';
        final errorCode = errorData?['error']?['code'];
        final errorStatus = errorData?['error']?['status'];

        debugPrint(
            '❌ API Error: $error (Code: $errorCode, Status: $errorStatus)');
        debugPrint('❌ Full error response: $errorData');

        return Result.error(
            '$error ${errorCode != null ? "(Error $errorCode)" : ""}');
      }

      // Parse Imagen 4 response format
      // Response: {"predictions": [{"bytesBase64Encoded": "...", "mimeType": "image/png"}]}
      final images = <GeneratedImage>[];
      final predictions = response.data['predictions'] as List? ?? [];

      for (final prediction in predictions) {
        if (prediction is Map<String, dynamic>) {
          // Imagen 4 returns base64 encoded image data
          final imageData = prediction['bytesBase64Encoded'] as String?;
          final mimeType = prediction['mimeType'] as String? ?? 'image/png';

          if (imageData != null) {
            images.add(GeneratedImage(
              base64Data: imageData,
              mimeType: mimeType,
              prompt: prompt,
            ));
          }
        }
      }

      if (images.isEmpty) {
        // Check for content filtering
        if (response.data.toString().contains('SAFETY') ||
            response.data.toString().contains('blocked')) {
          return Result.error(
              'Image generation blocked by safety filters. Please try a different prompt.');
        }
        return Result.error(
            'No images generated. The API returned an empty response.');
      }

      debugPrint('✅ Generated ${images.length} image(s) with Imagen 4');

      return Result.success(ImageGenerationResult(
        images: images,
        model: AIConfig.geminiImageModel,
        prompt: prompt,
        cost:
            images.length * (AIConfig.costPerToken['gemini-imagen-3'] ?? 0.02),
      ));
    } catch (e, stackTrace) {
      debugPrint('❌ Imagen 4 direct API error: $e\n$stackTrace');
      debugPrint('🔄 Falling back to ImageGenerationService...');

      // Fallback to ImageGenerationService which has Cloud Function (Vertex AI)
      return _fallbackToImageGenerationService(prompt);
    }
  }

  /// Fallback method that uses ImageGenerationService for reliable image generation
  /// This includes Cloud Function (Vertex AI) fallback
  Future<Result<ImageGenerationResult>> _fallbackToImageGenerationService(
      String prompt) async {
    try {
      final imagePath = await _imageService.generateImage(
        prompt: prompt,
        width: 1024,
        height: 1024,
        enhance: true,
      );

      if (imagePath != null) {
        // Read the file and convert to base64
        final file = await _readFileAsBase64(imagePath);
        if (file != null) {
          debugPrint('✅ Generated image via fallback service');
          return Result.success(ImageGenerationResult(
            images: [
              GeneratedImage(
                base64Data: file,
                mimeType: 'image/png',
                prompt: prompt,
              )
            ],
            model: 'fallback-service',
            prompt: prompt,
            cost: 0.01,
          ));
        }
      }

      return Result.error('All image generation methods failed');
    } catch (e) {
      debugPrint('❌ Fallback image generation also failed: $e');
      return Result.error('Image generation failed: ${e.toString()}');
    }
  }

  /// Helper to read a file and convert to base64
  Future<String?> _readFileAsBase64(String filePath) async {
    try {
      final file = await File(filePath).readAsBytes();
      return base64Encode(file);
    } catch (e) {
      debugPrint('❌ Error reading file: $e');
      return null;
    }
  }

  /// Generate image using Gemini's native image output capability
  /// This is a fallback method using gemini-2.5-flash-image model
  /// which can generate images as part of its multimodal output
  Future<Result<ImageGenerationResult>> generateImageWithGemini({
    required String prompt,
    ImageAspectRatio aspectRatio = ImageAspectRatio.square,
  }) async {
    try {
      debugPrint('🎨 Generating image with Gemini 2.5 Flash Image: $prompt');

      if (_apiKey.isEmpty || _apiKey == 'YOUR_GEMINI_API_KEY_HERE') {
        return Result.error(
          'Gemini API key not configured. Add GEMINI_API_KEY to .env.development',
        );
      }

      // Use Gemini 2.5 Flash Image model for native image generation
      const geminiImageModel = 'gemini-2.5-flash-preview-0520';
      final apiUrl =
          'https://generativelanguage.googleapis.com/v1beta/models/$geminiImageModel:generateContent';
      debugPrint('📡 Calling Gemini Image API: $apiUrl');

      final response = await Retry.run(
        () => _dio.post(
          apiUrl,
          queryParameters: {'key': _apiKey},
          data: {
            'contents': [
              {
                'parts': [
                  {'text': 'Generate an image: $prompt'}
                ]
              }
            ],
            'generationConfig': {
              'responseModalities': ['TEXT', 'IMAGE'],
              'responseMimeType': 'text/plain',
            },
          },
        ),
        shouldRetry: (error) {
          final s = error.toString().toLowerCase();
          return s.contains('socketexception') ||
              s.contains('connection reset') ||
              s.contains('timeout') ||
              s.contains('503');
        },
      );

      debugPrint('📥 Response status: ${response.statusCode}');

      if (response.statusCode != 200) {
        final errorData = response.data;
        final error =
            errorData?['error']?['message'] ?? 'Image generation failed';
        return Result.error(error);
      }

      // Parse Gemini response for inline image data
      final images = <GeneratedImage>[];
      final candidates = response.data['candidates'] as List? ?? [];

      for (final candidate in candidates) {
        final content = candidate['content'] as Map<String, dynamic>?;
        final parts = content?['parts'] as List? ?? [];

        for (final part in parts) {
          if (part is Map<String, dynamic>) {
            final inlineData = part['inlineData'] as Map<String, dynamic>?;
            if (inlineData != null) {
              final imageData = inlineData['data'] as String?;
              final mimeType = inlineData['mimeType'] as String? ?? 'image/png';

              if (imageData != null) {
                images.add(GeneratedImage(
                  base64Data: imageData,
                  mimeType: mimeType,
                  prompt: prompt,
                ));
              }
            }
          }
        }
      }

      if (images.isEmpty) {
        return Result.error('No images generated from Gemini model.');
      }

      debugPrint('✅ Generated ${images.length} image(s) with Gemini Image');

      return Result.success(ImageGenerationResult(
        images: images,
        model: geminiImageModel,
        prompt: prompt,
        cost: images.length * 0.01,
      ));
    } catch (e, stackTrace) {
      debugPrint('❌ Gemini Image generation error: $e\n$stackTrace');
      return Result.error('Image generation failed: ${e.toString()}');
    }
  }

  // =========================================================================
  // VEO 3 - VIDEO GENERATION
  // =========================================================================

  /// Generate video using Veo 3 model (Google's latest video generation AI)
  ///
  /// Note: Video generation can take 2-10 minutes. Consider:
  /// - Running in background with progress updates
  /// - Implementing webhook callbacks for completion
  /// - Showing estimated time to users
  ///
  /// Example:
  /// ```dart
  /// final result = await geminiService.generateVideo(
  ///   prompt: "A student studying with AI hologram assistant",
  ///   durationSeconds: 5,
  ///   aspectRatio: VideoAspectRatio.landscape,
  ///   onProgress: (progress) => print('Progress: $progress%'),
  /// );
  /// ```
  Future<Result<VideoGenerationResult>> generateVideo({
    required String prompt,
    int durationSeconds = 5,
    VideoAspectRatio aspectRatio = VideoAspectRatio.landscape,
    VideoQuality quality = VideoQuality.standard,
    void Function(double progress)? onProgress,
  }) async {
    try {
      debugPrint('🎬 Generating video with Veo 3: $prompt');
      debugPrint('   Duration: ${durationSeconds}s, Quality: ${quality.name}');

      if (_apiKey.isEmpty || _apiKey == 'YOUR_GEMINI_API_KEY_HERE') {
        return Result.error(
          'Gemini API key not configured. Add GEMINI_API_KEY to .env.development',
        );
      }

      // Validate duration (Veo 3 supports up to 16 seconds)
      final validDuration = durationSeconds.clamp(2, 16);
      if (validDuration != durationSeconds) {
        debugPrint(
            '⚠️ Duration clamped to $validDuration seconds (Veo 3 limit)');
      }

      onProgress?.call(0.1);

      // Use Google AI Studio REST API for Veo 3
      // Note: Veo 3 API is in preview, endpoint may change
      final response = await Retry.run(
        () => _dio.post(
          'https://generativelanguage.googleapis.com/v1beta/models/${AIConfig.geminiVideoModel}:generateVideo',
          queryParameters: {'key': _apiKey},
          data: {
            'prompt': prompt,
            'duration': validDuration,
            'aspectRatio': _getVideoAspectRatioString(aspectRatio),
            'quality': quality.name,
          },
        ),
        shouldRetry: (error) {
          final s = error.toString().toLowerCase();
          return s.contains('socketexception') ||
              s.contains('connection reset') ||
              s.contains('timeout') ||
              s.contains('503');
        },
      );

      onProgress?.call(0.3);

      if (response.statusCode == 202) {
        // Video generation started, poll for completion
        final operationId = response.data['name'] as String;
        return _pollVideoGeneration(
          operationId: operationId,
          prompt: prompt,
          onProgress: onProgress,
        );
      } else if (response.statusCode == 200) {
        // Immediate response (rare for video generation)
        return _parseVideoResponse(response.data, prompt);
      } else {
        final error =
            response.data?['error']?['message'] ?? 'Video generation failed';
        return Result.error(error);
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Veo 3 generation error: $e\n$stackTrace');
      return Result.error('Video generation failed: ${e.toString()}');
    }
  }

  /// Poll video generation status (videos take 2-10 minutes to generate)
  Future<Result<VideoGenerationResult>> _pollVideoGeneration({
    required String operationId,
    required String prompt,
    void Function(double progress)? onProgress,
  }) async {
    const maxAttempts = 120; // 10 minutes with 5-second intervals
    const pollInterval = Duration(seconds: 5);

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      await Future.delayed(pollInterval);

      final progress = 0.3 + (0.6 * (attempt / maxAttempts));
      onProgress?.call(progress);

      try {
        final response = await _dio.get(
          'https://generativelanguage.googleapis.com/v1beta/$operationId',
          queryParameters: {'key': _apiKey},
        );

        if (response.statusCode != 200) continue;

        final done = response.data['done'] as bool? ?? false;
        if (!done) continue;

        // Check for errors
        if (response.data.containsKey('error')) {
          final error =
              response.data['error']['message'] ?? 'Video generation failed';
          return Result.error(error);
        }

        // Success! Parse video response
        onProgress?.call(0.9);
        return _parseVideoResponse(response.data['response'], prompt);
      } catch (e) {
        debugPrint('⚠️ Poll attempt $attempt failed: $e');
        // Continue polling
      }
    }

    return Result.error('Video generation timeout (10 minutes exceeded)');
  }

  /// Parse video generation response
  Result<VideoGenerationResult> _parseVideoResponse(
    Map<String, dynamic>? data,
    String prompt,
  ) {
    if (data == null) {
      return Result.error('Invalid video response');
    }

    try {
      final videoData = data['videoData'] as String?;
      final mimeType = data['mimeType'] as String? ?? 'video/mp4';
      final durationSeconds = data['duration'] as int? ?? 5;

      if (videoData == null) {
        return Result.error('No video data in response');
      }

      debugPrint('✅ Video generated successfully (${durationSeconds}s)');

      return Result.success(VideoGenerationResult(
        base64Data: videoData,
        mimeType: mimeType,
        prompt: prompt,
        durationSeconds: durationSeconds,
        model: AIConfig.geminiVideoModel,
        cost: AIConfig.costPerToken['gemini-veo-3'] ?? 0.05,
      ));
    } catch (e) {
      return Result.error('Failed to parse video response: $e');
    }
  }

  // =========================================================================
  // MULTIMODAL CHAT & VISION
  // =========================================================================

  /// Chat with Gemini 2.0 Flash for general queries
  Future<Result<String>> chat({
    required String message,
    List<String>? conversationHistory,
  }) async {
    try {
      final model = GenerativeModel(
        model: AIConfig.geminiTextModel,
        apiKey: _apiKey,
      );

      final content = [Content.text(message)];
      final response = await model.generateContent(content);

      return Result.success(response.text ?? '');
    } catch (e, stackTrace) {
      debugPrint('❌ Gemini chat error: $e\n$stackTrace');
      return Result.error('Chat failed: ${e.toString()}');
    }
  }

  /// Generate text using Gemini 2.5 Flash (1M context window)
  ///
  /// Optimized for large document analysis and content generation.
  /// Uses the latest Gemini 2.5 Flash model for:
  /// - 1 million token context window
  /// - Fast, cost-effective processing
  /// - Complex reasoning tasks
  Future<String> generateText({
    required String prompt,
    double temperature = 0.7,
    int maxTokens = 8192,
    String? systemInstruction,
  }) async {
    try {
      debugPrint(
          '📝 Generating text with Gemini 2.5 Flash (${prompt.length} chars)');

      final model = GenerativeModel(
        model: AIConfig.geminiTextModel, // gemini-2.5-flash
        apiKey: _apiKey,
        generationConfig: GenerationConfig(
          temperature: temperature,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: maxTokens,
        ),
      );

      // Build content with optional system instruction
      final systemContext = systemInstruction ??
          'You are an expert educational content analyzer. '
              'Return responses in clean JSON format when requested. '
              'Be thorough and structured in your analysis.';

      final fullPrompt = '''
$systemContext

$prompt
''';

      final content = [Content.text(fullPrompt)];
      final response = await model.generateContent(content);
      final text = response.text ?? '';

      debugPrint('✅ Generated ${text.length} chars');
      return text;
    } catch (e, stackTrace) {
      debugPrint('❌ Gemini generateText error: $e\n$stackTrace');
      throw Exception('Text generation failed: ${e.toString()}');
    }
  }

  /// Send message with full conversation history (for AI Tutor)
  Future<Result<String>> sendMessage({
    required List<Map<String, String>> messages,
    String? context,
    String? systemInstruction,
  }) async {
    try {
      final model = GenerativeModel(
        model: AIConfig.geminiTextModel,
        apiKey: _apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 2048,
        ),
      );

      // Convert message history to Gemini format
      final chatHistory = <Content>[];

      // Add system instruction as first model message
      final systemPrompt = systemInstruction ??
          '''
You are an expert AI tutor for the FLAIRE learning platform.

Your teaching style:
- Patient and encouraging
- Use Socratic method when appropriate
- Provide clear explanations with examples
- Break down complex topics into simple steps
- Encourage critical thinking
- Adapt to student's level

Guidelines:
- Be concise but thorough
- Use markdown for formatting
- Include code examples when relevant
- Ask clarifying questions
- Provide step-by-step solutions
- Celebrate progress

**Special Abilities:**

1. **IMAGE GENERATION** (for creating custom images/pictures):
   - The system can generate real AI images using Imagen 3
   - When students ask to "generate", "create", or "draw" an image/picture, the system automatically generates it
   - Do NOT suggest YouTube videos for image requests
   - Example: "generate an image of a cat" → Image is automatically generated
   - Simply acknowledge and the system handles it: "I'll generate that image for you!"

2. **YOUTUBE SEARCH** (for video tutorials/demonstrations only):
   - Use ONLY when students explicitly ask for video tutorials, demonstrations, or want to watch videos
   - To search YouTube, include this in your response: [YOUTUBE_SEARCH: query]
   - The system will automatically search and display relevant educational videos
   - Example: "show me a video tutorial on Flutter" → [YOUTUBE_SEARCH: Flutter tutorial]

**IMPORTANT:** 
- For IMAGE requests → Don't mention YouTube, the system auto-generates images
- For VIDEO/TUTORIAL requests → Use [YOUTUBE_SEARCH: query]
- Never suggest YouTube videos when user asks for image generation

Remember: Your goal is to help students learn, not just provide answers.
''';

      chatHistory.add(Content.model([TextPart(systemPrompt)]));

      // Add context if provided
      if (context != null && context.isNotEmpty) {
        chatHistory.add(Content.model([
          TextPart('Context: $context\n\nUse this context to answer questions.')
        ]));
      }

      // Add conversation history
      for (final msg in messages) {
        final role = msg['role'] == 'user' ? 'user' : 'model';
        chatHistory.add(Content(role, [TextPart(msg['content']!)]));
      }

      // Start chat session
      final chat = model.startChat(history: chatHistory);

      // Get last user message
      final lastMessage = messages.last['content']!;

      // Send message and get response
      final response = await chat.sendMessage(Content.text(lastMessage));

      return Result.success(response.text ?? 'No response generated');
    } catch (e, stackTrace) {
      debugPrint('❌ Gemini tutoring error: $e\n$stackTrace');
      return Result.error('Failed to get AI response: ${e.toString()}');
    }
  }

  /// Stream message for real-time response (for AI Tutor)
  Stream<Result<String>> sendMessageStream({
    required List<Map<String, String>> messages,
    String? context,
    String? systemInstruction,
  }) async* {
    try {
      final model = GenerativeModel(
        model: AIConfig.geminiTextModel,
        apiKey: _apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 2048,
        ),
      );

      final chatHistory = <Content>[];

      // Add system instruction as first model message
      final systemPrompt = systemInstruction ??
          '''
You are an expert AI tutor for the FLAIRE learning platform.

Your teaching style:
- Patient and encouraging
- Use Socratic method when appropriate
- Provide clear explanations with examples
- Break down complex topics into simple steps
- Encourage critical thinking
- Adapt to student's level

Guidelines:
- Be concise but thorough
- Use markdown for formatting
- Include code examples when relevant
- Ask clarifying questions
- Provide step-by-step solutions
- Celebrate progress

**Special Abilities:**

1. **IMAGE GENERATION** (for creating custom images/pictures):
   - The system can generate real AI images using Imagen 3
   - When students ask to "generate", "create", or "draw" an image/picture, the system automatically generates it
   - Do NOT suggest YouTube videos for image requests
   - Example: "generate an image of a cat" → Image is automatically generated
   - Simply acknowledge and the system handles it: "I'll generate that image for you!"

2. **YOUTUBE SEARCH** (for video tutorials/demonstrations only):
   - Use ONLY when students explicitly ask for video tutorials, demonstrations, or want to watch videos
   - To search YouTube, include this in your response: [YOUTUBE_SEARCH: query]
   - The system will automatically search and display relevant educational videos
   - Example: "show me a video tutorial on Flutter" → [YOUTUBE_SEARCH: Flutter tutorial]

**IMPORTANT:** 
- For IMAGE requests → Don't mention YouTube, the system auto-generates images
- For VIDEO/TUTORIAL requests → Use [YOUTUBE_SEARCH: query]
- Never suggest YouTube videos when user asks for image generation

Remember: Your goal is to help students learn, not just provide answers.
''';

      chatHistory.add(Content.model([TextPart(systemPrompt)]));

      // Add context if provided
      if (context != null && context.isNotEmpty) {
        chatHistory.add(Content.model([TextPart('Context: $context')]));
      }

      // Add conversation history
      for (final msg in messages) {
        final role = msg['role'] == 'user' ? 'user' : 'model';
        chatHistory.add(Content(role, [TextPart(msg['content']!)]));
      }

      final chat = model.startChat(history: chatHistory);
      final lastMessage = messages.last['content']!;

      final responseStream = chat.sendMessageStream(Content.text(lastMessage));

      await for (final chunk in responseStream) {
        if (chunk.text != null) {
          yield Result.success(chunk.text!);
        }
      }
    } catch (e, stackTrace) {
      debugPrint('❌ Gemini streaming error: $e\n$stackTrace');
      yield Result.error('Error: ${e.toString()}');
    }
  }

  /// Analyze image with question (for AI Tutor image uploads)
  Future<Result<String>> analyzeImageWithQuestion({
    required Uint8List imageBytes,
    String? question,
    String mimeType = 'image/jpeg',
  }) async {
    try {
      // Use a vision-capable model. gemini-pro-vision reliably supports image inputs.
      // If you later confirm gemini-2.5-flash supports vision in your quota, you can switch back.
      final model = GenerativeModel(
        model: 'gemini-pro-vision',
        apiKey: _apiKey,
      );

      final prompt = question ?? 'Analyze this image and explain what you see.';

      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart(mimeType, imageBytes),
        ])
      ];

      final response = await model.generateContent(content);
      return Result.success(response.text ?? 'Could not analyze image');
    } catch (e, stackTrace) {
      debugPrint('❌ Gemini image analysis error: $e\n$stackTrace');
      return Result.error('Failed to analyze image: ${e.toString()}');
    }
  }

  /// Analyze image with Gemini Pro Vision
  Future<Result<String>> analyzeImage({
    required Uint8List imageBytes,
    required String prompt,
    String mimeType = 'image/jpeg',
  }) async {
    try {
      final model = GenerativeModel(
        model: 'gemini-pro-vision',
        apiKey: _apiKey,
      );

      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart(mimeType, imageBytes),
        ])
      ];

      final response = await model.generateContent(content);
      return Result.success(response.text ?? '');
    } catch (e, stackTrace) {
      debugPrint('❌ Gemini vision error: $e\n$stackTrace');
      return Result.error('Image analysis failed: ${e.toString()}');
    }
  }

  // =========================================================================
  // HELPER METHODS
  // =========================================================================

  String _getAspectRatioString(ImageAspectRatio ratio) {
    switch (ratio) {
      case ImageAspectRatio.square:
        return '1:1';
      case ImageAspectRatio.landscape:
        return '16:9';
      case ImageAspectRatio.portrait:
        return '9:16';
      case ImageAspectRatio.widescreen:
        return '21:9';
    }
  }

  String _getVideoAspectRatioString(VideoAspectRatio ratio) {
    switch (ratio) {
      case VideoAspectRatio.square:
        return '1:1';
      case VideoAspectRatio.landscape:
        return '16:9';
      case VideoAspectRatio.portrait:
        return '9:16';
    }
  }

  String _getSafetyLevelString(ImageSafetyLevel level) {
    switch (level) {
      case ImageSafetyLevel.none:
        return 'BLOCK_NONE';
      case ImageSafetyLevel.low:
        return 'BLOCK_ONLY_HIGH';
      case ImageSafetyLevel.medium:
        return 'BLOCK_MEDIUM_AND_ABOVE';
      case ImageSafetyLevel.high:
        return 'BLOCK_LOW_AND_ABOVE';
    }
  }

  /// Get service capabilities
  Map<String, dynamic> getCapabilities() {
    return {
      'imageGeneration': true,
      'videoGeneration': true,
      'multimodal': true,
      'vision': true,
      'models': {
        'image': AIConfig.geminiImageModel,
        'video': AIConfig.geminiVideoModel,
        'chat': 'gemini-pro',
        'vision': 'gemini-pro-vision',
      },
      'costs': {
        'image': AIConfig.costPerToken['gemini-imagen-3'],
        'video': AIConfig.costPerToken['gemini-veo-3'],
      },
      'limits': {
        'maxVideoDuration': 16, // seconds (Veo 3)
        'maxImagesPerRequest': 4,
        'videoGenerationTime': '2-10 minutes',
      },
    };
  }

  void dispose() {
    _dio.close();
  }
}

// =========================================================================
// DATA MODELS
// =========================================================================

/// Image generation result
class ImageGenerationResult {
  final List<GeneratedImage> images;
  final String model;
  final String prompt;
  final double cost;

  ImageGenerationResult({
    required this.images,
    required this.model,
    required this.prompt,
    required this.cost,
  });
}

/// Generated image data
class GeneratedImage {
  final String base64Data;
  final String mimeType;
  final String prompt;

  GeneratedImage({
    required this.base64Data,
    required this.mimeType,
    required this.prompt,
  });

  /// Convert to bytes for display
  Uint8List get bytes {
    // Remove data URL prefix if present
    final cleanData =
        base64Data.startsWith('data:') ? base64Data.split(',')[1] : base64Data;
    return Uint8List.fromList(
      cleanData.codeUnits.map((c) => c & 0xFF).toList(),
    );
  }
}

/// Video generation result
class VideoGenerationResult {
  final String base64Data;
  final String mimeType;
  final String prompt;
  final int durationSeconds;
  final String model;
  final double cost;

  VideoGenerationResult({
    required this.base64Data,
    required this.mimeType,
    required this.prompt,
    required this.durationSeconds,
    required this.model,
    required this.cost,
  });

  /// Convert to bytes for playback
  Uint8List get bytes {
    final cleanData =
        base64Data.startsWith('data:') ? base64Data.split(',')[1] : base64Data;
    return Uint8List.fromList(
      cleanData.codeUnits.map((c) => c & 0xFF).toList(),
    );
  }
}

// =========================================================================
// ENUMS
// =========================================================================

enum ImageAspectRatio {
  square, // 1:1
  landscape, // 16:9
  portrait, // 9:16
  widescreen, // 21:9
}

enum VideoAspectRatio {
  square, // 1:1
  landscape, // 16:9
  portrait, // 9:16
}

enum ImageSafetyLevel {
  none, // No filtering
  low, // Block only high-risk content
  medium, // Block medium and high-risk (recommended)
  high, // Block low, medium, and high-risk
}

enum VideoQuality {
  standard, // 720p, faster generation
  high, // 1080p, slower generation
}
