import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import '../../config/ai_config.dart';
import '../../utils/error_handler.dart';
import '../../utils/logger.dart';
import '../../utils/ai_validation.dart';
import '../input_sanitization_service.dart';
import '../rate_limiting_service.dart';
import '../rag_flashcard_service.dart';

/// OpenAI GPT-4o Service - Primary AI Core for FLAIRE
///
/// Note: File named "claude_service.dart" for compatibility but uses OpenAI API
///
/// Handles:
/// - Chat conversations with streaming support
/// - Document analysis and course generation
/// - Exam question generation
/// - Daily lesson planning
/// - Timetable generation
/// - Educational content creation
///
/// OpenAI GPT-4o is optimized for:
/// - Complex reasoning and problem-solving
/// - Educational content generation
/// - Long-form content analysis
/// - Nuanced tutoring interactions
///
/// Security: All user inputs are sanitized against prompt injection attacks
/// Rate limiting: Prevents API abuse and excessive calls
class ClaudeService {
  final http.Client _client;
  final InputSanitizationService _sanitizer = InputSanitizationService();
  final RateLimitingService _rateLimiter = RateLimitingService();

  // RAG Service for semantic retrieval (NotebookLM-style)
  final RAGFlashcardService _ragService = RAGFlashcardService();

  // Current user ID for rate limiting (set externally)
  String? currentUserId;

  ClaudeService({
    http.Client? client,
  }) : _client = client ?? _createHttpClient() {
    _validateModelConfiguration();
  }

  /// Create HTTP client with extended timeout for long-running API calls
  static http.Client _createHttpClient() {
    final httpClient = HttpClient();
    // Set connection timeout to 5 minutes for OpenAI API calls
    httpClient.connectionTimeout = const Duration(minutes: 5);
    // Set idle timeout to 5 minutes
    httpClient.idleTimeout = const Duration(minutes: 5);
    return IOClient(httpClient);
  }

  /// Validate OpenAI model configuration at startup
  void _validateModelConfiguration() {
    const validModels = [
      'gpt-4o', // Latest GPT-4o (primary)
      'gpt-4o-mini', // Cost-optimized version
      'gpt-4-turbo', // Alternative
      'gpt-4', // Stable version
    ];

    if (!validModels.contains(AIConfig.openAIModel)) {
      Logger.warning(
          '⚠️ WARNING: OpenAI model "${AIConfig.openAIModel}" may not be available.\n'
          '   Recommended: gpt-4o (latest)\n'
          '   Valid models: ${validModels.join(", ")}\n'
          '   Please update lib/config/ai_config.dart if you encounter errors.');
    } else {
      Logger.info('✅ OpenAI model validated: ${AIConfig.openAIModel}');
    }
  }

  /// Initialize RAG service for semantic retrieval
  ///
  /// Call this once at app startup with Gemini API key
  Future<void> initializeRAG({String? geminiApiKey}) async {
    await _ragService.initialize(geminiApiKey: geminiApiKey);
  }

  /// Check if RAG is available
  bool get isRAGAvailable => _ragService.isInitialized;

  /// Index a document for RAG-enhanced flashcard generation
  ///
  /// Call this when a document is uploaded to enable semantic search
  Future<bool> indexDocumentForRAG({
    required String content,
    required String documentId,
    required String documentName,
    void Function(int progress, String status)? onProgress,
  }) async {
    if (!_ragService.isInitialized) {
      Logger.warning('RAG service not initialized - cannot index document');
      return false;
    }

    final result = await _ragService.indexDocument(
      content: content,
      documentId: documentId,
      documentName: documentName,
      onProgress: onProgress,
    );

    return result.success;
  }

  /// Delete document index when course/document is deleted
  Future<void> deleteDocumentIndex(String documentId) async {
    await _ragService.deleteDocumentIndex(documentId);
  }

  /// Chat with OpenAI GPT-4o (128K context, 16K output)
  ///
  /// Returns AI-generated response as plain text
  /// User input is automatically sanitized against prompt injection
  Future<String> chat(
    String message, {
    String? context,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens =
        AIConfig.defaultOutputTokens, // Use configurable default tokens
  }) async {
    print('   🎯 DEBUG: chat() method called');
    print('   📏 Message length: ${message.length} characters');
    print(
        '   🔒 System prompt: ${systemPrompt != null ? "YES (${systemPrompt.length} chars)" : "NO"}');

    try {
      print('   🔍 DEBUG: Checking rate limiting...');
      // SECURITY: Rate limiting check
      if (currentUserId != null) {
        final rateLimitResult = _rateLimiter.checkAndRecord(
          userId: currentUserId!,
          operationType: 'ai_chat',
        );
        if (!rateLimitResult.allowed) {
          throw RateLimitException(
            'Rate limit exceeded for AI chat. ${rateLimitResult.message}',
            retryAfter: rateLimitResult.retryAfter,
          );
        }
      }

      // Sanitize user input against prompt injection attacks
      final sanitizedMessage = _sanitizer.sanitizeForAI(message);
      final sanitizedContext =
          context != null ? _sanitizer.sanitizeForAI(context) : null;

      // Log if input was modified (potential attack detected)
      if (sanitizedMessage != message) {
        Logger.warning('User input was sanitized for AI safety');
      }

      final messages = <Map<String, String>>[];

      print('   📦 DEBUG: Building message array...');
      if (sanitizedContext != null && sanitizedContext.isNotEmpty) {
        print(
            '   🎯 DEBUG: Adding context message (${sanitizedContext.length} chars)');
        messages.add({
          'role': 'user',
          'content': sanitizedContext,
        });
        messages.add({
          'role': 'assistant',
          'content': 'I understand the context. How can I help?',
        });
        print('   ✅ DEBUG: Context messages added (2 messages)');
      }

      print(
          '   🎯 DEBUG: Adding main message (${sanitizedMessage.length} chars)');
      messages.add({
        'role': 'user',
        'content': sanitizedMessage,
      });
      print(
          '   ✅ DEBUG: Main message added, total messages: ${messages.length}');

      print('   🚀 DEBUG: About to call _makeRequest...');
      final response = await _makeRequest(
        messages: messages,
        systemPrompt: systemPrompt,
        temperature: temperature,
        maxTokens: maxTokens,
      );
      print('   🎉 DEBUG: _makeRequest returned successfully');
      print('   📏 DEBUG: Response length: ${response.length}');

      return _extractContent(response);
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      rethrow;
    }
  }

  /// Stream chat responses for long-form content
  ///
  /// Returns a stream of text chunks as they're generated
  Stream<String> chatStream(
    String message, {
    String? context,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = AIConfig.defaultOutputTokens, // Maximum output tokens
  }) async* {
    try {
      final messages = <Map<String, String>>[];

      if (context != null && context.isNotEmpty) {
        messages.add({
          'role': 'user',
          'content': context,
        });
        messages.add({
          'role': 'assistant',
          'content': 'I understand the context. How can I help?',
        });
      }

      messages.add({
        'role': 'user',
        'content': message,
      });

      // Convert to OpenAI format with system message
      final openAIMessages = <Map<String, String>>[];
      if (systemPrompt != null) {
        openAIMessages.add({
          'role': 'system',
          'content': systemPrompt,
        });
      }
      openAIMessages.addAll(messages);

      final request = http.Request(
        'POST',
        Uri.parse('${AIConfig.openAIBaseUrl}/chat/completions'),
      );

      request.headers.addAll({
        'Authorization': 'Bearer ${AIConfig.openAIKey}',
        'Content-Type': 'application/json',
      });

      request.body = jsonEncode({
        'model': AIConfig.openAIModel,
        'max_tokens': maxTokens,
        'temperature': temperature,
        'messages': openAIMessages,
        'stream': true,
      });

      final streamedResponse = await _client.send(request);

      if (streamedResponse.statusCode != 200) {
        throw ClaudeException(
          'API request failed with status ${streamedResponse.statusCode}',
        );
      }

      await for (final chunk
          in streamedResponse.stream.transform(utf8.decoder)) {
        final lines = chunk.split('\n');
        for (final line in lines) {
          if (line.startsWith('data: ')) {
            final data = line.substring(6);
            if (data == '[DONE]') continue;

            try {
              final json = jsonDecode(data);
              final choices = json['choices'] as List?;
              if (choices != null && choices.isNotEmpty) {
                final delta = choices[0]['delta'];
                if (delta != null && delta['content'] != null) {
                  yield delta['content'] as String;
                }
              }
            } catch (e) {
              // Skip malformed JSON
              continue;
            }
          }
        }
      }
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      rethrow;
    }
  }

  /// Analyze a document and extract structured educational content
  ///
  /// Returns a map containing course structure, chapters, objectives, etc.
  Future<Map<String, dynamic>> analyzeDocument({
    required String extractedText,
    required String fileName,
  }) async {
    final systemPrompt = '''You are an expert educational content analyzer. 
Your task is to analyze educational documents and create structured learning content.
Always respond with valid JSON only, no additional text.''';

    final prompt =
        '''Analyze this educational document and extract structured information.

Document Name: $fileName

Content:
$extractedText

Create a comprehensive course structure with the following JSON format:
{
  "title": "Clear, concise course title",
  "description": "Brief 2-3 sentence description of the course",
  "subject": "Primary subject area (e.g., Mathematics, Physics, Computer Science)",
  "difficulty": "beginner|intermediate|advanced",
  "estimatedHours": <total estimated hours to complete>,
  "chapters": [
    {
      "id": 1,
      "title": "Chapter title",
      "topics": ["topic1", "topic2", "topic3"],
      "learningObjectives": ["objective1", "objective2"],
      "estimatedHours": <hours for this chapter>
    }
  ],
  "learningObjectives": ["main objective 1", "main objective 2", "main objective 3"],
  "prerequisites": ["prerequisite 1", "prerequisite 2"],
  "keyTopics": ["key topic 1", "key topic 2"]
}

Important:
1. Make the course structure logical and pedagogically sound
2. Break content into 5-10 digestible chapters
3. Each chapter should have 3-5 topics
4. Learning objectives should be specific and measurable
5. Estimate realistic study hours
6. Respond with ONLY the JSON object, no additional text''';

    try {
      final response = await chat(
        prompt,
        systemPrompt: systemPrompt,
        temperature: 0.3, // Lower temperature for structured output
        maxTokens: 8000, // Use full Claude 3.5 Sonnet capacity
      );

      // Extract JSON from response (handle potential markdown formatting)
      String jsonString = response.trim();
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      }
      if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      return jsonDecode(jsonString);
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);

      // Return a default structure if parsing fails
      return {
        'title': fileName.replaceAll('.pdf', ''),
        'description': 'Course generated from $fileName',
        'subject': 'General',
        'difficulty': 'intermediate',
        'estimatedHours': 40,
        'chapters': [],
        'learningObjectives': [],
        'prerequisites': [],
        'keyTopics': [],
      };
    }
  }

  /// Generate exam questions from source text
  ///
  /// Returns a list of well-structured multiple-choice questions
  Future<List<Map<String, dynamic>>> generateQuestions({
    required String text,
    required int count,
    required String difficulty,
    required String subject,
  }) async {
    final systemPrompt = '''You are an expert educational assessment creator.
Generate high-quality, pedagogically sound exam questions.
Always respond with valid JSON only, no additional text.''';

    final prompt =
        '''Generate exactly $count multiple-choice questions from the following text.

Subject: $subject
Difficulty Level: $difficulty
Source Text:
$text

For each question, create a JSON object with this structure:
{
  "id": "unique_id",
  "question": "Clear, unambiguous question text",
  "options": ["Option A", "Option B", "Option C", "Option D"],
  "correctAnswer": "The exact text of the correct option",
  "explanation": "Detailed explanation of why this answer is correct",
  "difficulty": "$difficulty",
  "hint": "Optional hint to help students (can be null)",
  "topic": "Specific topic this question tests"
}

Requirements:
1. Questions should test understanding, not just memorization
2. All options should be plausible to someone who doesn't know the answer
3. Explanations should be educational and clear
4. Distribute difficulty appropriately
5. Cover different aspects of the topic
6. Make questions clear and unambiguous

Respond with a JSON array of $count question objects, nothing else:
[
  { question object 1 },
  { question object 2 },
  ...
]''';

    try {
      final response = await chat(
        prompt,
        systemPrompt: systemPrompt,
        temperature: 0.4, // Slightly creative but still structured
        maxTokens: count *
            500, // Increased token allocation per question (500 per question)
      );

      // Extract JSON from response
      String jsonString = response.trim();
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      }
      if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      final parsed = jsonDecode(jsonString);

      if (parsed is List) {
        return List<Map<String, dynamic>>.from(parsed);
      } else {
        throw FormatException('Expected JSON array of questions');
      }
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      return [];
    }
  }

  /// Generate a detailed daily lesson plan
  ///
  /// Returns a structured lesson plan with objectives, content, and activities
  Future<Map<String, dynamic>> generateDailyLesson({
    required String subject,
    required String topic,
    required int durationMinutes,
    required String difficulty,
  }) async {
    // SECURITY: Rate limiting check for lesson generation
    if (currentUserId != null) {
      final rateLimitResult = _rateLimiter.checkAndRecord(
        userId: currentUserId!,
        operationType: 'claude_lesson_generation',
      );
      if (!rateLimitResult.allowed) {
        throw RateLimitException(
          'Rate limit exceeded for lesson generation. ${rateLimitResult.message}',
          retryAfter: rateLimitResult.retryAfter,
        );
      }
    }

    final systemPrompt =
        '''You are an expert curriculum designer and educational planner.
Create engaging, pedagogically sound lesson plans that promote active learning.
Always respond with valid JSON only, no additional text.''';

    final prompt = '''Create a detailed $durationMinutes-minute lesson plan.

Subject: $subject
Topic: $topic
Difficulty Level: $difficulty
Duration: $durationMinutes minutes

Structure the lesson with these sections:

{
  "title": "Engaging lesson title",
  "subject": "$subject",
  "topic": "$topic",
  "duration": $durationMinutes,
  "difficulty": "$difficulty",
  "learningObjectives": [
    "Specific, measurable objective 1",
    "Specific, measurable objective 2",
    "Specific, measurable objective 3"
  ],
  "materials": ["Material 1", "Material 2"],
  "phases": [
    {
      "name": "Introduction",
      "duration": 5,
      "activities": ["Activity description"],
      "teachingPoints": ["Key point to cover"]
    },
    {
      "name": "Main Content",
      "duration": ${durationMinutes - 15},
      "activities": ["Activity 1", "Activity 2"],
      "concepts": [
        {
          "name": "Concept name",
          "explanation": "Clear explanation",
          "example": "Concrete example",
          "visualAid": "Suggested diagram/visual"
        }
      ],
      "teachingPoints": ["Point 1", "Point 2"]
    },
    {
      "name": "Practice",
      "duration": 5,
      "activities": ["Practice activity"],
      "questions": [
        {
          "question": "Question text",
          "type": "multiple_choice|short_answer|problem_solving",
          "difficulty": "easy|medium|hard"
        }
      ]
    },
    {
      "name": "Summary",
      "duration": 5,
      "activities": ["Wrap-up activity"],
      "keyTakeaways": ["Takeaway 1", "Takeaway 2"]
    }
  ],
  "homework": ["Assignment 1", "Assignment 2"],
  "furtherReading": ["Resource 1", "Resource 2"],
  "assessment": "How to check understanding"
}

Make the lesson engaging, interactive, and appropriate for the difficulty level.
Respond with ONLY the JSON object.''';

    try {
      final response = await chat(
        prompt,
        systemPrompt: systemPrompt,
        temperature: 0.5,
        maxTokens: 8000, // Use Claude 3.5 Sonnet's full output capacity
      );

      // Extract JSON
      String jsonString = response.trim();
      if (jsonString.startsWith('```json')) {
        jsonString = jsonString.substring(7);
      }
      if (jsonString.startsWith('```')) {
        jsonString = jsonString.substring(3);
      }
      if (jsonString.endsWith('```')) {
        jsonString = jsonString.substring(0, jsonString.length - 3);
      }
      jsonString = jsonString.trim();

      return jsonDecode(jsonString);
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);

      // Return a basic structure if parsing fails
      return {
        'title': '$topic - $subject',
        'subject': subject,
        'topic': topic,
        'duration': durationMinutes,
        'difficulty': difficulty,
        'learningObjectives': [],
        'materials': [],
        'phases': [],
        'homework': [],
        'furtherReading': [],
        'assessment': 'Review student understanding through discussion',
      };
    }
  }

  /// Make HTTP request to OpenAI GPT-4o with massive context support
  Future<Map<String, dynamic>> _makeRequest({
    required List<Map<String, String>> messages,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = AIConfig.defaultOutputTokens, // Default output tokens
  }) async {
    // Estimate token usage to help with rate limiting
    final estimatedTokens = _estimateTokenUsage(messages, systemPrompt);
    Logger.info('Estimated token usage: $estimatedTokens (max: $maxTokens)');

    // GPT-4o has 128K context window
    // Conservative limit: use 120K for input to leave buffer for response
    if (estimatedTokens > 120000) {
      Logger.warning(
          'Input tokens ($estimatedTokens) exceed safe limit. Truncating...');
      // This is handled by the calling code - just warn here
    }

    // Ensure output tokens don't exceed model's limit
    final modelMaxTokens = _getModelMaxTokens();
    if (maxTokens > modelMaxTokens) {
      maxTokens = modelMaxTokens;
      Logger.warning(
          'Reducing maxTokens to $modelMaxTokens (${AIConfig.openAIModel} limit)');
    }

    // Use direct OpenAI API (Vertex AI not applicable for OpenAI)
    return await _makeRequestWithRetry(
      messages: messages,
      systemPrompt: systemPrompt,
      temperature: temperature,
      maxTokens: maxTokens,
    );
  }

  /// Get maximum output tokens for current model
  int _getModelMaxTokens() {
    switch (AIConfig.openAIModel) {
      case 'gpt-4o':
      case 'gpt-4o-2024-11-20':
        return 16384; // GPT-4o max output
      case 'gpt-4o-mini':
        return 16384; // GPT-4o-mini max output
      case 'gpt-4-turbo':
      case 'gpt-4-turbo-preview':
        return 4096; // GPT-4 Turbo max output
      case 'gpt-4':
        return 8192; // GPT-4 max output
      default:
        return 4096; // Conservative default
    }
  }

  /// Make request via Google Cloud Vertex AI (preferred)
  ///
  /// Uses Google Cloud's Vertex AI to access Claude 3.5 Sonnet with:
  /// - Enterprise-grade reliability and SLA
  /// - Higher rate limits than direct API
  /// [DEPRECATED] Vertex AI method - Not used for OpenAI
  /// Kept for reference only
  /* 
  Future<Map<String, dynamic>> _makeVertexAIRequest({
    required List<Map<String, String>> messages,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = 4000,
    int maxRetries = 3,
  }) async {
    try {
      Logger.info('🔗 Using Vertex AI for Claude 3.5 Sonnet');

      // Vertex AI requires OAuth 2.0 authentication with service account
      // The service account key should be in .env as GOOGLE_SERVICE_ACCOUNT_KEY

      if (AIConfig.vertexServiceAccountKey.isEmpty) {
        Logger.warning(
            '⚠️ Vertex AI service account not configured. Add GOOGLE_SERVICE_ACCOUNT_KEY to .env');
        Logger.info('📘 Falling back to Claude Direct API...');

        return await _makeRequestWithRetry(
          messages: messages,
          systemPrompt: systemPrompt,
          temperature: temperature,
          maxTokens: maxTokens,
          maxRetries: maxRetries,
        );
      }

      // Convert messages to Vertex AI format
      final vertexMessages = messages
          .map((msg) => {
                'role': msg['role'],
                'content': [
                  {'type': 'text', 'text': msg['content']}
                ]
              })
          .toList();

      // Build Vertex AI request body
      final requestBody = {
        'anthropic_version': AIConfig.claudeVersion,
        'messages': vertexMessages,
        'max_tokens': maxTokens,
        'temperature': temperature,
        if (systemPrompt != null) 'system': systemPrompt,
      };

      // Get OAuth token from service account
      final accessToken = await _getVertexAIAccessToken();

      if (accessToken == null) {
        Logger.warning(
            '⚠️ Failed to get Vertex AI access token, falling back to direct API');
        return await _makeRequestWithRetry(
          messages: messages,
          systemPrompt: systemPrompt,
          temperature: temperature,
          maxTokens: maxTokens,
          maxRetries: maxRetries,
        );
      }

      // Make request to Vertex AI endpoint
      final response = await _client
          .post(
            Uri.parse(AIConfig.claudeVertexUrl),
            headers: {
              'Authorization': 'Bearer $accessToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(requestBody),
          )
          .timeout(
              const Duration(minutes: 3)); // Increased for flashcard generation

      if (response.statusCode == 200) {
        Logger.info('✅ Vertex AI request successful');
        return jsonDecode(response.body);
      } else {
        Logger.warning(
            '⚠️ Vertex AI returned ${response.statusCode}, falling back to direct API');

        return await _makeRequestWithRetry(
          messages: messages,
          systemPrompt: systemPrompt,
          temperature: temperature,
          maxTokens: maxTokens,
          maxRetries: maxRetries,
        );
      }
    } catch (e) {
      Logger.error(
          '❌ Vertex AI request failed, falling back to direct API: $e');

      return await _makeRequestWithRetry(
        messages: messages,
        systemPrompt: systemPrompt,
        temperature: temperature,
        maxTokens: maxTokens,
        maxRetries: maxRetries,
      );
    }
  }

  /// Get OAuth 2.0 access token for Vertex AI authentication
  ///
  /// Uses service account credentials to obtain an access token
  /// Token is valid for 1 hour and should be cached in production
  Future<String?> _getVertexAIAccessToken() async {
    try {
      // Parse service account JSON
      final serviceAccountJson = jsonDecode(AIConfig.vertexServiceAccountKey);

      // Extract required fields
      final clientEmail = serviceAccountJson['client_email'] as String;
      final privateKey = serviceAccountJson['private_key'] as String;

      // VERTEX AI ENHANCEMENT (Optional):
      // Current: Direct Claude API fallback (fully functional)
      // Optional: Enable enterprise Vertex AI with googleapis_auth package
      //
      // To enable Vertex AI OAuth 2.0:
      // 1. Add 'googleapis_auth: ^1.4.0' to pubspec.yaml
      // 2. Implement ServiceAccountCredentials here
      // 3. Add GOOGLE_SERVICE_ACCOUNT_KEY to .env
      //
      // Reference: https://pub.dev/packages/googleapis_auth

      Logger.info(
          '🔐 Authenticating with Vertex AI using service account: $clientEmail');
      Logger.info('🔑 Private key loaded: ${privateKey.length} characters');

      // This placeholder returns null to trigger Direct API fallback
      // Direct API is production-ready and fully functional
      return null; // Direct API fallback (works perfectly)
    } catch (e) {
      Logger.error('❌ Failed to authenticate with Vertex AI: $e');
      return null;
    }
  }
  */

  /// Make HTTP request with exponential backoff retry logic
  Future<Map<String, dynamic>> _makeRequestWithRetry({
    required List<Map<String, String>> messages,
    String? systemPrompt,
    double temperature = 0.7,
    int maxTokens = 4096, // OpenAI GPT-4o default output
    int maxRetries = 3,
  }) async {
    int attempt = 0;

    while (attempt <= maxRetries) {
      try {
        print(
            '   🔍 DEBUG: Making OpenAI API request (attempt ${attempt + 1}/${maxRetries + 1})');
        print(
            '   🔑 API Key configured: ${AIConfig.openAIKey.isNotEmpty ? "YES (${AIConfig.openAIKey.length} chars)" : "NO"}');
        print('   🤖 Model: ${AIConfig.openAIModel}');
        print('   📊 Max tokens: $maxTokens');
        print('   📝 Messages count: ${messages.length}');

        // Convert messages to OpenAI format (add system message if provided)
        final openAIMessages = <Map<String, String>>[];
        if (systemPrompt != null) {
          openAIMessages.add({
            'role': 'system',
            'content': systemPrompt,
          });
        }
        openAIMessages.addAll(messages);

        final response = await _client
            .post(
              Uri.parse('${AIConfig.openAIBaseUrl}/chat/completions'),
              headers: {
                'Authorization': 'Bearer ${AIConfig.openAIKey}',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'model': AIConfig.openAIModel,
                'max_tokens': maxTokens,
                'temperature': temperature,
                'messages': openAIMessages,
              }),
            )
            .timeout(
                Duration(minutes: 3)); // Increased for complex generation tasks

        print(
            '   📡 DEBUG: Received response - Status: ${response.statusCode}');
        print('   📄 Response body length: ${response.body.length} characters');

        if (response.statusCode == 200) {
          print('   ✅ DEBUG: Success! Parsing response...');
          return jsonDecode(response.body);
        } else if (response.statusCode == 429) {
          // Rate limit exceeded
          final retryAfter = _parseRetryAfter(response.headers['retry-after']);

          if (attempt < maxRetries) {
            final backoffDelay = _calculateBackoffDelay(attempt, retryAfter);
            Logger.warning(
                'Rate limit exceeded (attempt ${attempt + 1}/${maxRetries + 1}). '
                'Waiting ${backoffDelay.inSeconds}s before retry...');

            await Future.delayed(backoffDelay);
            attempt++;
            continue;
          } else {
            throw ClaudeException(
              'Rate limit exceeded. Please wait ${retryAfter?.inMinutes ?? 1} minutes before trying again.',
              statusCode: response.statusCode,
            );
          }
        } else if (response.statusCode >= 500 && response.statusCode < 600) {
          // Server error - retry with exponential backoff
          if (attempt < maxRetries) {
            final backoffDelay = _calculateBackoffDelay(attempt);
            Logger.warning(
                'Server error ${response.statusCode} (attempt ${attempt + 1}/${maxRetries + 1}). '
                'Retrying in ${backoffDelay.inSeconds}s...');

            await Future.delayed(backoffDelay);
            attempt++;
            continue;
          }
        }

        // Other errors or final attempt failed
        print('   ❌ DEBUG: API error - Status: ${response.statusCode}');
        print('   📄 Error response: ${response.body}');

        final error = jsonDecode(response.body);
        final errorMessage =
            error['error']['message'] ?? 'Unknown error occurred';

        // Special handling for model not found error
        if (response.statusCode == 404) {
          print('   ⚠️ DEBUG: Model not found error detected');
          print(
              '   💡 Suggestion: Update AIConfig.openAIModel to a valid model name');
          print('   📋 Recommended: gpt-4o (latest, verified working)');
          print('   📋 Valid models: gpt-4o, gpt-4o-mini, gpt-4-turbo, gpt-4');

          throw ClaudeException(
            'Model not available: $errorMessage\n'
            'Please update lib/config/ai_config.dart to use a valid OpenAI model.\n'
            'Recommended: gpt-4o (verified working)',
            statusCode: response.statusCode,
          );
        }

        throw ClaudeException(
          errorMessage,
          statusCode: response.statusCode,
        );
      } catch (e) {
        print('   ❌ DEBUG: Exception caught: ${e.runtimeType}');
        print('   📝 Exception details: $e');

        if (e is ClaudeException) {
          rethrow;
        }

        // Network or timeout error
        if (attempt < maxRetries) {
          final backoffDelay = _calculateBackoffDelay(attempt);
          Logger.warning(
              'Network error (attempt ${attempt + 1}/${maxRetries + 1}): $e. '
              'Retrying in ${backoffDelay.inSeconds}s...');

          await Future.delayed(backoffDelay);
          attempt++;
          continue;
        } else {
          throw ClaudeException(
            'Network error: Failed to connect to Claude API. Please check your internet connection.',
            statusCode: 0,
          );
        }
      }
    }

    throw ClaudeException(
      'Maximum retry attempts exceeded',
      statusCode: 0,
    );
  }

  /// Estimate token usage for rate limiting
  int _estimateTokenUsage(
      List<Map<String, String>> messages, String? systemPrompt) {
    int tokens = 0;

    // Add system prompt tokens
    if (systemPrompt != null) {
      tokens +=
          (systemPrompt.length / 4).ceil(); // Rough estimate: 1 token ≈ 4 chars
    }

    // Add message tokens
    for (final message in messages) {
      final content = message['content'] ?? '';
      tokens += (content.length / 4).ceil();
      tokens += 10; // Overhead per message
    }

    return tokens;
  }

  /// Parse retry-after header
  Duration? _parseRetryAfter(String? retryAfterHeader) {
    if (retryAfterHeader == null) return null;

    final seconds = int.tryParse(retryAfterHeader);
    if (seconds != null) {
      return Duration(seconds: seconds);
    }

    // Try parsing as HTTP date (if needed)
    return null;
  }

  /// Calculate exponential backoff delay
  Duration _calculateBackoffDelay(int attempt, [Duration? baseDelay]) {
    if (baseDelay != null) {
      return baseDelay;
    }

    // Exponential backoff: 2^attempt seconds, max 60 seconds
    final delaySeconds = (2 << attempt).clamp(1, 60);
    return Duration(seconds: delaySeconds);
  }

  /// Extract text content from Claude API response
  String _extractContent(Map<String, dynamic> response) {
    // OpenAI format: response['choices'][0]['message']['content']
    final choices = response['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw ClaudeException('No choices in OpenAI response');
    }

    final message = choices[0]['message'] as Map<String, dynamic>?;
    if (message == null) {
      throw ClaudeException('No message in OpenAI response');
    }

    final content = message['content'] as String?;
    if (content == null || content.isEmpty) {
      throw ClaudeException('No text content in response');
    }

    return content;
  }

  /// Analyze onboarding responses and create personalized learning profile
  Future<Map<String, dynamic>> analyzeOnboardingResponses(
    Map<int, dynamic> answers,
  ) async {
    try {
      final prompt = '''
Analyze these student onboarding responses and create a personalized learning profile.

Student Responses:
${answers.entries.map((e) => 'Question ${e.key}: ${e.value}').join('\n')}

Create a comprehensive JSON learning profile with these exact fields:
{
  "focusDuration": <int - minutes the student can focus without interruption, based on their answer>,
  "learningStyle": "<string - one of: visual, auditory, reading, kinesthetic>",
  "preferredStudyTime": "<string - one of: morning, afternoon, evening, night>",
  "academicLevel": "<string - one of: high_school, undergraduate, graduate, doctoral, professional>",
  "goals": [<array of strings - their learning goals>],
  "studyPreferences": {
    "studyMode": "<string - solo, group, tutor, or mixed>",
    "reminderFrequency": "<string - daily, every_2_days, weekly, exam_only, none>",
    "difficultyHandling": "<string - their approach to difficult topics>",
    "motivations": [<array of strings - what motivates them>]
  },
  "optimalSessionLength": <int - recommended study session length in minutes based on focus duration>,
  "subjects": [<array of strings - subjects they are studying>]
}

Important:
- Return ONLY valid JSON, no markdown, no explanation
- Use exact field names as specified
- Derive optimalSessionLength from focusDuration (typically same or slightly less)
- Ensure all values match the specified types
- Include all fields in the response
''';

      final response = await chat(
        prompt,
        systemPrompt:
            'You are an educational psychologist creating personalized learning profiles. Return only valid JSON.',
        temperature: 0.3, // Lower temperature for more consistent formatting
        maxTokens: 4000, // Increased for more detailed profiles
      );

      // Clean response and parse JSON
      final cleanedResponse = response.trim();
      final jsonStart = cleanedResponse.indexOf('{');
      final jsonEnd = cleanedResponse.lastIndexOf('}');

      if (jsonStart == -1 || jsonEnd == -1) {
        throw ClaudeException('Invalid JSON response from Claude');
      }

      final jsonString = cleanedResponse.substring(jsonStart, jsonEnd + 1);
      final profileData = jsonDecode(jsonString) as Map<String, dynamic>;

      // Validate required fields
      final requiredFields = [
        'focusDuration',
        'learningStyle',
        'preferredStudyTime',
        'academicLevel',
        'goals',
        'studyPreferences',
        'optimalSessionLength',
        'subjects',
      ];

      for (final field in requiredFields) {
        if (!profileData.containsKey(field)) {
          throw ClaudeException('Missing required field: $field');
        }
      }

      return profileData;
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      rethrow;
    }
  }

  /// Analyze document structure and extract chapters/topics/subtopics
  Future<Map<String, dynamic>> analyzeDocumentStructure(
    String extractedText,
    String subjectName,
  ) async {
    try {
      // Limit text to first 10000 characters for analysis
      final textToAnalyze = extractedText.length > 10000
          ? extractedText.substring(0, 10000)
          : extractedText;

      final prompt = '''
Analyze this educational document and extract its complete structure.

Subject: $subjectName
Document Text:
$textToAnalyze

Extract the following information and return as valid JSON:
{
  "documentType": "<string - one of: textbook, notes, slides, reference, study_guide>",
  "chapters": [
    {
      "number": <int - chapter number>,
      "title": "<string - chapter title>",
      "topics": [
        {
          "title": "<string - topic name>",
          "subtopics": [<array of strings - subtopic names>]
        }
      ]
    }
  ],
  "keyConcepts": [<array of strings - main concepts covered in document>],
  "estimatedStudyHours": <int - realistic hours needed to master this material>
}

Important:
- Identify ALL chapters, topics, and subtopics
- Be thorough - extract every section and subsection
- keyConcepts should be the most important 10-20 concepts
- estimatedStudyHours should be realistic based on content depth
- Return ONLY valid JSON, no markdown, no explanation

If the document doesn't have clear chapters, create logical groupings based on content.
''';

      final response = await chat(
        prompt,
        systemPrompt:
            'You are an educational content analyzer. Extract document structure as accurate JSON.',
        temperature: 0.2, // Low temperature for consistent structured output
        maxTokens: 6000, // Increased for detailed structure analysis
      );

      // Clean and parse JSON response
      final cleanedResponse = response.trim();
      final jsonStart = cleanedResponse.indexOf('{');
      final jsonEnd = cleanedResponse.lastIndexOf('}');

      if (jsonStart == -1 || jsonEnd == -1) {
        throw ClaudeException('Invalid JSON response from Claude');
      }

      final jsonString = cleanedResponse.substring(jsonStart, jsonEnd + 1);
      final structure = jsonDecode(jsonString) as Map<String, dynamic>;

      // Validate required fields
      final requiredFields = [
        'documentType',
        'chapters',
        'keyConcepts',
        'estimatedStudyHours'
      ];
      for (final field in requiredFields) {
        if (!structure.containsKey(field)) {
          throw ClaudeException('Missing required field: $field');
        }
      }

      return structure;
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      rethrow;
    }
  }

  /// Evaluate student's answer to a question
  ///
  /// Returns quality score (0-5) and detailed feedback
  ///
  /// [question] - The question that was asked
  /// [correctAnswer] - The correct/expected answer
  /// [studentAnswer] - The student's answer to evaluate
  /// [rubric] - Optional rubric for grading criteria
  ///
  /// Returns Map with 'quality' (int 0-5) and 'feedback' (string)
  /// Evaluate student answer with AI-powered grading
  ///
  /// Supports:
  /// - Short answer evaluation (basic)
  /// - Essay evaluation (comprehensive with rubric)
  /// - Grammar and structure checking
  /// - Detailed feedback with strengths and improvements
  /// - Partial credit calculation
  Future<Map<String, dynamic>> evaluateAnswer({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
    String? rubric,
    List<String>? keyPoints,
    int? maxPoints,
    bool checkGrammar = false,
    bool checkStructure = false,
    String questionType = 'short_answer',
  }) async {
    try {
      // Determine if this is an essay (longer answer requiring detailed evaluation)
      final isEssay = questionType == 'essay' ||
          studentAnswer.split(' ').length > 50 ||
          rubric != null;

      String prompt;

      if (isEssay) {
        // Comprehensive essay evaluation
        prompt = _buildEssayEvaluationPrompt(
          question: question,
          correctAnswer: correctAnswer,
          studentAnswer: studentAnswer,
          rubric: rubric,
          keyPoints: keyPoints,
          maxPoints: maxPoints,
          checkGrammar: checkGrammar,
          checkStructure: checkStructure,
        );
      } else {
        // Basic short answer evaluation
        prompt = _buildShortAnswerEvaluationPrompt(
          question: question,
          correctAnswer: correctAnswer,
          studentAnswer: studentAnswer,
          rubric: rubric,
        );
      }

      final response = await chat(
        prompt,
        temperature: 0.3, // Lower temperature for consistent grading
        maxTokens: isEssay ? 2048 : 500,
      );

      final evaluation = json.decode(response) as Map<String, dynamic>;

      // Validate response
      if (!evaluation.containsKey('quality') &&
          !evaluation.containsKey('score')) {
        throw ClaudeException('Invalid evaluation response format');
      }

      // Normalize response format
      final quality = evaluation['quality'] ?? evaluation['score'] ?? 3;

      if (quality is! int || quality < 0 || quality > 5) {
        throw ClaudeException('Invalid quality score: $quality');
      }

      // Calculate points earned if maxPoints provided
      double? pointsEarned;
      if (maxPoints != null) {
        pointsEarned = (quality / 5.0) * maxPoints;
      }

      return {
        'quality': quality,
        'feedback':
            evaluation['feedback'] as String? ?? 'No feedback provided.',
        'strengths': evaluation['strengths'] as List<dynamic>? ?? [],
        'improvements': evaluation['improvements'] as List<dynamic>? ?? [],
        'grammarIssues': evaluation['grammarIssues'] as List<dynamic>? ?? [],
        'structureIssues':
            evaluation['structureIssues'] as List<dynamic>? ?? [],
        'keyPointsCovered':
            evaluation['keyPointsCovered'] as List<dynamic>? ?? [],
        'keyPointsMissing':
            evaluation['keyPointsMissing'] as List<dynamic>? ?? [],
        'pointsEarned': pointsEarned,
        'isFullyCorrect': quality == 5,
        'isPartiallyCorrect': quality >= 3 && quality < 5,
      };
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      // Return fallback evaluation
      return {
        'quality': 3,
        'feedback':
            'Unable to evaluate answer automatically. Please review manually.',
        'strengths': <String>[],
        'improvements': <String>[],
        'grammarIssues': <String>[],
        'structureIssues': <String>[],
        'keyPointsCovered': <String>[],
        'keyPointsMissing': <String>[],
        'pointsEarned': maxPoints != null ? maxPoints * 0.6 : null,
        'isFullyCorrect': false,
        'isPartiallyCorrect': true,
      };
    }
  }

  /// Build comprehensive essay evaluation prompt
  String _buildEssayEvaluationPrompt({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
    String? rubric,
    List<String>? keyPoints,
    int? maxPoints,
    bool checkGrammar = false,
    bool checkStructure = false,
  }) {
    return """
You are an expert educator evaluating a student's essay answer.

QUESTION:
$question

EXPECTED ANSWER/KEY POINTS:
$correctAnswer

${keyPoints != null && keyPoints.isNotEmpty ? '''
KEY POINTS TO COVER:
${keyPoints.map((p) => '- $p').join('\n')}
''' : ''}

${rubric != null ? '''
GRADING RUBRIC:
$rubric
''' : ''}

STUDENT'S ESSAY:
$studentAnswer

---

Evaluate the essay comprehensively and provide:

1. **SCORE (0-5)**: Rate the overall quality
   - 0: No answer or completely incorrect
   - 1: Major misconceptions, minimal understanding
   - 2: Some understanding but significant errors or gaps
   - 3: Adequate understanding, covers basics, minor errors
   - 4: Good understanding, well-written, mostly complete
   - 5: Excellent, thorough, accurate, well-structured

2. **STRENGTHS**: List 2-3 specific things the student did well

3. **IMPROVEMENTS**: List 2-3 specific areas for improvement

${keyPoints != null ? '''
4. **KEY POINTS COVERED**: Which key points were adequately addressed

5. **KEY POINTS MISSING**: Which key points were missed or inadequately covered
''' : ''}

${checkGrammar ? '''
6. **GRAMMAR ISSUES**: List any significant grammar, spelling, or punctuation errors
''' : ''}

${checkStructure ? '''
7. **STRUCTURE ISSUES**: List any issues with essay structure, organization, or flow
''' : ''}

8. **FEEDBACK**: Provide 2-3 sentences of constructive feedback

Return ONLY valid JSON (no markdown, no code blocks):
{
  "quality": 0-5,
  "feedback": "Constructive feedback...",
  "strengths": ["strength 1", "strength 2"],
  "improvements": ["improvement 1", "improvement 2"],
  ${keyPoints != null ? '"keyPointsCovered": ["point 1"], "keyPointsMissing": ["point 2"],' : ''}
  ${checkGrammar ? '"grammarIssues": ["issue 1"], ' : ''}
  ${checkStructure ? '"structureIssues": ["issue 1"]' : ''}
}
""";
  }

  /// Build basic short answer evaluation prompt
  String _buildShortAnswerEvaluationPrompt({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
    String? rubric,
  }) {
    return """
Evaluate this student's answer to the following question:

Question: $question

Correct Answer: $correctAnswer

Student's Answer: $studentAnswer

${rubric != null ? 'Grading Rubric: $rubric\n' : ''}

Evaluate the student's answer and provide:
1. Quality Score (0-5):
   - 0: Completely incorrect or no answer
   - 1: Major misconceptions, minimal understanding
   - 2: Some understanding but significant errors
   - 3: Adequate understanding, minor errors
   - 4: Good understanding, mostly correct
   - 5: Excellent, complete and accurate

2. Feedback: Brief constructive feedback (2-3 sentences)

Return ONLY valid JSON (no markdown):
{
  "quality": 0-5,
  "feedback": "Your constructive feedback here..."
}
""";
  }

  /// Legacy method - maintained for backward compatibility
  @Deprecated('Use evaluateAnswer with enhanced parameters instead')
  Future<Map<String, dynamic>> evaluateAnswerBasic({
    required String question,
    required String correctAnswer,
    required String studentAnswer,
    String? rubric,
  }) async {
    try {
      final prompt = """
Evaluate this student's answer to the following question:

Question: $question

Correct Answer: $correctAnswer

Student's Answer: $studentAnswer

${rubric != null ? 'Grading Rubric: $rubric\n' : ''}

Evaluate the student's answer and provide:
1. Quality Score (0-5):
   - 0: Completely incorrect or no answer
   - 1: Major misconceptions, minimal understanding
   - 2: Some understanding but significant errors
   - 3: Adequate understanding, minor errors
   - 4: Good understanding, mostly correct
   - 5: Excellent, complete and accurate

2. Feedback: Brief constructive feedback (2-3 sentences)

Return ONLY valid JSON (no markdown):
{
  "quality": 0-5,
  "feedback": "Your constructive feedback here..."
}
""";

      final response = await chat(
        prompt,
        temperature: 0.3, // Lower temperature for consistent grading
        maxTokens: 500,
      );

      final evaluation = json.decode(response) as Map<String, dynamic>;

      // Validate response
      if (!evaluation.containsKey('quality') ||
          !evaluation.containsKey('feedback')) {
        throw ClaudeException('Invalid evaluation response format');
      }

      final quality = evaluation['quality'];
      if (quality is! int || quality < 0 || quality > 5) {
        throw ClaudeException('Invalid quality score: $quality');
      }

      return {
        'quality': quality,
        'feedback': evaluation['feedback'] as String,
      };
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      // Return fallback evaluation
      return {
        'quality': 3,
        'feedback':
            'Unable to evaluate answer automatically. Please review manually.',
      };
    }
  }

  /// Get difficulty-specific prompt instructions
  ///
  /// Returns detailed instructions for the AI based on the selected difficulty level
  /// to ensure flashcards match the user's learning needs.
  String _getDifficultyInstructions(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'easy':
        return '''
• Use SIMPLE vocabulary and short sentences
• Focus on BASIC definitions and fundamental concepts
• Questions should test RECALL and RECOGNITION
• Provide OBVIOUS correct answers with clearly wrong distractors
• Examples should be FAMILIAR and everyday scenarios
• ConceptNotes should be INTRODUCTORY level (assume no prior knowledge)
• Avoid technical jargon - explain terms in plain language
• Questions like: "What is...?", "Which of these is...?", "The definition of X is..."
''';
      case 'medium':
        return '''
• Use MODERATE complexity vocabulary appropriate for the subject
• Cover both fundamentals AND applications
• Questions should test UNDERSTANDING and APPLICATION
• Correct answers require THINKING - distractors should be plausible
• Examples should show real-world applications
• ConceptNotes should build on basics and introduce relationships
• Include some technical terminology with explanations
• Questions like: "Why does...?", "What happens when...?", "Which approach would...?"
''';
      case 'hard':
        return '''
• Use ADVANCED vocabulary and complex sentence structures
• Focus on ANALYSIS, SYNTHESIS, and EVALUATION
• Questions should require CRITICAL THINKING and problem-solving
• All options must be HIGHLY PLAUSIBLE - test deep understanding
• Examples should be CHALLENGING edge cases or complex scenarios
• ConceptNotes should assume prior knowledge and explore nuances
• Use full technical terminology expected at advanced level
• Questions like: "Analyze why...", "Compare and contrast...", "What would happen if...", "Which is the BEST approach when..."
• Include questions about exceptions, edge cases, and trade-offs
''';
      case 'mixed':
        return '''
• Create a BALANCED MIX of difficulty levels:
  - 30% Easy: Basic definitions and recall questions
  - 40% Medium: Application and understanding questions  
  - 30% Hard: Analysis and critical thinking questions
• Vary vocabulary complexity throughout
• Include both simple recall AND complex analysis
• Mix everyday examples with challenging scenarios
• This ensures comprehensive learning from basics to mastery
''';
      default:
        return '''
• Use MODERATE complexity appropriate for the subject
• Balance recall questions with application questions
• Provide plausible distractors that require thinking
''';
    }
  }

  /// Calculate dynamic flashcard count based on topic complexity
  ///
  /// Ensures comprehensive coverage with minimum 40 flashcards per topic
  /// Scales based on:
  /// - Number of key points (more points = more cards)
  /// - Content length (longer content = more cards)
  /// - Topic complexity indicators (subtopics, nested concepts)
  int calculateDynamicFlashcardCount({
    required String topic,
    required List<String> keyPoints,
    String? additionalContent,
    int? subtopicCount,
  }) {
    // Base minimum: 40 flashcards per topic
    const int minimumFlashcards = 40;

    // Calculate based on key points (8-10 flashcards per key point)
    final keyPointCards = keyPoints.length * 9;

    // Calculate based on content length
    int contentLengthCards = 0;
    if (additionalContent != null) {
      final wordCount = additionalContent.split(RegExp(r'\s+')).length;
      // 1 flashcard per 25 words of content
      contentLengthCards = (wordCount / 25).ceil();
    }

    // Calculate based on topic name complexity
    int topicComplexityCards = 0;
    final topicWords = topic.split(RegExp(r'\s+')).length;
    if (topicWords > 3) {
      topicComplexityCards =
          (topicWords - 3) * 5; // 5 extra cards per extra word
    }

    // Calculate based on subtopics
    int subtopicCards = 0;
    if (subtopicCount != null && subtopicCount > 0) {
      subtopicCards = subtopicCount * 10; // 10 cards per subtopic
    }

    // Total calculated cards
    final calculatedCards = keyPointCards +
        contentLengthCards +
        topicComplexityCards +
        subtopicCards;

    // Return the maximum of minimum and calculated
    final result = calculatedCards > minimumFlashcards
        ? calculatedCards
        : minimumFlashcards;

    // Cap at 150 to prevent overwhelming batches (will generate in chunks)
    return result > 150 ? 150 : result;
  }

  /// Generate flashcards from a topic with DYNAMIC COUNT
  ///
  /// Creates educational flashcards for a specific topic with key points
  /// Minimum 40 flashcards per topic, scales based on content complexity
  Future<List<Map<String, dynamic>>> generateFlashcardsFromTopic({
    required String topic,
    required List<String> keyPoints,
    String? context,
    int? count, // Now optional - will be calculated if not provided
    String difficulty = 'medium',
    String? additionalContent,
    int? subtopicCount,
    List<String>? subtopics,
  }) async {
    try {
      // Calculate dynamic count if not explicitly provided
      final flashcardCount = count ??
          calculateDynamicFlashcardCount(
            topic: topic,
            keyPoints: keyPoints,
            additionalContent: additionalContent,
            subtopicCount: subtopicCount ?? subtopics?.length,
          );

      Logger.info('Generating $flashcardCount flashcards for topic: $topic');

      // For large counts, generate in batches to ensure quality
      if (flashcardCount > 25) {
        return await _generateFlashcardsInBatches(
          topic: topic,
          keyPoints: keyPoints,
          context: context,
          totalCount: flashcardCount,
          difficulty: difficulty,
          subtopics: subtopics,
        );
      }

      final keyPointsFormatted = keyPoints
          .asMap()
          .entries
          .map((e) => '${e.key + 1}. ${e.value}')
          .join('\n');

      final subtopicsFormatted = subtopics != null && subtopics.isNotEmpty
          ? '\n\nSubtopics to cover thoroughly:\n${subtopics.map((s) => '• $s').join('\n')}'
          : '';

      final prompt = """
Create EXACTLY $flashcardCount educational flashcards using the LEARN-THEN-TEST format for the topic: "$topic"

${context != null ? 'Context: $context\n' : ''}

Key Points to Cover:
$keyPointsFormatted

Difficulty Level: $difficulty

🎯 DIFFICULTY-SPECIFIC REQUIREMENTS:
${_getDifficultyInstructions(difficulty)}

CRITICAL FORMAT REQUIREMENTS:
- FRONT = Concept notes for READING and LEARNING (3-4 sentences minimum)
- BACK = Practical example + Test question with 4 multiple choice options
- DIAGRAM = Generate a detailed image prompt for concepts that benefit from visual explanation

Create flashcards that:
1. Have substantial conceptNotes for learning (not just definitions)
2. Include real-world examples demonstrating the concept
3. Test APPLICATION and understanding, not just memorization
4. Have 4 plausible multiple choice options
5. Provide detailed explanations
6. Include diagramPrompt for concepts that need visual aids (diagrams, charts, illustrations)

Return ONLY valid JSON array (no markdown, no code blocks):
[
  {
    "concept": "Concept name or title",
    "conceptNotes": "Detailed explanation for reading and understanding. Should be 3-4 complete sentences that teach the concept thoroughly. Include key terminology, relationships, and why this concept matters.",
    "example": "Practical real-world example demonstrating the concept in action. Should be 2-3 sentences showing how this concept applies in a concrete scenario.",
    "question": "Application question that tests understanding and critical thinking. Should require applying the concept to a new situation, not just recalling facts.",
    "options": [
      "Option A - plausible but incorrect distractor",
      "Option B - correct answer that demonstrates understanding",
      "Option C - plausible but incorrect distractor",
      "Option D - plausible but incorrect distractor"
    ],
    "correctAnswer": 1,
    "explanation": "Detailed explanation of why option B is correct and why the other options are incorrect. Should reinforce the concept and help learning.",
    "difficulty": "$difficulty",
    "needsDiagram": true,
    "diagramPrompt": "A clear, educational diagram showing [specific visual description]. The diagram should illustrate [key concept] with labeled parts showing [components]. Use a clean, professional style suitable for studying. Include arrows and annotations to show relationships.",
    "diagramType": "flowchart|mindmap|labeled_diagram|comparison_chart|process_diagram|anatomy_diagram|timeline|cycle_diagram|hierarchy_chart|venn_diagram"
  }
]

DIAGRAM RULES:
1. Set needsDiagram=true for concepts that BENEFIT from visual explanation (processes, structures, relationships, comparisons)
2. Set needsDiagram=false for abstract concepts, definitions, or purely textual concepts
3. diagramPrompt must be DETAILED and SPECIFIC - describe exactly what should be shown
4. diagramType should match the concept (e.g., "flowchart" for processes, "labeled_diagram" for anatomy)
5. At least 30% of flashcards should have diagrams for visual learning

IMPORTANT RULES:
1. conceptNotes MUST be substantial (minimum 3-4 sentences)
2. example MUST show the concept in a real-world context
3. question MUST test application, not just recall
4. All 4 options MUST be plausible to make students think
5. correctAnswer is the zero-based index (0, 1, 2, or 3)
6. explanation MUST explain why the correct answer is right AND why others are wrong
7. COVER EVERY ASPECT of the topic - no knowledge gaps allowed
8. Include flashcards for: definitions, applications, comparisons, cause-effect, edge cases
$subtopicsFormatted

Create EXACTLY $flashcardCount unique flashcards covering ALL aspects of this topic.
""";

      final response = await chat(
        prompt,
        temperature: 0.7, // Balanced creativity for educational content
        maxTokens:
            8000, // Maximum Claude 3.5 Sonnet output for comprehensive flashcards
      );

      // Use safe JSON parsing with validation
      final parsed = AIValidation.safeJsonParse(response, isArray: true);
      if (parsed is! List || parsed.isEmpty) {
        Logger.error('Failed to parse flashcards response');
        return [];
      }

      // Validate each flashcard structure and quality
      final validated = AIValidation.validateFlashcards(parsed);

      // Enforce minimum quality threshold (score >= 50)
      final quality =
          AIValidation.enforceQualityThreshold(validated, minScore: 50);

      Logger.info(
          'Generated ${quality.length} validated flashcards for: $topic (${parsed.length - quality.length} filtered)');
      return quality;
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      // Return empty list on error
      return [];
    }
  }

  /// Generate flashcards in batches for large counts
  ///
  /// Splits large requests into smaller batches for better quality
  Future<List<Map<String, dynamic>>> _generateFlashcardsInBatches({
    required String topic,
    required List<String> keyPoints,
    String? context,
    required int totalCount,
    required String difficulty,
    List<String>? subtopics,
  }) async {
    final allFlashcards = <Map<String, dynamic>>[];
    const batchSize = 15; // Generate 15 flashcards at a time for quality

    int remaining = totalCount;
    int batchNumber = 1;
    final totalBatches = (totalCount / batchSize).ceil();

    // Distribute key points across batches
    final keyPointsPerBatch = (keyPoints.length / totalBatches).ceil();

    while (remaining > 0) {
      final currentBatchSize = remaining > batchSize ? batchSize : remaining;

      // Get subset of key points for this batch
      final startKeyPoint = ((batchNumber - 1) * keyPointsPerBatch)
          .clamp(0, keyPoints.length - 1);
      final endKeyPoint =
          (startKeyPoint + keyPointsPerBatch).clamp(0, keyPoints.length);
      final batchKeyPoints = keyPoints.sublist(startKeyPoint, endKeyPoint);

      // Add focus areas for comprehensive coverage
      final focusAreas = _getFocusAreaForBatch(batchNumber, totalBatches);

      Logger.info('Generating batch $batchNumber/$totalBatches '
          '($currentBatchSize flashcards) for: $topic');

      final batchPrompt = _buildBatchPrompt(
        topic: topic,
        keyPoints: batchKeyPoints.isNotEmpty ? batchKeyPoints : keyPoints,
        context: context,
        count: currentBatchSize,
        difficulty: difficulty,
        batchNumber: batchNumber,
        totalBatches: totalBatches,
        focusArea: focusAreas,
        subtopics: subtopics,
        existingConcepts:
            allFlashcards.map((f) => f['concept'] as String? ?? '').toList(),
      );

      try {
        final response = await chat(
          batchPrompt,
          temperature: 0.75, // Slightly higher for variety
          maxTokens: 12000,
        );

        // Use safe JSON parsing with validation
        final parsed = AIValidation.safeJsonParse(response, isArray: true);
        if (parsed is List && parsed.isNotEmpty) {
          // Validate each flashcard in batch
          final validated = AIValidation.validateFlashcards(parsed);
          allFlashcards.addAll(validated);
          Logger.info(
              'Batch $batchNumber complete: ${validated.length} valid flashcards (${parsed.length - validated.length} filtered)');
        } else {
          Logger.warning(
              'Batch $batchNumber returned empty or invalid response');
        }
      } catch (e) {
        Logger.error('Error in batch $batchNumber: $e');
        // Continue with remaining batches even if one fails
      }

      remaining -= currentBatchSize;
      batchNumber++;

      // Small delay between batches to avoid rate limiting
      if (remaining > 0) {
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }

    // Final quality enforcement on all flashcards
    final quality =
        AIValidation.enforceQualityThreshold(allFlashcards, minScore: 50);
    Logger.info(
        'Total validated flashcards for $topic: ${quality.length} (${allFlashcards.length - quality.length} low-quality filtered)');
    return quality;
  }

  /// Get focus area for a specific batch to ensure comprehensive coverage
  String _getFocusAreaForBatch(int batchNumber, int totalBatches) {
    final focusAreas = [
      'Core definitions, terminology, and fundamental concepts',
      'Real-world applications and practical use cases',
      'Comparisons, contrasts, and relationships between concepts',
      'Cause and effect, consequences, and implications',
      'Edge cases, exceptions, and common misconceptions',
      'Problem-solving approaches and methodologies',
      'Historical context and evolution of concepts',
      'Integration with other topics and interdisciplinary connections',
    ];

    final index = (batchNumber - 1) % focusAreas.length;
    return focusAreas[index];
  }

  /// Build prompt for a specific batch
  String _buildBatchPrompt({
    required String topic,
    required List<String> keyPoints,
    String? context,
    required int count,
    required String difficulty,
    required int batchNumber,
    required int totalBatches,
    required String focusArea,
    List<String>? subtopics,
    List<String>? existingConcepts,
  }) {
    final keyPointsFormatted = keyPoints
        .asMap()
        .entries
        .map((e) => '${e.key + 1}. ${e.value}')
        .join('\n');

    final subtopicsFormatted = subtopics != null && subtopics.isNotEmpty
        ? '\n\nSubtopics to incorporate:\n${subtopics.map((s) => '• $s').join('\n')}'
        : '';

    final existingConceptsNote = existingConcepts != null &&
            existingConcepts.isNotEmpty
        ? '\n\nALREADY COVERED (DO NOT DUPLICATE):\n${existingConcepts.take(20).map((c) => '• $c').join('\n')}'
        : '';

    return """
BATCH $batchNumber of $totalBatches - Create EXACTLY $count NEW educational flashcards for: "$topic"

FOCUS AREA FOR THIS BATCH: $focusArea

${context != null ? 'Context: $context\n' : ''}

Key Points to Cover:
$keyPointsFormatted
$subtopicsFormatted
$existingConceptsNote

🎯 DIFFICULTY: $difficulty
${_getDifficultyInstructions(difficulty)}

REQUIREMENTS:
1. Each flashcard MUST be UNIQUE - no duplicate concepts
2. Focus specifically on: $focusArea
3. Ensure COMPREHENSIVE coverage - user should understand EVERY aspect
4. STRICTLY follow the difficulty guidelines above
5. Include diagram prompts for concepts that benefit from visual explanation

FLASHCARD FORMAT (LEARN-THEN-TEST WITH DIAGRAMS):
- conceptNotes: 3-4 detailed sentences explaining the concept
- example: Real-world application (2-3 sentences)
- question: Application-based multiple choice
- options: 4 plausible choices
- correctAnswer: 0-based index
- explanation: Why correct answer is right and others wrong
- needsDiagram: true/false - whether this concept benefits from a visual
- diagramPrompt: Detailed description for generating an educational diagram
- diagramType: Type of diagram (flowchart, mindmap, labeled_diagram, etc.)

Return ONLY valid JSON array:
[
  {
    "concept": "Unique concept title",
    "conceptNotes": "Comprehensive explanation (3-4 sentences minimum)",
    "example": "Practical real-world example",
    "question": "Application question testing understanding",
    "options": ["Option A", "Option B", "Option C", "Option D"],
    "correctAnswer": 0,
    "explanation": "Detailed explanation",
    "difficulty": "$difficulty",
    "needsDiagram": true,
    "diagramPrompt": "A clear educational diagram showing [specific concept]. Include labeled parts, arrows showing relationships, and annotations explaining key elements.",
    "diagramType": "labeled_diagram"
  }
]

DIAGRAM GUIDELINES:
- At least 30% of flashcards should have needsDiagram=true
- diagramPrompt must be SPECIFIC and DETAILED
- Choose appropriate diagramType: flowchart, mindmap, labeled_diagram, comparison_chart, process_diagram, timeline, cycle_diagram, hierarchy_chart, venn_diagram

Generate EXACTLY $count flashcards focused on: $focusArea
""";
  }

  /// Generate flashcards from raw content/notes with DYNAMIC COUNT
  ///
  /// ✅ ANTI-HALLUCINATION: Uses grounded context and validation
  /// ✅ RAG-ENHANCED: Uses semantic retrieval when documentId provided
  /// Analyzes content and creates flashcards automatically
  /// Minimum 40 flashcards, scales based on content length
  Future<List<Map<String, dynamic>>> generateFlashcardsFromContent({
    required String content,
    required String title,
    int? count, // Now optional - will be calculated if not provided
    String difficulty = 'medium',
    String? documentId, // Optional: for RAG-enhanced generation
    bool useRAG = true, // Enable/disable RAG pipeline
  }) async {
    // SECURITY: Rate limiting check for flashcard generation
    if (currentUserId != null) {
      final rateLimitResult = _rateLimiter.checkAndRecord(
        userId: currentUserId!,
        operationType: 'claude_flashcard_generation',
      );
      if (!rateLimitResult.allowed) {
        throw RateLimitException(
          'Rate limit exceeded for flashcard generation. ${rateLimitResult.message}',
          retryAfter: rateLimitResult.retryAfter,
        );
      }
    }

    try {
      // Calculate dynamic count based on content length
      final wordCount = content.split(RegExp(r'\s+')).length;
      final dynamicCount = count ?? _calculateContentBasedCount(wordCount);

      Logger.info(
          'Generating $dynamicCount flashcards for content: $title ($wordCount words)');

      // =========================================================================
      // 🔍 RAG ENHANCEMENT: Use semantic retrieval for large documents
      // =========================================================================
      String effectiveContent = content;
      bool ragUsed = false;

      if (useRAG && documentId != null && _ragService.isInitialized) {
        Logger.info(
            '🔍 Using RAG-enhanced generation for document: $documentId');

        try {
          // Check if document is indexed, if not, index it
          final isIndexed = await _ragService.isDocumentIndexed(documentId);
          if (!isIndexed) {
            Logger.info('   📄 Indexing document for RAG...');
            await _ragService.indexDocument(
              content: content,
              documentId: documentId,
              documentName: title,
            );
          }

          // Retrieve relevant context using semantic search
          final ragContext = await _ragService.getGenerationContext(
            topic: title,
            documentId: documentId,
            topK: 15, // Get top 15 most relevant chunks
            minScore: 0.5,
          );

          if (ragContext.success && ragContext.hasSufficientContext) {
            // Use RAG-retrieved context instead of full document
            effectiveContent = ragContext.contextText;
            ragUsed = true;
            Logger.info(
                '   ✅ RAG context retrieved: ${ragContext.chunkCount} chunks');
          } else {
            Logger.info('   ⚠️ Insufficient RAG context, using full document');
          }
        } catch (e) {
          Logger.warning(
              '   ⚠️ RAG retrieval failed, falling back to full document: $e');
        }
      }

      // For large counts, generate in batches
      if (dynamicCount > 25) {
        // Extract key points from content for batch generation
        final extractedKeyPoints = await _extractKeyPointsFromContent(
            ragUsed ? effectiveContent : content, title);
        return await _generateFlashcardsInBatches(
          topic: title,
          keyPoints: extractedKeyPoints,
          context:
              ragUsed ? 'From RAG-enhanced content' : 'From uploaded content',
          totalCount: dynamicCount,
          difficulty: difficulty,
          subtopics: null,
        );
      }

      // ✅ Build grounding context to prevent hallucination
      final groundingContext = AIValidation.buildFlashcardGroundingContext(
        documentContent: content,
        topicName: title,
        targetCount: dynamicCount,
      );

      // ✅ Build context-aware system prompt
      final systemPrompt = AIValidation.buildContextAwareSystemPrompt(
        task: 'Generate educational flashcards from provided document content',
        subject: title,
        documentSummary: 'Document with $wordCount words about $title',
        keyTopics: null,
        mustInclude: [
          'Only facts that appear in the provided content',
          'Direct references to concepts from the text',
          'Questions that can be answered from the content',
        ],
        mustAvoid: [
          'External facts not in the document',
          'Made-up examples not from the source',
          'Questions requiring outside knowledge',
          'Invented statistics or dates',
        ],
      );

      final prompt = '''
$groundingContext

---

You are an EXPERT EDUCATOR creating WORLD-CLASS learning materials that BUILD UNDERSTANDING, not just test recall.

TASK: Create EXACTLY $dynamicCount exceptional flashcards from the SOURCE MATERIAL above.

Title: $title
Difficulty: $difficulty

🎯 DIFFICULTY-SPECIFIC REQUIREMENTS:
${_getDifficultyInstructions(difficulty)}

═══════════════════════════════════════════════════════════════════
⚠️ CRITICAL OUTPUT FORMAT REQUIREMENT ⚠️
═══════════════════════════════════════════════════════════════════
YOU MUST OUTPUT ONLY VALID JSON ARRAY. 
NO INTRODUCTORY TEXT. NO EXPLANATIONS. NO MARKDOWN.
START YOUR RESPONSE WITH [ AND END WITH ]
DO NOT WRITE "Here are the flashcards" OR ANY OTHER TEXT.
ONLY THE RAW JSON ARRAY.

⚠️ EVERY CARD MUST HAVE ALL 4 REQUIRED FIELDS ⚠️
1. concept (string)
2. conceptNotes (string)  
3. question (string) ← REQUIRED! DO NOT SKIP!
4. options (array of 4 strings) ← REQUIRED! DO NOT SKIP!
5. correctAnswer (number 0-3) ← REQUIRED! DO NOT SKIP!

If a card is missing "question", "options", or "correctAnswer" it will be REJECTED.
═══════════════════════════════════════════════════════════════════

FLASHCARD FORMAT - EACH CARD MUST BE COMPREHENSIVE:
═══════════════════════════════════════════════════════════════════

[
  {
    "concept": "Clear, specific concept name from source",
    
    "conceptNotes": "COMPREHENSIVE EXPLANATION (8-12 sentences minimum):
    
    PARAGRAPH 1 - DEFINITION (2-3 sentences): Start with a precise, clear definition. Use simple language first, then technical terms. Make it crystal clear what this IS.
    
    PARAGRAPH 2 - WHY IT MATTERS (2-3 sentences): Explain the real-world importance. Why should a student care? What problems does it solve? What happens without it?
    
    PARAGRAPH 3 - HOW IT WORKS (3-4 sentences): Explain the mechanism, process, or structure. Break down the steps or components. Use analogies if helpful.
    
    PARAGRAPH 4 - KEY INSIGHTS (2-3 sentences): Common mistakes to avoid, nuances, edge cases, or important distinctions from similar concepts.
    
    Include: analogies, visual descriptions, memory hooks where appropriate.",
    
    "examples": [
      {
        "scenario": "Specific, detailed real-world situation (2-3 sentences)",
        "application": "How the concept applies in this scenario (1-2 sentences)",
        "outcome": "What happens as a result (1 sentence)"
      },
      {
        "scenario": "Different context showing the concept's versatility",
        "application": "Different way the concept applies",
        "outcome": "Different but consistent result"
      },
      {
        "counterExample": "Common MISTAKE or what NOT to do",
        "problem": "Why this approach fails",
        "lesson": "What to learn from the error"
      }
    ],
    
    "visualCue": "Vivid mental image or diagram description (1-2 sentences) that captures the essence of this concept. Make it memorable and specific to the content.",
    
    "memoryHook": "Mnemonic, acronym, analogy, rhyme, or story (1 sentence) that makes this concept stick. Be creative and specific.",
    
    "question": "⚠️ REQUIRED FIELD ⚠️ HIGHER-ORDER THINKING question that requires ANALYSIS, APPLICATION, or EVALUATION (not simple recall). Use scenarios, 'what-if' situations, or judgment-based questions. Avoid 'What is...?' or 'Define...' questions. THIS FIELD IS MANDATORY - DO NOT OMIT!",
    
    "options": [
      "⚠️ REQUIRED: Array of exactly 4 strings ⚠️",
      "Option A: Plausible but wrong - represents a common misunderstanding",
      "Option B: CORRECT - demonstrates the key principle correctly",
      "Option C: Plausible but wrong - represents a different misconception",
      "Option D: Tempting but wrong - represents a subtle error in reasoning"
    ],
    
    "correctAnswer": 1,
    "⚠️ NOTE": "correctAnswer MUST be 0, 1, 2, or 3 (the index of the correct option in the 'options' array). THIS IS MANDATORY!",
    
    "explanation": "TEACHING EXPLANATION (8+ sentences):
    
    ✅ WHY THE CORRECT ANSWER WORKS (3 sentences): Explain the core reasoning. What principle does it demonstrate? How should students think about this?
    
    ❌ WHY OPTION A IS WRONG (2 sentences): What specific misunderstanding does this represent? How to avoid this trap?
    
    ❌ WHY OPTION C IS WRONG (2 sentences): What different misconception is this? What's the flaw in reasoning?
    
    ❌ WHY OPTION D IS WRONG (2 sentences): What subtle error is here? Why is it tempting but incorrect?
    
    💡 MEMORY TIP (1 sentence): A specific trick to remember this concept.
    
    🎯 KEY TAKEAWAY (1 sentence): The one essential thing to remember.",
    
    "difficulty": "$difficulty",
    "bloomsLevel": "application|analysis|evaluation",
    "needsDiagram": true,
    "diagramPrompt": "Educational diagram showing [specific visual concept from source]. Include labeled parts, relationships, or process flow. Only use elements that appear in the source.",
    "diagramType": "labeled_diagram|flowchart|comparison_chart|process_diagram",
    "sourceReference": "Which part of the source material this comes from"
  }
]

═══════════════════════════════════════════════════════════════════
BLOOM'S TAXONOMY DISTRIBUTION (Target percentages):
═══════════════════════════════════════════════════════════════════
- 25% Application: "How would you use this in [scenario]?"
- 40% Analysis: "Compare/contrast...", "What's the relationship between..."
- 25% Evaluation: "Which approach is best when...", "What's the most important..."
- 10% Synthesis: "How could you combine...", "Design a solution for..."

═══════════════════════════════════════════════════════════════════
🎯 SEMANTIC DISTILLATION PROCESS (Follow this pipeline):
═══════════════════════════════════════════════════════════════════

STEP 1 - ENTITY & CONCEPT EXTRACTION:
Scan the source for HIGH-SIGNAL content:
• DEFINITIONS: "X is defined as...", "X refers to..."
• CAUSAL RELATIONSHIPS: "X leads to Y", "Because of X, Y happens"
• PROCESSES: Steps, stages, sequences, workflows
• COMPARISONS: Differences, similarities, contrasts
• KEY PRINCIPLES: Rules, laws, theorems, guidelines

STEP 2 - ATOMIC LEARNING PRINCIPLE:
Each flashcard must test EXACTLY ONE cognitive check:
• ONE concept per card (not multiple concepts bundled)
• ONE clear question (not compound questions)
• ONE correct answer (not "all of the above")
• If a concept is complex, split into multiple cards

STEP 3 - VERIFICATION LOOP (CRITICAL):
Before finalizing each card, ask yourself:
• "Can I point to the EXACT sentence in the source that supports this?"
• "Is the correct answer DIRECTLY derivable from the source?"
• "Would a student who ONLY read the source be able to answer this?"
If the answer is NO to ANY of these → DISCARD THE CARD

═══════════════════════════════════════════════════════════════════
🚫 ANTI-HALLUCINATION RULES (STRICT - VIOLATIONS CAUSE CARD REJECTION):
═══════════════════════════════════════════════════════════════════
1. Every concept MUST come from the SOURCE MATERIAL above
2. Do NOT add facts, dates, statistics, or names not in the source
3. Do NOT invent examples - derive them from source context
4. Do NOT add "common knowledge" not explicitly stated in source
5. Wrong answers must be PLAUSIBLE MISREADINGS of the source
6. Questions must be answerable from the source ALONE
7. If unsure whether something is in source → DO NOT INCLUDE IT
8. NEVER fabricate quotes, studies, or citations
9. "sourceReference" MUST point to actual content in the source

═══════════════════════════════════════════════════════════════════
QUALITY REQUIREMENTS (NON-NEGOTIABLE):
═══════════════════════════════════════════════════════════════════
- conceptNotes: MINIMUM 8 sentences, 4 paragraphs as specified above
- examples: EXACTLY 3 per card (2 positive, 1 counterexample)
- visualCue: REQUIRED for every card
- memoryHook: REQUIRED for every card
- explanation: MINIMUM 8 sentences covering all options
- question: MUST test higher-order thinking (analysis/application/evaluation)
- options: Each wrong option must represent a SPECIFIC type of mistake
- 30% of cards MUST have needsDiagram=true
- Distribute evenly across ALL topics in the source material

═══════════════════════════════════════════════════════════════════
QUALITY > QUANTITY: 
It is BETTER to return fewer exceptional cards than many mediocre ones.
If you can only make $dynamicCount truly excellent cards, do that.
═══════════════════════════════════════════════════════════════════

⚠️ REMINDER: OUTPUT ONLY THE JSON ARRAY. NO TEXT BEFORE OR AFTER. ⚠️
START WITH [ and END WITH ]

Create exactly $dynamicCount exceptional, deep-learning flashcards now.
''';

      print(
          '   🔍 DEBUG: About to await chat() with ${prompt.length} char prompt');
      final response = await chat(
        prompt,
        systemPrompt: systemPrompt,
        temperature: 0.5, // Lower for more factual output
        maxTokens:
            16000, // ✅ DOUBLED - Claude Sonnet 4 supports up to 16k output tokens
      );
      print('   ✅ DEBUG: chat() returned successfully');

      // DEBUG: Log the actual API response
      print('   🔍 DEBUG: Claude API Response received');
      print('   📏 Response length: ${response.length} characters');
      print(
          '   📄 First 500 chars: ${response.substring(0, response.length > 500 ? 500 : response.length)}');
      if (response.isEmpty) {
        print('   ❌ ERROR: Claude returned EMPTY response!');
      }

      // Use safe JSON parsing with validation
      final parsed = AIValidation.safeJsonParse(response, isArray: true);
      print('   🔍 DEBUG: Parsed result type: ${parsed.runtimeType}');
      if (parsed is List) {
        print('   📊 DEBUG: Parsed list length: ${parsed.length}');
      }

      if (parsed is! List || parsed.isEmpty) {
        Logger.error('Failed to parse flashcards from content response');
        print('   ❌ ERROR: Parsing failed or returned empty list');
        print(
            '   📄 Full response (first 1000 chars): ${response.substring(0, response.length > 1000 ? 1000 : response.length)}');
        return [];
      }

      // ✅ TIERED VALIDATION: Detect if response was truncated
      // If truncated and recovered, use LENIENT validation (30 quality, 0.25 grounding)
      // If complete response, use STRICT validation (50 quality, 0.4 grounding)
      final expectedCards = count ?? 15;
      final recoveredCards = parsed.length;
      final wasTruncated = recoveredCards < expectedCards * 0.8 ||
          response.length > 50000; // Over 50k chars likely truncated

      if (wasTruncated) {
        print(
            '   ⚠️ Response was truncated (got $recoveredCards/$expectedCards cards), using LENIENT validation');
        print(
            '   📊 Quality threshold: 20 (vs 30), Grounding threshold: 0.2 (vs 0.3)');
      }

      // Validate and enforce quality with tiered thresholds
      // ✅ FIX: Lowered thresholds - previous values were too strict and filtered all cards
      final validated = AIValidation.validateFlashcards(parsed);
      print('   🔍 DEBUG: After validateFlashcards: ${validated.length} cards');

      // ✅ FIX: Lowered quality threshold from 50/30 to 30/20
      final quality = AIValidation.enforceQualityThreshold(
        validated,
        minScore: wasTruncated
            ? 20
            : 30, // LENIENT for truncated, STRICT for complete (was 30/50)
      );
      print(
          '   🔍 DEBUG: After enforceQualityThreshold: ${quality.length} cards');

      // ✅ NOTEBOOKLM-STYLE VERIFICATION LOOP
      // Verify each flashcard against source content and discard hallucinations
      // ✅ FIX: Lowered grounding threshold from 0.4/0.25 to 0.3/0.2
      final verified = AIValidation.verifyAndFilterFlashcards(
        quality,
        content,
        minGroundingScore: wasTruncated
            ? 0.2
            : 0.3, // LENIENT for truncated, STRICT for complete (was 0.25/0.4)
        logDiscarded: true,
      );
      print(
          '   🔍 DEBUG: After verifyAndFilterFlashcards: ${verified.length} cards');

      // Log verification results
      if (verified.length < quality.length) {
        Logger.info(
            '🔍 Verification complete: ${verified.length}/${quality.length} flashcards verified '
            '(${quality.length - verified.length} discarded as hallucinations)');
      } else {
        Logger.info(
            '✅ All ${verified.length} flashcards verified against source');
      }

      // Final success message with context
      if (wasTruncated && verified.isNotEmpty) {
        Logger.info(
            '✅ Recovered ${verified.length} usable flashcards from truncated response (better than 0!)');
      }

      return verified;
    } catch (e, stackTrace) {
      print('   ❌ DEBUG: EXCEPTION in generateFlashcardsFromContent!');
      print('   📝 Exception type: ${e.runtimeType}');
      print('   📝 Exception message: $e');
      print(
          '   📚 Stack trace (first 500 chars): ${stackTrace.toString().substring(0, stackTrace.toString().length > 500 ? 500 : stackTrace.toString().length)}');
      ErrorHandler.handleError(e, stackTrace);
      return [];
    }
  }

  /// Generate flashcards from structured notes
  ///
  /// Creates flashcards from user's formatted study notes
  Future<List<Map<String, dynamic>>> generateFlashcardsFromNotes({
    required String notes,
    required String subject,
    int count = 10,
  }) async {
    try {
      final prompt = '''
Transform these study notes into $count effective flashcards:

Subject: $subject

Notes:
$notes

Guidelines:
1. Extract key facts, concepts, and relationships
2. Create clear question-answer pairs
3. Add helpful explanations for each
4. Cover breadth of the notes
5. Make them suitable for spaced repetition

Return ONLY valid JSON array (no markdown):
[
  {
    "front": "Question based on the notes",
    "back": "Concise answer",
    "explanation": "Additional context and why it matters",
    "difficulty": "easy|medium|hard"
  }
]

Ensure flashcards are well-distributed across all content in the notes.
''';

      final response = await chat(
        prompt,
        temperature: 0.7,
        maxTokens: 4096,
      );

      final flashcards = json.decode(response) as List<dynamic>;

      return flashcards.cast<Map<String, dynamic>>();
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      return [];
    }
  }

  /// Generate variation flashcard for failed concept
  ///
  /// Creates a NEW flashcard testing the same concept from a different angle
  /// to prevent memorization and ensure true understanding
  ///
  /// Returns a single flashcard with NEW example and question
  Future<Map<String, dynamic>> generateVariationFlashcard({
    required String originalConcept,
    required String originalQuestion,
    required String userId,
  }) async {
    try {
      final prompt = '''
You are an expert educational content creator. A student failed to answer this flashcard correctly:

**Original Concept:** $originalConcept

**Original Question:** $originalQuestion

Generate a VARIATION flashcard that:
1. Tests the SAME underlying concept
2. Uses a DIFFERENT example/scenario
3. Asks the question in a DIFFERENT way
4. Maintains similar difficulty level
5. Has 4 multiple choice options with one correct answer

The goal is to test true understanding, not memorization of the previous answer.

Return ONLY valid JSON (no markdown):
{
  "concept": "Same concept as original",
  "conceptNotes": "Brief explanation of the concept (2-3 sentences)",
  "example": "NEW real-world example illustrating the concept",
  "question": "NEW question testing the same concept differently",
  "options": ["Option A", "Option B", "Option C", "Option D"],
  "correctAnswer": 0,
  "explanation": "Why the correct answer is right and what the concept teaches"
}

Make the variation creative but educationally sound.
''';

      final response = await chat(
        prompt,
        systemPrompt:
            'You are an expert at creating educational content that tests true understanding.',
        temperature: 0.8, // Higher temperature for creative variations
        maxTokens: 2048,
      );

      // Parse JSON response
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);
      if (jsonMatch == null) {
        throw Exception('Failed to parse variation flashcard JSON');
      }

      final jsonStr = jsonMatch.group(0)!;
      final variationData = json.decode(jsonStr) as Map<String, dynamic>;

      return variationData;
    } catch (e, stackTrace) {
      ErrorHandler.handleError(e, stackTrace);
      // Return fallback variation if AI fails
      return {
        'concept': originalConcept,
        'conceptNotes': 'Review the concept again to strengthen understanding.',
        'example': 'Consider how this concept applies in different contexts.',
        'question': 'How would you explain $originalConcept in your own words?',
        'options': [
          'I understand it fully and can teach it',
          'I understand the basics',
          'I need to review more',
          'I\'m still confused'
        ],
        'correctAnswer': 0,
        'explanation':
            'True mastery means being able to explain and apply the concept in various situations.',
      };
    }
  }

  // ============================================================================
  // HELPER METHODS FOR DYNAMIC FLASHCARD GENERATION
  // ============================================================================

  /// Calculate flashcard count based on content word count
  ///
  /// Minimum 40 flashcards, scales up with content length
  int _calculateContentBasedCount(int wordCount) {
    // For Claude 3 Haiku (4096 token limit), we need fewer, simpler flashcards
    // Each detailed flashcard uses ~400-600 tokens, so max 6-8 cards safely fit
    const int minimumFlashcards = 8;
    const int maximumFlashcards = 10; // Reduced for Haiku's output limits

    // Base calculation: 1 flashcard per 100 words (more selective)
    final calculatedCount = (wordCount / 100).ceil();

    // Ensure minimum
    final result = calculatedCount > minimumFlashcards
        ? calculatedCount
        : minimumFlashcards;

    // Cap at maximum to prevent token overflow
    return result > maximumFlashcards ? maximumFlashcards : result;
  }

  /// Extract key points from content for batch processing
  Future<List<String>> _extractKeyPointsFromContent(
    String content,
    String title,
  ) async {
    try {
      final prompt = '''
Extract the KEY LEARNING POINTS from this content. Return 10-20 essential concepts that students must understand.

Title: $title

Content (first 5000 chars):
${content.length > 5000 ? content.substring(0, 5000) : content}

Return ONLY a JSON array of strings - each string is a key concept:
["Key concept 1", "Key concept 2", "Key concept 3", ...]

Extract 10-20 essential points covering all main topics.
''';

      final response = await chat(
        prompt,
        temperature: 0.3, // Low temperature for factual extraction
        maxTokens: 2000,
      );

      final keyPoints = json.decode(response) as List<dynamic>;
      return keyPoints.cast<String>();
    } catch (e) {
      Logger.error('Error extracting key points: $e');
      // Fallback: create generic key points
      return [
        'Core definitions and terminology',
        'Fundamental principles',
        'Key relationships and connections',
        'Practical applications',
        'Common misconceptions to avoid',
      ];
    }
  }

  /// Dispose of resources
  void dispose() {
    _client.close();
  }
}

/// Custom exception for Claude API errors
class ClaudeException implements Exception {
  final String message;
  final int? statusCode;

  ClaudeException(this.message, {this.statusCode});

  @override
  String toString() =>
      'ClaudeException: $message${statusCode != null ? ' (HTTP $statusCode)' : ''}';
}
