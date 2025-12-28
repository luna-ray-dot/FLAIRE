import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../config/ai_config.dart';
import '../utils/logger.dart';
import 'ceat/ceat_engine_service.dart';
import '../models/ceat/emotional_state.dart';
import '../models/ceat/pedagogy_style.dart';

class PremiumAIService {
  // Singleton pattern to prevent circular dependency
  static final PremiumAIService _instance = PremiumAIService._internal();
  factory PremiumAIService() => _instance;

  late final Dio _dio;
  late final Dio _huggingFaceDio;
  late final Dio _youtubeDio;
  late final Dio _geminiDio;

  // Lazy initialization to break circular dependency
  CEATEngineService? _ceatEngine;
  CEATEngineService get ceatEngine {
    _ceatEngine ??= CEATEngineService();
    return _ceatEngine!;
  }

  PremiumAIService._internal() {
    _dio = Dio(BaseOptions(
      baseUrl: AIConfig.openAIBaseUrl,
      headers: {
        'Authorization': 'Bearer ${AIConfig.openAIKey}',
        'Content-Type': 'application/json',
      },
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 5),
    ));

    // HuggingFace deprecated - using Gemini Veo 2 for video generation instead
    _huggingFaceDio = Dio(BaseOptions(
      baseUrl: 'https://api-inference.huggingface.co',
      headers: {
        'Authorization': 'Bearer deprecated',
      },
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 10),
    ));

    _youtubeDio = Dio(BaseOptions(
      baseUrl: AIConfig.youtubeBaseUrl,
      connectTimeout: const Duration(seconds: 30),
    ));

    _geminiDio = Dio(BaseOptions(
      baseUrl: AIConfig.geminiBaseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(minutes: 3),
    ));
  }

  // ==================== ChatGPT ====================
  Future<String> chatWithGPT(String message,
      {List<Map<String, String>>? history}) async {
    try {
      Logger.info('Sending message to ChatGPT: $message');

      final messages = [
        {
          'role': 'system',
          'content':
              'You are FLAIRE AI, an advanced educational assistant. Provide clear, concise, and helpful responses. Use emojis where appropriate to make learning fun.',
        },
        if (history != null) ...history,
        {
          'role': 'user',
          'content': message,
        },
      ];

      final response = await _dio.post(
        '/chat/completions',
        data: {
          'model': 'gpt-4o',
          'messages': messages,
          'temperature': 0.7,
          'max_tokens': 1000,
        },
      );

      final reply = response.data['choices'][0]['message']['content'] as String;
      Logger.info('ChatGPT response received');
      return reply;
    } catch (e) {
      Logger.error('Error chatting with GPT: $e');
      rethrow;
    }
  }

  // ==================== ChatGPT with CEAT Adaptation ====================
  /// Enhanced ChatGPT with Cognitive-Emotional Adaptive Tutor (CEAT)
  ///
  /// This method automatically:
  /// - Detects learner's emotional state (frustrated, confused, engaged, etc.)
  /// - Monitors cognitive load and fatigue
  /// - Adapts teaching style (complexity, tone, approach)
  /// - Provides personalized encouragement
  /// - Schedules concepts for spaced repetition
  /// - Generates actionable recommendations
  Future<AdaptiveResponse> chatWithGPTAdaptive({
    required String message,
    required String userId,
    required String sessionId,
    String? audioPath,
    List<String>? concepts,
    List<Map<String, String>>? history,
    double performance = 0.5,
  }) async {
    try {
      Logger.info('Starting adaptive ChatGPT conversation for user: $userId');

      // Step 1: Run CEAT adaptation pipeline
      final adaptiveResponse = await ceatEngine.adapt(
        userId: userId,
        sessionId: sessionId,
        userMessage: message,
        audioPath: audioPath,
        concepts: concepts,
        performance: performance,
      );

      // Step 2: Build adaptive system prompt based on pedagogy style
      final systemPrompt = _buildAdaptiveSystemPrompt(adaptiveResponse);

      // Step 3: Build message history with CEAT context
      final messages = [
        {'role': 'system', 'content': systemPrompt},
        if (history != null) ...history,
        {'role': 'user', 'content': message},
      ];

      // Step 4: Call GPT-4 with adaptive context
      final gptResponse = await _dio.post(
        '/chat/completions',
        data: {
          'model': 'gpt-4o',
          'messages': messages,
          'temperature': _getAdaptiveTemperature(adaptiveResponse),
          'max_tokens': _getAdaptiveMaxTokens(adaptiveResponse),
        },
      );

      final gptReply =
          gptResponse.data['choices'][0]['message']['content'] as String;

      // Step 5: Combine GPT response with CEAT encouragement
      final combinedContent = adaptiveResponse.content.isEmpty
          ? gptReply
          : '${adaptiveResponse.content}\n\n$gptReply';

      Logger.info('Adaptive ChatGPT response complete');

      // Return enhanced response with all adaptive elements
      return AdaptiveResponse(
        content: combinedContent,
        encouragement: adaptiveResponse.encouragement,
        recommendations: adaptiveResponse.recommendations,
        emotionalState: adaptiveResponse.emotionalState,
        cognitiveMetrics: adaptiveResponse.cognitiveMetrics,
        pedagogyStyle: adaptiveResponse.pedagogyStyle,
        motivationProfile: adaptiveResponse.motivationProfile,
        conceptsDueForReview: adaptiveResponse.conceptsDueForReview,
        metadata: {
          ...adaptiveResponse.metadata,
          'gpt_model': 'gpt-4o',
          'adaptive': true,
        },
      );
    } catch (e) {
      Logger.error('Error in adaptive ChatGPT: $e');
      rethrow;
    }
  }

  /// Build adaptive system prompt based on pedagogy style and emotional state
  String _buildAdaptiveSystemPrompt(AdaptiveResponse response) {
    final style = response.pedagogyStyle;

    final basePrompt = 'You are FLAIRE AI, an advanced educational assistant.';

    // Adapt tone based on emotion
    String toneGuidance = '';
    switch (style.tone) {
      case Tone.encouraging:
        toneGuidance =
            'Be warm, supportive, and encouraging. The learner needs positive reinforcement.';
        break;
      case Tone.patient:
        toneGuidance =
            'Be calm, patient, and understanding. Take time to explain thoroughly.';
        break;
      case Tone.challenging:
        toneGuidance =
            'Be intellectually challenging. Push the learner to think deeper.';
        break;
      case Tone.friendly:
        toneGuidance =
            'Be conversational and friendly. Make learning feel like a chat with a helpful friend.';
        break;
      case Tone.collaborative:
        toneGuidance =
            'Be collaborative, like a peer. Engage in discussion rather than lecture.';
        break;
      case Tone.gentle:
        toneGuidance =
            'Be gentle and caring. The learner may be tired or overwhelmed.';
        break;
      case Tone.enthusiastic:
        toneGuidance =
            'Be energetic and enthusiastic! Match the learner\'s excitement.';
        break;
    }

    // Adapt complexity
    String complexityGuidance = '';
    switch (style.complexity) {
      case ComplexityLevel.fundamental:
        complexityGuidance =
            'Use the simplest possible explanations. Assume no prior knowledge. Define all terms.';
        break;
      case ComplexityLevel.simple:
        complexityGuidance =
            'Keep explanations simple and straightforward. Avoid jargon.';
        break;
      case ComplexityLevel.intermediate:
        complexityGuidance = 'Provide balanced explanations with some depth.';
        break;
      case ComplexityLevel.advanced:
        complexityGuidance =
            'Provide deep, nuanced explanations. The learner can handle complexity.';
        break;
    }

    // Adapt approach
    String approachGuidance = '';
    switch (style.approach) {
      case Approach.analogyBased:
        approachGuidance = 'Use analogies and metaphors to explain concepts.';
        break;
      case Approach.storyBased:
        approachGuidance =
            'Tell stories and use narratives to illustrate points.';
        break;
      case Approach.stepByStep:
        approachGuidance = 'Break everything down into clear, numbered steps.';
        break;
      case Approach.problemBased:
        approachGuidance =
            'Present problems for the learner to solve. Guide discovery.';
        break;
      case Approach.socratic:
        approachGuidance =
            'Ask guiding questions to help the learner discover answers.';
        break;
      case Approach.balanced:
        approachGuidance = 'Mix different teaching approaches as appropriate.';
        break;
      case Approach.visualBased:
        approachGuidance =
            'Describe visual concepts. Suggest diagrams when helpful.';
        break;
      case Approach.exampleHeavy:
        approachGuidance =
            'Provide multiple concrete examples to illustrate each concept.';
        break;
    }

    // Add example count guidance
    final exampleGuidance = style.exampleCount > 0
        ? 'Provide ${style.exampleCount} concrete example${style.exampleCount > 1 ? 's' : ''}.'
        : '';

    // Add visual aids guidance
    final visualGuidance = style.visualAids
        ? 'Suggest visual aids or diagrams when appropriate.'
        : '';

    // Add break guidance if needed
    final breakGuidance = style.suggestBreak
        ? 'The learner may be tired - suggest a short break if appropriate.'
        : '';

    // Add challenge guidance
    final challengeGuidance = style.provideChallenge
        ? 'The learner is ready for challenges - include thought-provoking questions.'
        : '';

    // Add understanding check guidance
    final checkGuidance = style.checkUnderstanding
        ? 'Check for understanding by asking if the explanation makes sense.'
        : '';

    // Combine all guidance
    return '$basePrompt $toneGuidance $complexityGuidance $approachGuidance '
            '$exampleGuidance $visualGuidance $breakGuidance $challengeGuidance $checkGuidance '
            'Use emojis where appropriate to make learning engaging.'
        .trim();
  }

  /// Adjust temperature based on emotional state
  double _getAdaptiveTemperature(AdaptiveResponse response) {
    final emotion = response.emotionalState.emotion;

    // Lower temperature (more focused) for confused/frustrated learners
    if (emotion == EmotionType.confused || emotion == EmotionType.frustrated) {
      return 0.5; // More deterministic, clearer answers
    }

    // Higher temperature (more creative) for bored/confident learners
    if (emotion == EmotionType.bored || emotion == EmotionType.confident) {
      return 0.9; // More creative, varied responses
    }

    // Default balanced temperature
    return 0.7;
  }

  /// Adjust max tokens based on cognitive load
  int _getAdaptiveMaxTokens(AdaptiveResponse response) {
    final load = response.cognitiveMetrics.load;

    // Shorter responses for high cognitive load
    if (load == CognitiveLoad.high) {
      return 500; // Concise explanations
    }

    // Longer responses for low cognitive load
    if (load == CognitiveLoad.low) {
      return 1500; // Detailed explanations
    }

    // Default medium length
    return 1000;
  }

  // ==================== Zeroscope Video Generation (DEPRECATED) ====================
  /// DEPRECATED: Use GeminiService.generateVideo() with Veo 2 instead
  /// This method is kept for backward compatibility but will be removed
  @Deprecated('Use GeminiService.generateVideo() with Veo 2 instead')
  Future<String> generateVideo(String prompt) async {
    try {
      Logger.info(
          '⚠️ DEPRECATED: Use GeminiService.generateVideo() for Veo 2 instead');
      Logger.info('Generating video with legacy Zeroscope: $prompt');

      final response = await _huggingFaceDio.post(
        '/models/zeroscope-deprecated',
        data: {'inputs': prompt},
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 10),
        ),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to generate video: ${response.statusCode}');
      }

      final videoBytes = response.data as Uint8List;
      final filePath = await _saveVideo(
          videoBytes, 'zeroscope_${DateTime.now().millisecondsSinceEpoch}');

      Logger.info('Video generated successfully: $filePath');
      return filePath;
    } catch (e) {
      Logger.error('Error generating video: $e');
      rethrow;
    }
  }

  // ==================== DALL-E 3 (OpenAI) Image Generation ====================
  /// Generates images using OpenAI's DALL-E 3 with educational optimization
  ///
  /// Parameters:
  /// - prompt: Text description of the image to generate
  /// - subject: Educational subject context (biology, chemistry, physics, etc.)
  /// - quality: Image quality ('standard' or 'hd')
  ///
  /// Returns: Path to the generated image file
  Future<String> generateImage(
    String prompt, {
    String subject = 'default',
    String quality = 'standard',
    String size = '1024x1024',
  }) async {
    try {
      Logger.info('Generating image with DALL-E 3: $prompt');
      Logger.info('Subject context: $subject, Quality: $quality');

      // Build subject-aware prompt (reusing style profiles from ImageGenerationService)
      final optimizedPrompt = _buildEducationalPrompt(prompt, subject);

      final response = await _dio.post(
        'https://api.openai.com/v1/images/generations',
        options: Options(
          headers: {
            'Authorization': 'Bearer ${AIConfig.openAIKey}',
            'Content-Type': 'application/json',
          },
          receiveTimeout: const Duration(minutes: 2),
        ),
        data: {
          'model': 'dall-e-3',
          'prompt': optimizedPrompt,
          'size': size,
          'quality': quality,
          'n': 1,
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to generate image: ${response.statusCode}');
      }

      // Extract image URL from response
      final data = response.data as Map<String, dynamic>;
      final imageUrl = data['data'][0]['url'] as String;

      Logger.info('📥 Downloading DALL-E 3 image from: $imageUrl');

      // Download the image
      final imageResponse = await _dio.get<List<int>>(
        imageUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      final imageBytes = Uint8List.fromList(imageResponse.data!);
      final filePath = await _saveImage(
        imageBytes,
        'dalle3_${subject}_${DateTime.now().millisecondsSinceEpoch}',
      );

      Logger.info('✅ Image generated successfully with DALL-E 3: $filePath');
      return filePath;
    } catch (e) {
      Logger.error('❌ Error generating image with DALL-E 3: $e');
      rethrow;
    }
  }

  /// Build educational-optimized prompt with subject-specific styling
  String _buildEducationalPrompt(String prompt, String subject) {
    // Subject-specific style profiles
    const styleProfiles = {
      'biology':
          'Clean medical textbook illustration, vector style, accurate anatomical details',
      'chemistry':
          'Scientific diagram style, molecular structures, clear bonds and atoms',
      'physics':
          'Technical diagram with precise geometry, clear force vectors and measurements',
      'geography': 'Clean map style, accurate terrain features, clear labels',
      'mathematics': 'Geometric precision, clear graphs and coordinate systems',
      'history':
          'Historical accuracy, period-appropriate details, documentary style',
    };

    final style = styleProfiles[subject.toLowerCase()] ??
        'Clean educational illustration, clear and professional';

    return '''$prompt

Style: $style
Requirements: White or neutral background, high contrast, crisp outlines, exam-appropriate, no photorealism, optimized for mobile viewing.
Educational context: Suitable for $subject learning materials.''';
  }

  // ==================== YouTube Search ====================

  /// Generates an AI-optimized search query for YouTube based on conversation context
  /// This deeply analyzes what the user is trying to learn and creates a precise query
  Future<String> _generateOptimizedYouTubeQuery({
    required String userQuery,
    String? conversationContext,
    String? currentTopic,
  }) async {
    try {
      Logger.info('🧠 Generating AI-optimized YouTube query for: $userQuery');

      final prompt =
          '''You are an expert at finding the BEST educational videos on YouTube.

USER'S LEARNING NEED: "$userQuery"
${conversationContext != null ? 'CONVERSATION CONTEXT: $conversationContext' : ''}
${currentTopic != null ? 'CURRENT TOPIC: $currentTopic' : ''}

TASK: Generate the PERFECT YouTube search query to find a video that directly explains this specific concept.

RULES:
1. Be SPECIFIC - don't use generic terms, use the exact concept/technique/formula
2. Add EDUCATIONAL QUALIFIERS like: "explained", "tutorial", "how to", "step by step", "for beginners", "in depth"
3. If it's a math/science concept, include the exact formula or theorem name
4. If it's a programming concept, include the language and specific function/method
5. If it's a historical topic, include the era, person, or event name
6. Prefer queries that would find LECTURE or TUTORIAL style content, not entertainment
7. Keep query under 60 characters for best results

OUTPUT: Return ONLY the optimized search query, nothing else. No quotes, no explanation.

Example inputs → outputs:
- "how does photosynthesis work" → "photosynthesis process explained step by step biology"
- "solve quadratic equations" → "quadratic formula tutorial with examples"
- "python lists" → "python list methods tutorial for beginners"
- "world war 2" → "WW2 causes and timeline documentary explained"

Your optimized query:''';

      final response = await _geminiDio.post(
        '/models/gemini-2.0-flash:generateContent',
        queryParameters: {'key': AIConfig.geminiAPIKey},
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.3,
            'maxOutputTokens': 100,
          }
        },
      );

      if (response.statusCode == 200) {
        final candidates = response.data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final text = candidates[0]['content']['parts'][0]['text'] as String?;
          if (text != null && text.trim().isNotEmpty) {
            final optimizedQuery = text.trim().replaceAll('"', '');
            Logger.info('✅ AI-optimized query: $optimizedQuery');
            return optimizedQuery;
          }
        }
      }

      // Fallback to original query with basic enhancement
      Logger.warning(
          '⚠️ AI query optimization failed, using enhanced fallback');
      return '$userQuery tutorial explained';
    } catch (e) {
      Logger.error('Error generating optimized query: $e');
      return '$userQuery tutorial explained';
    }
  }

  /// Smart YouTube search with AI-powered query optimization and result ranking
  Future<List<YouTubeVideo>> searchYouTubeSmart({
    required String query,
    String? conversationContext,
    String? currentTopic,
    int maxResults = 5,
  }) async {
    try {
      // Step 1: Generate AI-optimized query
      final optimizedQuery = await _generateOptimizedYouTubeQuery(
        userQuery: query,
        conversationContext: conversationContext,
        currentTopic: currentTopic,
      );

      // Step 2: Search YouTube with optimized query and educational filters
      Logger.info('🔍 Smart YouTube search: $optimizedQuery');

      final response = await _youtubeDio.get(
        '/search',
        queryParameters: {
          'part': 'snippet',
          'q': optimizedQuery,
          'type': 'video',
          'maxResults': maxResults * 2, // Get extra to filter
          'key': AIConfig.youtubeAPIKey,
          'relevanceLanguage': 'en',
          'videoEmbeddable': 'true',
          'videoDuration': 'medium', // 4-20 minutes - ideal for tutorials
          'safeSearch': 'strict',
          'order': 'relevance',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to search YouTube: ${response.statusCode}');
      }

      final items = response.data['items'] as List;
      var videos = items.map((item) => YouTubeVideo.fromJson(item)).toList();

      // Step 3: AI-rank videos by educational relevance
      videos = await _rankVideosByRelevance(videos, query, optimizedQuery);

      // Return top results
      final result = videos.take(maxResults).toList();
      Logger.info(
          '✅ Found ${result.length} highly relevant educational videos');
      return result;
    } catch (e) {
      Logger.error('Error in smart YouTube search: $e');
      // Fallback to basic search
      return searchYouTube(query, maxResults: maxResults);
    }
  }

  /// Ranks YouTube videos by educational relevance using AI analysis
  Future<List<YouTubeVideo>> _rankVideosByRelevance(
    List<YouTubeVideo> videos,
    String originalQuery,
    String optimizedQuery,
  ) async {
    if (videos.isEmpty) return videos;

    try {
      // Build video info for ranking
      final videoInfo = videos.asMap().entries.map((e) {
        final v = e.value;
        return '${e.key}. "${v.title}" by ${v.channelTitle}';
      }).join('\n');

      final prompt =
          '''Rank these YouTube videos by how well they would teach someone about: "$originalQuery"

VIDEOS:
$videoInfo

RANKING CRITERIA:
1. Title clearly matches the specific concept (not generic)
2. Educational channel or known educator
3. Tutorial/explanation style (not entertainment/reaction)
4. Clear, professional title (not clickbait)

OUTPUT: Return ONLY the video numbers in order of best to worst, comma-separated.
Example: 2,0,4,1,3

Your ranking:''';

      final response = await _geminiDio.post(
        '/models/gemini-2.0-flash:generateContent',
        queryParameters: {'key': AIConfig.geminiAPIKey},
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.1,
            'maxOutputTokens': 50,
          }
        },
      );

      if (response.statusCode == 200) {
        final candidates = response.data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final text = candidates[0]['content']['parts'][0]['text'] as String?;
          if (text != null) {
            // Parse ranking: "2,0,4,1,3" -> [2, 0, 4, 1, 3]
            final ranking = text
                .trim()
                .split(',')
                .map((s) => int.tryParse(s.trim()))
                .where((i) => i != null && i >= 0 && i < videos.length)
                .map((i) => i!)
                .toList();

            if (ranking.isNotEmpty) {
              // Reorder videos by ranking
              final rankedVideos = <YouTubeVideo>[];
              for (final idx in ranking) {
                rankedVideos.add(videos[idx]);
              }
              // Add any videos not in ranking at the end
              for (var i = 0; i < videos.length; i++) {
                if (!ranking.contains(i)) {
                  rankedVideos.add(videos[i]);
                }
              }
              Logger.info('✅ AI-ranked videos: ${ranking.join(",")}');
              return rankedVideos;
            }
          }
        }
      }
    } catch (e) {
      Logger.warning('⚠️ Video ranking failed, using default order: $e');
    }

    return videos;
  }

  Future<List<YouTubeVideo>> searchYouTube(String query,
      {int maxResults = 5}) async {
    try {
      Logger.info('Searching YouTube: $query');

      final response = await _youtubeDio.get(
        '/search',
        queryParameters: {
          'part': 'snippet',
          'q': query,
          'type': 'video',
          'maxResults': maxResults,
          'key': AIConfig.youtubeAPIKey,
          'relevanceLanguage': 'en',
          'videoEmbeddable': 'true',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to search YouTube: ${response.statusCode}');
      }

      final items = response.data['items'] as List;
      final videos = items.map((item) => YouTubeVideo.fromJson(item)).toList();

      Logger.info('Found ${videos.length} YouTube videos');
      return videos;
    } catch (e) {
      Logger.error('Error searching YouTube: $e');
      rethrow;
    }
  }

  /// 🎓 DEEP YouTube Video Analysis - Analyzes video content and breaks it down for teaching
  /// Extracts transcript, identifies key concepts, creates analogies, and provides step-by-step breakdown
  Future<VideoAnalysis> analyzeYouTubeVideo(String videoUrl) async {
    try {
      Logger.info('🎓 Starting deep analysis of YouTube video: $videoUrl');

      // Extract video ID from URL
      final videoId = _extractVideoId(videoUrl);
      if (videoId == null) {
        throw Exception('Invalid YouTube URL');
      }

      // Step 1: Get video metadata
      final videoInfo = await _getVideoInfo(videoId);

      // Step 2: Get video transcript (captions)
      final transcript = await _getVideoTranscript(videoId);

      if (transcript.isEmpty) {
        throw Exception(
            'No transcript available for this video. The video may not have captions.');
      }

      // Step 3: Use advanced AI to analyze and break down content
      final analysis = await _analyzeVideoContent(
        videoId: videoId,
        title: videoInfo['title'] ?? 'Unknown',
        transcript: transcript,
        description: videoInfo['description'] ?? '',
      );

      Logger.info('✅ Video analysis complete!');
      return analysis;
    } catch (e) {
      Logger.error('Error analyzing YouTube video: $e');
      rethrow;
    }
  }

  /// Extract video ID from YouTube URL
  String? _extractVideoId(String url) {
    // Patterns: youtube.com/watch?v=ID, youtu.be/ID, youtube.com/embed/ID
    final patterns = [
      RegExp(r'youtube\.com/watch\?v=([^&]+)'),
      RegExp(r'youtu\.be/([^?]+)'),
      RegExp(r'youtube\.com/embed/([^?]+)'),
      RegExp(r'youtube\.com/v/([^?]+)'),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(url);
      if (match != null) {
        return match.group(1);
      }
    }
    return null;
  }

  /// Get video metadata from YouTube API
  Future<Map<String, dynamic>> _getVideoInfo(String videoId) async {
    try {
      final response = await _youtubeDio.get(
        '/videos',
        queryParameters: {
          'part': 'snippet,contentDetails,statistics',
          'id': videoId,
          'key': AIConfig.youtubeAPIKey,
        },
      );

      if (response.statusCode == 200 && response.data['items'].isNotEmpty) {
        final item = response.data['items'][0];
        return {
          'title': item['snippet']['title'],
          'description': item['snippet']['description'],
          'duration': item['contentDetails']['duration'],
          'views': item['statistics']['viewCount'],
        };
      }
      return {};
    } catch (e) {
      Logger.error('Error getting video info: $e');
      return {};
    }
  }

  /// Get video transcript using YouTube Transcript API (via third-party service or manual parsing)
  /// Note: This is a simplified implementation. For production, use youtube_transcript_api package
  Future<String> _getVideoTranscript(String videoId) async {
    try {
      // Option 1: Use YouTube's timedtext API (may require additional auth)
      // Option 2: Use third-party transcript API
      // Option 3: Parse caption tracks from video page

      // For now, we'll use a workaround: fetch captions via YouTube's timedtext endpoint
      final captionResponse = await Dio().get(
        'https://www.youtube.com/api/timedtext',
        queryParameters: {
          'v': videoId,
          'lang': 'en',
          'fmt': 'srv3',
        },
        options: Options(
          validateStatus: (status) => status! < 500,
        ),
      );

      if (captionResponse.statusCode == 200) {
        // Parse XML captions
        final captionText = _parseXMLCaptions(captionResponse.data.toString());
        return captionText;
      }

      // Fallback: Try to get auto-generated captions
      final autoResponse = await Dio().get(
        'https://www.youtube.com/api/timedtext',
        queryParameters: {
          'v': videoId,
          'lang': 'en',
          'kind': 'asr', // Auto-generated
          'fmt': 'srv3',
        },
        options: Options(
          validateStatus: (status) => status! < 500,
        ),
      );

      if (autoResponse.statusCode == 200) {
        return _parseXMLCaptions(autoResponse.data.toString());
      }

      return '';
    } catch (e) {
      Logger.error('Error getting transcript: $e');
      return '';
    }
  }

  /// Parse XML captions to plain text
  String _parseXMLCaptions(String xml) {
    try {
      // Simple regex-based parsing (for production, use xml package)
      final textPattern = RegExp(r'<text[^>]*>([^<]+)</text>');
      final matches = textPattern.allMatches(xml);
      final transcript = matches.map((m) => m.group(1)?.trim() ?? '').join(' ');

      // Decode HTML entities
      return transcript
          .replaceAll('&amp;', '&')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&quot;', '"')
          .replaceAll('&#39;', "'")
          .replaceAll('&nbsp;', ' ');
    } catch (e) {
      Logger.error('Error parsing XML captions: $e');
      return '';
    }
  }

  /// 🧠 Advanced AI analysis of video content
  Future<VideoAnalysis> _analyzeVideoContent({
    required String videoId,
    required String title,
    required String transcript,
    required String description,
  }) async {
    try {
      // Use Gemini 2.0 Pro for deep analysis
      final prompt = '''
You are an expert educator analyzing a YouTube video to help students learn. Break down the content in a comprehensive, teaching-focused way.

VIDEO TITLE: $title

VIDEO DESCRIPTION:
$description

FULL TRANSCRIPT:
${transcript.substring(0, transcript.length > 8000 ? 8000 : transcript.length)}...

YOUR TASK: Provide a comprehensive educational breakdown in the following JSON format:

{
  "summary": "2-3 sentence overview of what the video teaches",
  "keyConcepts": [
    {
      "concept": "Main concept name",
      "explanation": "Clear explanation in simple terms",
      "analogy": "Relatable real-world analogy to help understand",
      "timestamp": "Approximate time this is covered (e.g., 2:30)"
    }
  ],
  "importantTimestamps": [
    {
      "time": "0:45",
      "description": "What happens at this moment",
      "importance": "Why this moment matters for learning"
    }
  ],
  "teachingBreakdown": "Step-by-step breakdown of how the video teaches the topic. Explain like you're a tutor walking through it.",
  "prerequisites": ["Knowledge students should have before watching"],
  "practiceQuestions": ["Questions to test understanding after watching"],
  "difficulty": "beginner/intermediate/advanced"
}

Respond ONLY with valid JSON. Be thorough and educational.''';

      final response = await _geminiDio.post(
        '/models/gemini-2.0-flash:generateContent',
        queryParameters: {'key': AIConfig.geminiAPIKey},
        data: {
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.3,
            'maxOutputTokens': 4096,
          }
        },
      );

      if (response.statusCode == 200) {
        final candidates = response.data['candidates'] as List?;
        if (candidates != null && candidates.isNotEmpty) {
          final text = candidates[0]['content']['parts'][0]['text'] as String;

          // Extract JSON from response (remove markdown code blocks if present)
          String jsonText = text.trim();
          if (jsonText.startsWith('```json')) {
            jsonText = jsonText.substring(7);
          }
          if (jsonText.startsWith('```')) {
            jsonText = jsonText.substring(3);
          }
          if (jsonText.endsWith('```')) {
            jsonText = jsonText.substring(0, jsonText.length - 3);
          }
          jsonText = jsonText.trim();

          final analysisData = json.decode(jsonText);

          return VideoAnalysis(
            videoId: videoId,
            title: title,
            summary: analysisData['summary'] ?? '',
            keyConcepts: (analysisData['keyConcepts'] as List?)
                    ?.map((k) => KeyConcept(
                          concept: k['concept'] ?? '',
                          explanation: k['explanation'] ?? '',
                          analogy: k['analogy'] ?? '',
                          timestamp: k['timestamp'] ?? '',
                        ))
                    .toList() ??
                [],
            importantTimestamps: (analysisData['importantTimestamps'] as List?)
                    ?.map((t) => Timestamp(
                          time: t['time'] ?? '',
                          description: t['description'] ?? '',
                          importance: t['importance'] ?? '',
                        ))
                    .toList() ??
                [],
            teachingBreakdown: analysisData['teachingBreakdown'] ?? '',
            prerequisites: (analysisData['prerequisites'] as List?)
                    ?.map((p) => p.toString())
                    .toList() ??
                [],
            practiceQuestions: (analysisData['practiceQuestions'] as List?)
                    ?.map((q) => q.toString())
                    .toList() ??
                [],
            difficulty: analysisData['difficulty'] ?? 'intermediate',
          );
        }
      }

      throw Exception('Failed to analyze video content');
    } catch (e) {
      Logger.error('Error in AI content analysis: $e');
      rethrow;
    }
  }

  // ==================== ChatGPT Voice Chat (Speech-to-Text + Text-to-Speech) ====================

  /// Converts audio to text using OpenAI Whisper API
  Future<String> speechToText(String audioFilePath) async {
    try {
      Logger.info('Converting speech to text with Whisper: $audioFilePath');

      final file = File(audioFilePath);
      if (!await file.exists()) {
        throw Exception('Audio file not found: $audioFilePath');
      }

      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          audioFilePath,
          filename: 'audio.m4a',
        ),
        'model': 'whisper-1',
        'language': 'en',
      });

      final response = await _dio.post(
        '/audio/transcriptions',
        data: formData,
      );

      final transcription = response.data['text'] as String;
      Logger.info('Speech to text successful: $transcription');
      return transcription;
    } catch (e) {
      Logger.error('Error converting speech to text: $e');
      rethrow;
    }
  }

  /// Converts text to speech using OpenAI TTS API
  Future<String> textToSpeech(String text, {String voice = 'nova'}) async {
    try {
      Logger.info('Converting text to speech with OpenAI TTS: $text');

      final response = await _dio.post(
        '/audio/speech',
        data: {
          'model': 'tts-1',
          'input': text,
          'voice': voice, // alloy, echo, fable, onyx, nova, shimmer
          'speed': 1.0,
        },
        options: Options(
          responseType: ResponseType.bytes,
          receiveTimeout: const Duration(minutes: 2),
        ),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to generate speech: ${response.statusCode}');
      }

      final audioBytes = response.data as Uint8List;
      final filePath = await _saveAudio(
          audioBytes, 'tts_${DateTime.now().millisecondsSinceEpoch}');

      Logger.info('Text to speech successful: $filePath');
      return filePath;
    } catch (e) {
      Logger.error('Error converting text to speech: $e');
      rethrow;
    }
  }

  // ==================== Helper Methods ====================
  Future<String> _saveAudio(Uint8List bytes, String filename) async {
    final directory = await getApplicationDocumentsDirectory();
    final audioDir = Directory('${directory.path}/ai_generated/audio');

    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }

    final file = File('${audioDir.path}/$filename.mp3');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Future<String> _saveVideo(Uint8List bytes, String filename) async {
    final directory = await getApplicationDocumentsDirectory();
    final videosDir = Directory('${directory.path}/ai_generated/videos');

    if (!await videosDir.exists()) {
      await videosDir.create(recursive: true);
    }

    final file = File('${videosDir.path}/$filename.mp4');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Future<String> _saveImage(Uint8List bytes, String filename) async {
    final directory = await getApplicationDocumentsDirectory();
    final imagesDir = Directory('${directory.path}/ai_generated/images');

    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }

    final file = File('${imagesDir.path}/$filename.png');
    await file.writeAsBytes(bytes);
    return file.path;
  }
}

// YouTube Video Model
class YouTubeVideo {
  final String id;
  final String title;
  final String description;
  final String thumbnailUrl;
  final String channelTitle;
  final DateTime publishedAt;

  YouTubeVideo({
    required this.id,
    required this.title,
    required this.description,
    required this.thumbnailUrl,
    required this.channelTitle,
    required this.publishedAt,
  });

  factory YouTubeVideo.fromJson(Map<String, dynamic> json) {
    return YouTubeVideo(
      id: json['id']['videoId'] ?? '',
      title: json['snippet']['title'] ?? '',
      description: json['snippet']['description'] ?? '',
      thumbnailUrl: json['snippet']['thumbnails']['high']['url'] ?? '',
      channelTitle: json['snippet']['channelTitle'] ?? '',
      publishedAt: DateTime.parse(json['snippet']['publishedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'thumbnailUrl': thumbnailUrl,
      'channelTitle': channelTitle,
      'publishedAt': publishedAt.toIso8601String(),
      'youtubeUrl': youtubeUrl,
    };
  }

  factory YouTubeVideo.fromMap(Map<String, dynamic> map) {
    return YouTubeVideo(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      thumbnailUrl: map['thumbnailUrl'] as String,
      channelTitle: map['channelTitle'] as String,
      publishedAt: DateTime.parse(map['publishedAt'] as String),
    );
  }

  String get youtubeUrl => 'https://www.youtube.com/watch?v=$id';
}

/// Deep video analysis result with AI-powered breakdown
class VideoAnalysis {
  final String videoId;
  final String title;
  final String summary;
  final List<KeyConcept> keyConcepts;
  final List<Timestamp> importantTimestamps;
  final String teachingBreakdown;
  final List<String> prerequisites;
  final List<String> practiceQuestions;
  final String difficulty;

  VideoAnalysis({
    required this.videoId,
    required this.title,
    required this.summary,
    required this.keyConcepts,
    required this.importantTimestamps,
    required this.teachingBreakdown,
    required this.prerequisites,
    required this.practiceQuestions,
    required this.difficulty,
  });
}

class KeyConcept {
  final String concept;
  final String explanation;
  final String analogy;
  final String timestamp;

  KeyConcept({
    required this.concept,
    required this.explanation,
    required this.analogy,
    required this.timestamp,
  });
}

class Timestamp {
  final String time;
  final String description;
  final String importance;

  Timestamp({
    required this.time,
    required this.description,
    required this.importance,
  });
}
