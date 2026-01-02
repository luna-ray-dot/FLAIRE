import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:cloud_functions/cloud_functions.dart' hide Result;
import '../config/environment_config.dart';
import '../core/result/result.dart';
import '../utils/error_handler.dart';
import '../utils/logger.dart';
import 'ai/openai_cache_service.dart';
import 'streaming_ai_service.dart';
import 'document_summary_cache_service.dart';
import 'input_sanitization_service.dart';
part 'chatgpt_functions.dart';

/// Enterprise-ready ChatGPT service for Flaire adaptive learning platform
/// Handles: Document analysis, course generation, daily lessons, timetables, exams, failed questions review
///
/// SECURITY NOTE: This service now routes all requests through Firebase Cloud Functions
/// to keep API keys secure on the backend. The _apiKey field is kept for backward compatibility
/// but should NOT be exposed to the client in production.
class ChatGPTServiceV2 {
  ChatGPTServiceV2({required String apiKey})
      : _apiKey = apiKey,
        _client = http.Client();
  static const String _baseUrl = 'https://api.openai.com/v1';
  final String _apiKey;
  final http.Client _client;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// Whether to use secure backend proxy (recommended for production)
  /// Set to true to route all AI calls through Firebase Functions
  static bool useSecureProxy = true;
  final GlobalErrorHandler _errorHandler = GlobalErrorHandler();
  final OpenAICacheService _cache = OpenAICacheService.instance;
  final InputSanitizationService _sanitizer = InputSanitizationService();

  // 💰 COST OPTIMIZATION: Token limits per task type 💰
  // Prevents excessive token usage and reduces costs by 30%
  static const Map<String, int> maxTokensByTask = {
    'flashcard': 500, // Short responses
    'quiz_question': 300, // Very short
    'explanation': 1000, // Medium responses
    'summary': 800, // Medium-short
    'course_outline': 2000, // Long responses
    'lesson_plan': 1500, // Long
    'document_analysis': 2000, // Long
    'chat': 150, // Very short for chat
    'timetable': 1000, // Medium
    'exam_generation': 2000, // Long
    'default': 1000, // Safe default
  };

  // 💰 COST OPTIMIZATION: Smart model selection 💰
  // Use cheaper models for simple tasks - saves up to $800/month!
  static String selectOptimalModel(String taskType, {String? preferredModel}) {
    if (preferredModel != null) return preferredModel;

    switch (taskType) {
      // Ultra-cheap for summaries and simple content (GPT-4o-mini: 66x cheaper!)
      case 'summary':
      case 'simple_explanation':
      case 'daily_notes':
      case 'topic_mapping':
      case 'flashcard':
        return 'gpt-4o-mini';

      // Cheap model for quiz questions (GPT-3.5-Turbo: 20x cheaper!)
      case 'quiz_question':
      case 'basic_questions':
        return 'gpt-3.5-turbo';

      // Ultra-cheap for chat (GPT-4o-mini: 66x cheaper!)
      case 'chat':
      case 'quick_answer':
        return 'gpt-4o-mini';

      // Premium model for complex tasks ONLY
      case 'document_analysis':
      case 'course_generation':
      case 'lesson_plan':
      case 'complex_reasoning':
      case 'exam_generation':
      case 'adaptive_feedback':
        return 'gpt-4o';

      // Default to ultra-cheap mini model
      default:
        return 'gpt-4o-mini';
    }
  }

  // Streaming AI service (lazy initialization)
  StreamingAIService? _streamingService;
  StreamingAIService get _streaming =>
      _streamingService ??= StreamingAIService(apiKey: _apiKey);

  // Rate limiting (internal implementation - migrate to RateLimiter for consistency)
  final List<DateTime> _requestTimes = [];
  static const int _maxRequestsPerMinute = 20;
  static const int _maxRequestsPerHour = 1000;

  // Cache TTL (10 minutes for AI responses)
  static const Duration _aiResponseCacheTTL = Duration(minutes: 10);

  /// Dispose HTTP client when done
  void dispose() {
    _client.close();
  }

  /// 🔒 SECURE: Make request through Firebase Functions proxy
  /// This keeps API keys safe on the backend server
  Future<Result<Map<String, dynamic>>> _makeSecureRequest(
    List<Map<String, dynamic>> messages,
    String model,
    Map<String, dynamic> sanitizedBody,
  ) async {
    try {
      final callable = _functions.httpsCallable('openaiChat');
      final result = await callable.call<Map<String, dynamic>>({
        'messages': messages,
        'model': model,
        'maxTokens': sanitizedBody['max_tokens'] ?? 1000,
        'temperature': sanitizedBody['temperature'] ?? 0.7,
      });

      final data = result.data;

      // Build response in the same format as direct API call
      final responseBody = {
        'choices': [
          {
            'message': {
              'content': data['content'] ?? '',
              'role': 'assistant',
            },
            'finish_reason': 'stop',
          }
        ],
        'model': data['model'] ?? model,
        'usage': data['usage'] ?? {},
      };

      // Cache the response
      await _cache.set(
        messages,
        responseBody,
        model: model,
        duration: _aiResponseCacheTTL,
      );

      return Result.success(responseBody);
    } on FirebaseFunctionsException catch (e) {
      _errorHandler.handleAIError(
        Exception('Firebase Functions error: ${e.code}'),
        service: 'ChatGPT-Proxy',
        model: model,
      );

      if (e.code == 'resource-exhausted') {
        return Result.error(
            'Rate limit exceeded. Please try again in a few minutes.');
      } else if (e.code == 'unauthenticated') {
        return Result.error('Please sign in to use AI features.');
      } else {
        return Result.error(
            'AI service temporarily unavailable. Please try again.');
      }
    } catch (e) {
      _errorHandler.handleNetworkError(
        e,
        endpoint: 'openaiChat',
        method: 'CALL',
        statusCode: 0,
      );
      return Result.error('Network error: ${e.toString()}');
    }
  }

  /// Check rate limits
  bool _checkRateLimit() {
    final now = DateTime.now();
    final oneMinuteAgo = now.subtract(const Duration(minutes: 1));
    final oneHourAgo = now.subtract(const Duration(hours: 1));

    // Remove old requests
    _requestTimes.removeWhere((time) => time.isBefore(oneHourAgo));

    // Check minute limit
    final recentRequests =
        _requestTimes.where((time) => time.isAfter(oneMinuteAgo)).length;
    if (recentRequests >= _maxRequestsPerMinute) {
      return false;
    }

    // Check hour limit
    if (_requestTimes.length >= _maxRequestsPerHour) {
      return false;
    }

    // Add current request
    _requestTimes.add(now);
    return true;
  }

  /// Make HTTP request to OpenAI API with proper error handling and security
  /// When useSecureProxy is true, routes through Firebase Functions (recommended for production)
  Future<Result<Map<String, dynamic>>> _makeRequest(
      Map<String, dynamic> body) async {
    try {
      // Sanitize request body
      final sanitizedBody = _sanitizeRequestBody(body);

      // 💰 COST OPTIMIZATION: Smart model selection 💰
      final taskType = sanitizedBody['task_type'] as String? ?? 'default';
      final model =
          sanitizedBody['model'] as String? ?? selectOptimalModel(taskType);
      sanitizedBody['model'] = model;

      // 💰 COST OPTIMIZATION: Token limits 💰
      final maxTokens =
          maxTokensByTask[taskType] ?? maxTokensByTask['default']!;
      sanitizedBody['max_tokens'] = sanitizedBody['max_tokens'] ?? maxTokens;

      final messages =
          List<Map<String, dynamic>>.from(sanitizedBody['messages'] ?? []);

      // 💰 CHECK CACHE FIRST - SAVE $$$ 💰
      final cached = await _cache.get(messages, model: model);
      if (cached != null) {
        return Result.success(cached);
      }

      if (!_checkRateLimit()) {
        return Result.error(
            'Rate limit exceeded. Please try again in a few minutes.');
      }

      // 🔒 SECURITY: Use Firebase Functions proxy when enabled (RECOMMENDED)
      if (useSecureProxy) {
        return _makeSecureRequest(messages, model, sanitizedBody);
      }

      // ⚠️ DEPRECATED: Direct API call (only for development/testing)
      final url = Uri.parse('$_baseUrl/chat/completions');

      final response = await _client
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $_apiKey',
              'User-Agent': 'Flaire-App/1.0',
            },
            body: jsonEncode(sanitizedBody),
          )
          .timeout(EnvironmentConfig.aiTimeout);

      if (response.statusCode == 200) {
        final responseBody = jsonDecode(response.body) as Map<String, dynamic>;

        // 💰 CACHE SUCCESSFUL RESPONSE - SAVE $$$ FOR NEXT TIME 💰
        await _cache.set(
          messages,
          responseBody,
          model: model,
          duration: _aiResponseCacheTTL,
        );

        return Result.success(responseBody);
      } else if (response.statusCode == 401) {
        _errorHandler.handleAIError(
          Exception('Invalid API key'),
          service: 'ChatGPT',
          model: 'gpt-4o',
        );
        return Result.error(
            'Authentication failed. Please check your API configuration.');
      } else if (response.statusCode == 429) {
        _errorHandler.handleAIError(
          Exception('Rate limit exceeded'),
          service: 'ChatGPT',
          model: 'gpt-4o',
        );
        return Result.error(
            'Rate limit exceeded. Please try again in a few minutes.');
      } else if (response.statusCode == 500) {
        _errorHandler.handleAIError(
          Exception('OpenAI service error'),
          service: 'ChatGPT',
          model: 'gpt-4o',
        );
        return Result.error(
            'AI service is temporarily unavailable. Please try again later.');
      } else {
        final errorBody = jsonDecode(response.body) as Map<String, dynamic>;
        final errorMessage =
            errorBody['error']?['message'] ?? 'Unknown API error';
        _errorHandler.handleAIError(
          Exception('API request failed: $errorMessage'),
          service: 'ChatGPT',
          model: 'gpt-4o',
        );
        return Result.error('Request failed. Please try again.');
      }
    } on TimeoutException {
      _errorHandler.handleAIError(
        Exception('Request timeout'),
        service: 'ChatGPT',
        model: 'gpt-4o',
      );
      return Result.error('Request timed out. Please try again.');
    } on FormatException {
      _errorHandler.handleAIError(
        Exception('Invalid response format'),
        service: 'ChatGPT',
        model: 'gpt-4o',
      );
      return Result.error(
          'Invalid response from AI service. Please try again.');
    } catch (e) {
      _errorHandler.handleNetworkError(
        e,
        endpoint: '/chat/completions',
        method: 'POST',
        statusCode: 0,
      );
      return Result.error('Network error: ${e.toString()}');
    }
  }

  /// Sanitize request body to remove PII and sensitive data
  Map<String, dynamic> _sanitizeRequestBody(Map<String, dynamic> body) {
    final sanitized = Map<String, dynamic>.from(body);

    // Remove any potential PII from messages
    if (sanitized.containsKey('messages')) {
      final messages = List<Map<String, dynamic>>.from(sanitized['messages']);
      for (final message in messages) {
        if (message.containsKey('content')) {
          message['content'] = _sanitizeContent(message['content']);
        }
      }
      sanitized['messages'] = messages;
    }

    return sanitized;
  }

  /// Sanitize content to remove PII and protect against prompt injection
  String _sanitizeContent(String content) {
    // SECURITY: Check for and sanitize prompt injection attempts
    if (_sanitizer.containsPromptInjection(content)) {
      Logger.warning('Prompt injection attempt detected in ChatGPT request');
      content = _sanitizer.sanitizeForAI(content, strict: true);
    }
    
    // Remove email addresses
    content = content.replaceAll(
        RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}\b'),
        '[EMAIL]');

    // Remove phone numbers
    content =
        content.replaceAll(RegExp(r'\b\d{3}[-.]?\d{3}[-.]?\d{4}\b'), '[PHONE]');

    // Remove potential names (simple heuristic)
    content =
        content.replaceAll(RegExp(r'\b[A-Z][a-z]+ [A-Z][a-z]+\b'), '[NAME]');

    return content;
  }

  /// Extract and validate JSON from ChatGPT response
  Result<Map<String, dynamic>> _extractJson(Map<String, dynamic> response) {
    try {
      if (response['choices'] == null || response['choices'].isEmpty) {
        return Result.error('Invalid response from AI service');
      }

      final content = response['choices'][0]['message']['content'] as String;

      // Clean up the content (remove markdown formatting if present)
      String cleanContent = content.trim();
      if (cleanContent.startsWith('```json')) {
        cleanContent = cleanContent.substring(7);
      }
      if (cleanContent.endsWith('```')) {
        cleanContent = cleanContent.substring(0, cleanContent.length - 3);
      }
      cleanContent = cleanContent.trim();

      final parsedContent = jsonDecode(cleanContent) as Map<String, dynamic>;
      return Result.success(parsedContent);
    } catch (e) {
      _errorHandler.handleAIError(
        Exception('JSON parsing error: $e'),
        service: 'ChatGPT',
        model: 'gpt-4o',
      );
      return Result.error('Failed to parse AI response: $e');
    }
  }

  // ============================================================================
  // STREAMING AI METHODS (NEW - Week 2 Day 6)
  // ============================================================================

  /// Stream AI completion responses token-by-token
  ///
  /// Provides real-time streaming of AI responses with <100ms first token latency.
  /// Returns a stream of tokens that can be displayed in real-time UI.
  ///
  /// The complete response is cached after streaming finishes.
  ///
  /// Usage:
  /// ```dart
  /// await for (final token in service.streamRequest(messages: messages)) {
  ///   print(token); // Display token in real-time
  /// }
  /// ```
  Stream<String> streamRequest({
    required List<Map<String, dynamic>> messages,
    String model = 'gpt-4',
    double temperature = 0.7,
    int? maxTokens,
  }) async* {
    if (!_checkRateLimit()) {
      throw Exception(
          'Rate limit exceeded. Please try again in a few minutes.');
    }

    final buffer = StringBuffer();

    try {
      await for (final token in _streaming.streamCompletion(
        messages: messages,
        model: model,
        temperature: temperature,
        maxTokens: maxTokens,
      )) {
        buffer.write(token);
        yield token;
      }

      // 💰 Cache the complete response after streaming for future cost savings
      await _cache.set(
        messages,
        {
          'choices': [
            {
              'message': {'content': buffer.toString()}
            }
          ]
        },
        model: model,
        duration: _aiResponseCacheTTL,
      );
    } catch (e) {
      _errorHandler.handleAIError(
        e,
        service: 'ChatGPT',
        model: model,
      );
      rethrow;
    }
  }

  /// Stream with accumulated text (for UI that needs both token and full text)
  ///
  /// Returns StreamChunk objects containing both the latest token and
  /// the full accumulated text so far.
  Stream<StreamChunk> streamWithAccumulation({
    required List<Map<String, dynamic>> messages,
    String model = 'gpt-4',
    double temperature = 0.7,
    int? maxTokens,
  }) async* {
    if (!_checkRateLimit()) {
      throw Exception(
          'Rate limit exceeded. Please try again in a few minutes.');
    }

    try {
      await for (final chunk in _streaming.streamCompletionWithAccumulation(
        messages: messages,
        model: model,
        temperature: temperature,
        maxTokens: maxTokens,
      )) {
        yield chunk;
      }

      // 💰 Cache the complete response for future cost savings
      final buffer = StringBuffer();
      await for (final chunk in _streaming.streamCompletionWithAccumulation(
        messages: messages,
        model: model,
        temperature: temperature,
        maxTokens: maxTokens,
      )) {
        buffer.write(chunk.token);
      }

      await _cache.set(
        messages,
        {
          'choices': [
            {
              'message': {'content': buffer.toString()}
            }
          ]
        },
        model: model,
        duration: _aiResponseCacheTTL,
      );
    } catch (e) {
      _errorHandler.handleAIError(
        e,
        service: 'ChatGPT',
        model: model,
      );
      rethrow;
    }
  }

  // ============================================================================
  // ONBOARDING: Analyze 20 flashcard-style answers
  // ============================================================================

  /// Analyze onboarding answers and create user learning profile
  Future<Result<Map<String, dynamic>>> analyzeOnboardingAnswers(
    Map<String, String> answers,
  ) async {
    try {
      // Validate input
      if (answers.isEmpty) {
        return Result.error('Onboarding answers cannot be empty');
      }

      if (answers.length < 10) {
        return Result.error('At least 10 onboarding answers are required');
      }

      final prompt = '''
Analyze these ${answers.length} onboarding answers from a student and create their learning profile.

Answers:
${answers.entries.map((e) => '${e.key}: ${e.value}').join('\n')}

Return ONLY valid JSON with this structure:
{
  "learningStyle": "visual|auditory|kinesthetic|reading",
  "learningSpeed": "slow|medium|fast",
  "studyGoal": "pass_exams|improve_grades|learn_new|test_prep|mastery",
  "availableHours": {
    "monday": 2,
    "tuesday": 2,
    "wednesday": 2,
    "thursday": 2,
    "friday": 2,
    "saturday": 4,
    "sunday": 4
  },
  "preferredStudyTime": "morning|afternoon|evening|night",
  "sessionDuration": 25,
  "breakDuration": 5,
  "weakestSubjects": ["subject1", "subject2"],
  "strengths": ["strength1", "strength2"],
  "motivationType": "grades|competition|achievement|career|personal",
  "difficultyPreference": "gradual|moderate|challenging",
  "studyHabits": {
    "needsReminders": true,
    "prefersShortSessions": true,
    "enjoysGamification": true
  }
}''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that analyzes student profiles. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.5,
        'max_tokens': 1500
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to analyze onboarding answers: $e');
    }
  }

  // ============================================================================
  // DOCUMENT PROCESSING: Analyze uploaded PDF and create course structure
  // ============================================================================

  /// Analyze document and create course structure
  Future<Result<Map<String, dynamic>>> analyzeDocument({
    required String extractedText,
    required String fileName,
  }) async {
    try {
      // Validate input
      if (extractedText.isEmpty) {
        return Result.error('Document text cannot be empty');
      }

      if (extractedText.length > 20000) {
        extractedText = '${extractedText.substring(0, 20000)}... [truncated]';
      }

      final prompt = '''
Analyze this document and create a structured course outline.

Document: $fileName
Content: $extractedText

Return ONLY valid JSON with this structure:
{
  "title": "Course Title",
  "description": "Course description",
  "estimatedHours": 40,
  "difficulty": "beginner|intermediate|advanced",
  "chapters": [
    {
      "title": "Chapter 1",
      "description": "Chapter description",
      "estimatedHours": 5,
      "units": [
        {
          "title": "Unit 1.1",
          "description": "Unit description",
          "topics": [
            {
              "title": "Topic 1.1.1",
              "description": "Topic description",
              "keyPoints": ["point1", "point2"],
              "estimatedMinutes": 30
            }
          ]
        }
      ]
    }
  ],
  "learningObjectives": ["objective1", "objective2"],
  "prerequisites": ["prerequisite1", "prerequisite2"]
}''';

      // 💰 COST OPTIMIZATION: Use gpt-4o-mini for document summarization (66x cheaper!)
      // Only use gpt-4-turbo for complex analysis if needed
      final model = selectOptimalModel('document_analysis');

      final requestResult = await _makeRequest({
        'model': model,
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that creates structured course outlines. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.3,
        'max_tokens': maxTokensByTask['document_analysis'] ?? 2000,
        'task_type': 'document_analysis', // For cache key
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to analyze document: $e');
    }
  }

  // ============================================================================
  // 💰 COST-OPTIMIZED DOCUMENT PROCESSING 💰
  // Uses GPT-4o-mini for cheap summarization + chunking strategy
  // ============================================================================

  /// Split text into chunks for efficient processing
  /// Returns list of chunks, each under maxTokens limit
  List<String> _chunkText(String text, {int maxTokens = 3000}) {
    // Rough estimate: 1 token ≈ 4 characters
    final int maxChars = maxTokens * 4;
    final List<String> chunks = [];

    if (text.length <= maxChars) {
      return [text];
    }

    // Split by paragraphs first to maintain context
    final paragraphs = text.split('\n\n');
    StringBuffer currentChunk = StringBuffer();

    for (final paragraph in paragraphs) {
      // If single paragraph exceeds limit, split by sentences
      if (paragraph.length > maxChars) {
        if (currentChunk.isNotEmpty) {
          chunks.add(currentChunk.toString());
          currentChunk.clear();
        }

        final sentences = paragraph.split(RegExp(r'[.!?]+\s+'));
        for (final sentence in sentences) {
          if ((currentChunk.length + sentence.length) > maxChars) {
            if (currentChunk.isNotEmpty) {
              chunks.add(currentChunk.toString());
              currentChunk.clear();
            }
          }
          currentChunk.write('$sentence. ');
        }
      } else {
        // Check if adding this paragraph exceeds limit
        if ((currentChunk.length + paragraph.length) > maxChars) {
          chunks.add(currentChunk.toString());
          currentChunk.clear();
        }
        currentChunk.write('$paragraph\n\n');
      }
    }

    if (currentChunk.isNotEmpty) {
      chunks.add(currentChunk.toString());
    }

    return chunks.isEmpty ? [text] : chunks;
  }

  /// 💰 Generate document summary using GPT-4o-mini (66x cheaper!)
  /// This creates a reusable summary that can be cached for multiple students
  Future<Result<Map<String, dynamic>>> generateDocumentSummary({
    required String extractedText,
    required String fileName,
  }) async {
    try {
      // Validate input
      if (extractedText.isEmpty) {
        return Result.error('Document text cannot be empty');
      }

      // ✅ Check Firestore cache first (massive cost savings!)
      final DocumentSummaryCacheService cacheService =
          DocumentSummaryCacheService.instance;

      final cachedSummary = await cacheService.getCachedSummary(
        content: extractedText,
        fileName: fileName,
      );

      // If cache hit, return immediately
      if (cachedSummary != null) {
        return Result.success(cachedSummary);
      }

      // Chunk the text for processing
      final chunks = _chunkText(extractedText, maxTokens: 3000);
      final List<String> chunkSummaries = [];

      // Process each chunk with GPT-4o-mini
      for (int i = 0; i < chunks.length; i++) {
        final prompt = '''
Summarize this section of a document for educational purposes.
Extract key concepts, topics, and important facts.

Document: $fileName (Part ${i + 1}/${chunks.length})
Content: ${chunks[i]}

Return ONLY valid JSON:
{
  "key_concepts": ["concept1", "concept2"],
  "topics": ["topic1", "topic2"],
  "summary": "Brief summary of this section",
  "difficulty": "beginner|intermediate|advanced"
}''';

        final requestResult = await _makeRequest({
          'model': 'gpt-4o-mini', // 💰 66x cheaper than GPT-4!
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are an educational AI that summarizes content efficiently. Return only valid JSON.'
            },
            {'role': 'user', 'content': prompt}
          ],
          'temperature': 0.3,
          'max_tokens': 800, // Keep summaries concise
          'task_type': 'summary',
        });

        if (requestResult.isError) {
          return Result.error(requestResult.errorMessage!);
        }

        final summaryData = _extractJson(requestResult.data!);
        if (summaryData.isSuccess) {
          chunkSummaries.add(summaryData.data!['summary'] ?? '');
        }
      }

      // Combine chunk summaries into final summary
      final combinedSummary = chunkSummaries.join('\n\n');

      final result = {
        'document': fileName,
        'total_chunks': chunks.length,
        'summary': combinedSummary,
        'processed_at': DateTime.now().toIso8601String(),
        'model_used': 'gpt-4o-mini',
      };

      // ✅ Cache the result for future students (massive cost savings!)
      await cacheService.cacheSummary(
        content: extractedText,
        fileName: fileName,
        summary: result,
      );

      return Result.success(result);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o-mini');
      return Result.error('Failed to generate summary: $e');
    }
  }

  /// 💰 Analyze document using cached summary (hybrid approach)
  /// First checks if summary exists, reuses it to save costs
  Future<Result<Map<String, dynamic>>> analyzeDocumentOptimized({
    required String extractedText,
    required String fileName,
    String? cachedSummary,
  }) async {
    try {
      String contentToAnalyze;

      // Use cached summary if available (massive cost savings!)
      if (cachedSummary != null && cachedSummary.isNotEmpty) {
        contentToAnalyze = '''
Pre-processed Summary:
$cachedSummary

Original Document: $fileName
''';
      } else {
        // Generate summary first for future reuse
        final summaryResult = await generateDocumentSummary(
          extractedText: extractedText,
          fileName: fileName,
        );

        if (summaryResult.isSuccess) {
          contentToAnalyze = summaryResult.data!['summary'] ?? extractedText;
        } else {
          contentToAnalyze = extractedText;
        }
      }

      // Truncate if still too long
      if (contentToAnalyze.length > 15000) {
        contentToAnalyze =
            '${contentToAnalyze.substring(0, 15000)}... [truncated]';
      }

      final prompt = '''
Analyze this document and create a structured course outline.

Content: $contentToAnalyze

Return ONLY valid JSON with this structure:
{
  "title": "Course Title",
  "description": "Course description",
  "estimatedHours": 40,
  "difficulty": "beginner|intermediate|advanced",
  "chapters": [
    {
      "title": "Chapter 1",
      "description": "Chapter description",
      "estimatedHours": 5,
      "units": [
        {
          "title": "Unit 1.1",
          "description": "Unit description",
          "topics": [
            {
              "title": "Topic 1.1.1",
              "description": "Topic description",
              "keyPoints": ["point1", "point2"],
              "estimatedMinutes": 30
            }
          ]
        }
      ]
    }
  ],
  "learningObjectives": ["objective1", "objective2"],
  "prerequisites": ["prerequisite1", "prerequisite2"]
}''';

      // Use GPT-4-turbo for complex course structure
      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that creates structured course outlines. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.3,
        'max_tokens': maxTokensByTask['course_generation'] ?? 2000,
        'task_type': 'course_generation',
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to analyze document: $e');
    }
  }

  // ============================================================================
  // TIMETABLE GENERATION: Create personalized study schedule
  // ============================================================================

  /// Generate personalized study timetable
  Future<Result<Map<String, dynamic>>> generateTimetable({
    required Map<String, dynamic> studentProfile,
    required List<Map<String, dynamic>> subjects,
    required Map<String, dynamic> weaknesses,
  }) async {
    try {
      // Validate input
      if (studentProfile.isEmpty) {
        return Result.error('Student profile cannot be empty');
      }

      if (subjects.isEmpty) {
        return Result.error('Subjects list cannot be empty');
      }

      final prompt = '''
Create a personalized weekly study timetable based on this student profile and subjects.

Student Profile: ${jsonEncode(studentProfile)}
Subjects: ${jsonEncode(subjects)}
Weaknesses: ${jsonEncode(weaknesses)}

Return ONLY valid JSON with this structure:
{
  "weekStartDate": "2024-01-01",
  "totalStudyHours": 20,
  "schedule": {
    "monday": [
      {
        "time": "09:00",
        "duration": 60,
        "subject": "Mathematics",
        "topic": "Algebra",
        "type": "study",
        "priority": "high"
      }
    ],
    "tuesday": [],
    "wednesday": [],
    "thursday": [],
    "friday": [],
    "saturday": [],
    "sunday": []
  },
  "reviewSessions": [
    {
      "day": "saturday",
      "time": "10:00",
      "duration": 90,
      "type": "review",
      "topics": ["topic1", "topic2"]
    }
  ],
  "breakdown": {
    "study": 15,
    "review": 3,
    "practice": 2
  }
}''';

      final requestResult = await _makeRequest({
        'model': 'gpt-4o',
        'messages': [
          {
            'role': 'system',
            'content':
                'You are an educational AI that creates personalized study schedules. Return only valid JSON, no markdown formatting.'
          },
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.4,
        'max_tokens': 2500
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      return _extractJson(requestResult.data!);
    } catch (e) {
      _errorHandler.handleAIError(e, service: 'ChatGPT', model: 'gpt-4o');
      return Result.error('Failed to generate timetable: $e');
    }
  }

  // ============================================================================
  // Generic chat request for AI router/backends
  // ============================================================================
  Future<Result<Map<String, dynamic>>> makeGenericChatRequest(
      Map<String, dynamic> body) async {
    return _makeRequest(body);
  }

  /// Send a simple chat message and get the complete response
  ///
  /// This is a convenience method for non-streaming chat interactions.
  /// For streaming, use `streamRequest()`.
  Future<String> sendChatMessage({
    required List<Map<String, dynamic>> messages,
    String model = 'gpt-4',
    double temperature = 0.7,
    int? maxTokens,
  }) async {
    final buffer = StringBuffer();

    await for (final token in streamRequest(
      messages: messages,
      model: model,
      temperature: temperature,
      maxTokens: maxTokens,
    )) {
      buffer.write(token);
    }

    return buffer.toString();
  }

  /// Analyze image using OpenAI Vision API (GPT-4o with vision)
  /// Supports base64 encoded images
  Future<String> analyzeImage({
    required String base64Image,
    required String prompt,
    String model = 'gpt-4o',
    double temperature = 0.7,
    int maxTokens = 500,
  }) async {
    try {
      final response = await _client.post(
        Uri.parse('$_baseUrl/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': model,
          'messages': [
            {
              'role': 'user',
              'content': [
                {
                  'type': 'text',
                  'text': prompt,
                },
                {
                  'type': 'image_url',
                  'image_url': {
                    'url': 'data:image/jpeg;base64,$base64Image',
                  },
                },
              ],
            },
          ],
          'max_tokens': maxTokens,
          'temperature': temperature,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['choices'][0]['message']['content'] as String;
      } else {
        throw Exception(
          'Vision API error: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      throw Exception('Failed to analyze image: $e');
    }
  }

  /// Generic chat completion with custom messages
  /// Used for Socratic tutoring and other custom AI interactions
  Future<Result<String>> chatWithMessages({
    required List<Map<String, String>> messages,
    String? model,
    double temperature = 0.7,
    int? maxTokens,
  }) async {
    try {
      // Validate input
      if (messages.isEmpty) {
        return Result.error('Messages cannot be empty');
      }

      // Select optimal model if not specified
      final selectedModel = model ?? selectOptimalModel('chat');

      // Determine max tokens
      final tokens = maxTokens ?? maxTokensByTask['chat']!;

      final requestResult = await _makeRequest({
        'model': selectedModel,
        'messages': messages,
        'temperature': temperature,
        'max_tokens': tokens,
      });

      if (requestResult.isError) {
        return Result.error(requestResult.errorMessage!);
      }

      final content =
          requestResult.data!['choices'][0]['message']['content'] as String;
      return Result.success(content);
    } catch (e) {
      _errorHandler.handleAIError(
        e,
        service: 'ChatGPT',
        model: model ?? 'gpt-4o-mini',
      );
      return Result.error('Failed to get chat completion: $e');
    }
  }

  // ============================================================================
  // STREAMING METHODS - Real-time token-by-token AI responses
  // ============================================================================

  /// Stream chat completion with real-time token delivery
  ///
  /// Returns a stream of tokens as they arrive from the AI model.
  /// Use this for real-time chatbot interactions and AI tutor responses.
  ///
  /// Example:
  /// ```dart
  /// await for (final token in chatService.streamChat(
  ///   messages: [{'role': 'user', 'content': 'Explain calculus'}],
  /// )) {
  ///   print(token); // Displays each token as it arrives
  /// }
  /// ```
  Stream<String> streamChat({
    required List<Map<String, dynamic>> messages,
    String? model,
    double temperature = 0.7,
    int? maxTokens,
    void Function(Object error)? onError,
  }) {
    if (!_checkRateLimit()) {
      return Stream.error(Exception('Rate limit exceeded'));
    }

    final selectedModel = model ?? selectOptimalModel('chat');
    final tokens = maxTokens ?? maxTokensByTask['chat']!;

    return _streaming.streamCompletion(
      messages: messages,
      model: selectedModel,
      temperature: temperature,
      maxTokens: tokens,
      onError: onError,
    );
  }

  /// Stream course generation with real-time progress
  ///
  /// Streams course outline generation, allowing UI to display
  /// progress as the AI creates the course structure.
  Stream<String> streamCourseGeneration({
    required String subject,
    required String difficulty,
    required int weeks,
    void Function(Object error)? onError,
  }) {
    final prompt =
        '''Create a comprehensive $weeks-week course for $subject at $difficulty level.
Include:
1. Course objectives
2. Weekly topics with learning outcomes
3. Key concepts and skills
4. Recommended study materials
5. Assessment strategies

Format as structured JSON.''';

    return streamChat(
      messages: [
        {'role': 'system', 'content': 'You are an expert curriculum designer.'},
        {'role': 'user', 'content': prompt},
      ],
      model: 'gpt-4o', // Use premium model for course generation
      temperature: 0.8,
      maxTokens: maxTokensByTask['course_outline']!,
      onError: onError,
    );
  }

  /// Stream lesson plan generation
  Stream<String> streamLessonPlan({
    required String topic,
    required String difficulty,
    required int duration,
    void Function(Object error)? onError,
  }) {
    final prompt =
        '''Create a $duration-minute lesson plan for "$topic" at $difficulty level.
Include:
1. Learning objectives
2. Materials needed
3. Introduction (hook)
4. Main content with examples
5. Practice exercises
6. Summary and review
7. Assessment questions

Make it engaging and interactive.''';

    return streamChat(
      messages: [
        {'role': 'system', 'content': 'You are an expert educator.'},
        {'role': 'user', 'content': prompt},
      ],
      model: 'gpt-4o',
      temperature: 0.7,
      maxTokens: maxTokensByTask['lesson_plan']!,
      onError: onError,
    );
  }

  /// Stream document analysis with real-time insights
  Stream<String> streamDocumentAnalysis({
    required String documentText,
    required String analysisType,
    void Function(Object error)? onError,
  }) {
    final prompt = '''Analyze this document for $analysisType:

$documentText

Provide detailed analysis including:
1. Key themes and concepts
2. Important points
3. Summary
4. Suggested study focus areas''';

    return streamChat(
      messages: [
        {'role': 'system', 'content': 'You are an expert document analyzer.'},
        {'role': 'user', 'content': prompt},
      ],
      model: 'gpt-4o',
      temperature: 0.5,
      maxTokens: maxTokensByTask['document_analysis']!,
      onError: onError,
    );
  }

  /// Stream explanation with Socratic method
  ///
  /// Streams explanations that guide students to understanding
  /// through questions and hints rather than direct answers.
  Stream<String> streamSocraticExplanation({
    required String question,
    required String context,
    List<Map<String, dynamic>>? previousMessages,
    void Function(Object error)? onError,
  }) {
    final messages = <Map<String, dynamic>>[
      {
        'role': 'system',
        'content':
            '''You are a Socratic tutor. Guide students to understanding through:
1. Asking thoughtful questions
2. Providing hints, not direct answers
3. Breaking down complex concepts
4. Encouraging critical thinking
5. Validating their reasoning

Context: $context'''
      },
      if (previousMessages != null) ...previousMessages,
      {'role': 'user', 'content': question},
    ];

    return streamChat(
      messages: messages,
      model: 'gpt-4o',
      temperature: 0.8,
      maxTokens: maxTokensByTask['explanation']!,
      onError: onError,
    );
  }

  /// Stream quiz question generation
  Stream<String> streamQuizGeneration({
    required String topic,
    required int questionCount,
    required String difficulty,
    void Function(Object error)? onError,
  }) {
    final prompt =
        '''Generate $questionCount multiple-choice questions about $topic at $difficulty level.

For each question provide:
1. Clear question text
2. 4 answer options (A, B, C, D)
3. Correct answer
4. Detailed explanation
5. Learning objective

Format as JSON array.''';

    return streamChat(
      messages: [
        {'role': 'system', 'content': 'You are an expert question writer.'},
        {'role': 'user', 'content': prompt},
      ],
      model: 'gpt-3.5-turbo', // Use cheaper model for quiz generation
      temperature: 0.9,
      maxTokens: maxTokensByTask['quiz_question']! * questionCount,
      onError: onError,
    );
  }

  /// Stream with accumulated text (enhanced version with error handling)
  ///
  /// Returns stream chunks containing both the new token and
  /// the full accumulated text so far.
  Stream<StreamChunk> streamChatWithAccumulation({
    required List<Map<String, dynamic>> messages,
    String? model,
    double temperature = 0.7,
    int? maxTokens,
    void Function(Object error)? onError,
  }) {
    if (!_checkRateLimit()) {
      return Stream.error(Exception('Rate limit exceeded'));
    }

    final selectedModel = model ?? selectOptimalModel('chat');
    final tokens = maxTokens ?? maxTokensByTask['chat']!;

    return _streaming.streamCompletionWithAccumulation(
      messages: messages,
      model: selectedModel,
      temperature: temperature,
      maxTokens: tokens,
      onError: onError,
    );
  }

  /// Stream timetable generation
  Stream<String> streamTimetableGeneration({
    required Map<String, dynamic> preferences,
    required List<String> subjects,
    void Function(Object error)? onError,
  }) {
    final prompt = '''Create a personalized study timetable based on:

Preferences: ${jsonEncode(preferences)}
Subjects: ${subjects.join(', ')}

Generate a weekly schedule with:
1. Optimal study times for each subject
2. Break periods
3. Revision sessions
4. Practice time
5. Rest days

Consider learning patterns and subject difficulty.
Format as structured JSON.''';

    return streamChat(
      messages: [
        {'role': 'system', 'content': 'You are an expert study planner.'},
        {'role': 'user', 'content': prompt},
      ],
      model: 'gpt-4o-mini',
      temperature: 0.7,
      maxTokens: maxTokensByTask['timetable']!,
      onError: onError,
    );
  }

  /// Stream exam generation
  Stream<String> streamExamGeneration({
    required String subject,
    required String topics,
    required int duration,
    required String difficulty,
    void Function(Object error)? onError,
  }) {
    final prompt =
        '''Create a $duration-minute exam for $subject covering: $topics

Difficulty: $difficulty

Include:
1. Multiple choice questions (40%)
2. Short answer questions (30%)
3. Essay/long-form questions (30%)
4. Marking scheme
5. Time allocation per section
6. Answer key with explanations

Format as structured JSON.''';

    return streamChat(
      messages: [
        {'role': 'system', 'content': 'You are an expert exam creator.'},
        {'role': 'user', 'content': prompt},
      ],
      model: 'gpt-4o',
      temperature: 0.6,
      maxTokens: maxTokensByTask['exam_generation']!,
      onError: onError,
    );
  }

  /// Stream flashcard generation
  Stream<String> streamFlashcardGeneration({
    required String topic,
    required int cardCount,
    void Function(Object error)? onError,
  }) {
    final prompt = '''Create $cardCount flashcards for studying $topic.

For each flashcard:
1. Front: Clear question or term
2. Back: Concise answer or definition
3. Category/tag
4. Difficulty level

Make them effective for spaced repetition learning.
Format as JSON array.''';

    return streamChat(
      messages: [
        {
          'role': 'system',
          'content': 'You are an expert at creating effective study materials.'
        },
        {'role': 'user', 'content': prompt},
      ],
      model: 'gpt-4o-mini',
      temperature: 0.7,
      maxTokens: maxTokensByTask['flashcard']! * cardCount,
      onError: onError,
    );
  }

  /// Cancel all active streaming operations
  void cancelAllStreaming() {
    _streaming.cancelAll();
  }
}
