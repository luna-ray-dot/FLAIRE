import 'dart:async';
import 'package:flutter/material.dart';

import '../../../models/chat_message.dart';
import '../../../models/groups/group_message.dart'; // MessageType enum
import '../../../providers/ai_tutor_provider.dart';
import '../../../services/gemini_service.dart';
import '../../../services/web_search_service.dart';
import '../../../services/ai/diagram_necessity_analyzer.dart';
import '../../../services/ai/claude_service.dart';
import '../../../services/embedding_service.dart';
import '../../../config/environment_config.dart';
import '../../../core/result/result.dart'; // Result type
import '../../../utils/logger.dart';
import '../models/models.dart';
import 'smart_context_manager.dart';

/// 🎮 ChatController
///
/// Central business logic controller for AI chat functionality.
/// Handles message sending, streaming, web search, and state management.
///
/// **Responsibilities:**
/// - Message lifecycle (send, stream, edit, delete)
/// - AI response streaming with real-time updates
/// - Web search integration for real-time information
/// - Context management and conversation history
/// - Voice message handling
/// - Image generation coordination
/// - Stream control (pause, resume, stop)
///
/// **Architecture Benefits:**
/// - Separates business logic from UI
/// - Centralizes state management
/// - Enables unit testing
/// - Reduces God object anti-pattern
/// - Improves maintainability
///
/// **Usage:**
/// ```dart
/// final controller = ChatController(
///   provider: context.read<AITutorProvider>(),
///   geminiService: GeminiService(),
///   // ... other dependencies
/// );
///
/// await controller.sendMessage(
///   message: "Explain quantum physics",
///   conversationId: currentConversationId,
/// );
/// ```
class ChatController {
  // Core dependencies
  final AITutorProvider provider;
  final GeminiService geminiService;
  final WebSearchService webSearchService;

  // Optional intelligent context management
  final SmartContextManager? smartContextManager;
  final IntentDetector? intentDetector;
  final ConversationState? conversationState;

  // State management
  bool _isSendingMessage = false;
  String _currentStreamingMessageId = '';
  bool _isPaused = false;
  StreamSubscription<Result<String>>? _streamSubscription;

  // Configuration
  final int maxContextMessages;
  final bool enableWebSearch;
  final bool enableSmartContext;

  ChatController({
    required this.provider,
    required this.geminiService,
    required this.webSearchService,
    this.smartContextManager,
    this.intentDetector,
    this.conversationState,
    this.maxContextMessages = 15,
    this.enableWebSearch = true,
    this.enableSmartContext = true,
  });

  // Getters
  bool get isSendingMessage => _isSendingMessage;
  String get currentStreamingMessageId => _currentStreamingMessageId;
  bool get isPaused => _isPaused;
  bool get isStreaming => _currentStreamingMessageId.isNotEmpty;

  /// 📤 Send a text message to AI
  ///
  /// Handles the complete message lifecycle:
  /// 1. Validates and prepares message
  /// 2. Adds context if provided
  /// 3. Checks for real-time information needs
  /// 4. Performs web search if needed
  /// 5. Streams AI response
  /// 6. Saves to Firestore
  ///
  /// **Parameters:**
  /// - [message]: User's message text
  /// - [conversationId]: Current conversation ID
  /// - [contextId]: Optional context (subject, deck, document)
  /// - [contextType]: Type of context ('subject', 'deck', 'document', 'none')
  /// - [contextName]: Display name of context
  /// - [onStreamUpdate]: Callback for real-time stream updates
  /// - [onComplete]: Callback when message sending completes
  /// - [onError]: Callback for error handling
  Future<void> sendMessage({
    required String message,
    required String conversationId,
    String? contextId,
    String? contextType,
    String? contextName,
    String? contextContent,
    Function(String content)? onStreamUpdate,
    VoidCallback? onComplete,
    Function(Object error)? onError,
  }) async {
    // Guard against duplicate sending
    if (_isSendingMessage) return;

    final String trimmedMessage = message.trim();
    if (trimmedMessage.isEmpty) return;

    _isSendingMessage = true;

    try {
      // Build contextual message with actual content
      String contextualMessage = trimmedMessage;

      if (contextId != null &&
          contextType != 'none' &&
          contextContent != null) {
        if (contextContent.isNotEmpty) {
          contextualMessage = '''
Context Type: $contextType
Context Name: $contextName
Context Content: $contextContent

User Question: $trimmedMessage
''';
        } else {
          contextualMessage =
              '[Context: $contextType - $contextName]\n$trimmedMessage';
        }
      }

      // Stream AI response with real-time updates
      await _streamAIResponse(
        originalMessage: trimmedMessage,
        contextualMessage: contextualMessage,
        conversationId: conversationId,
        contextType: contextType,
        onStreamUpdate: onStreamUpdate,
      );

      onComplete?.call();
    } catch (e) {
      Logger.error('Error sending message: $e');
      onError?.call(e);
    } finally {
      _isSendingMessage = false;
    }
  }

  /// 🌊 Stream AI response with real-time token display
  ///
  /// ChatGPT-like streaming experience:
  /// - Shows tokens as they arrive
  /// - Supports web search for real-time info
  /// - Uses smart context management
  /// - Handles errors gracefully
  Future<void> _streamAIResponse({
    required String originalMessage,
    required String contextualMessage,
    required String conversationId,
    String? contextType,
    Function(String content)? onStreamUpdate,
  }) async {
    // Add user message immediately
    final userMessage = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: conversationId,
      sender: MessageSender.user,
      content: originalMessage,
      timestamp: DateTime.now(),
      type: MessageType.text,
      context: contextType,
    );
    provider.addMessageDirect(userMessage);
    await provider.saveMessageToFirestore(conversationId, userMessage);

    // Create AI message placeholder
    final aiMessageId = '${DateTime.now().millisecondsSinceEpoch + 1}';
    final aiMessage = ChatMessage(
      id: aiMessageId,
      conversationId: conversationId,
      sender: MessageSender.ai,
      content: '', // Start empty, will stream in
      timestamp: DateTime.now(),
      type: MessageType.text,
    );
    provider.addMessageDirect(aiMessage);

    // Start streaming
    _isPaused = false;
    _currentStreamingMessageId = aiMessageId;

    try {
      // 🌐 Check if web search is needed for current information
      String webContext = '';
      if (enableWebSearch && _needsRealTimeInfo(contextualMessage)) {
        webContext = await _performWebSearch(
          contextualMessage,
          aiMessageId,
          onStreamUpdate,
        );
      }

      // 🧠 Build conversation history with smart context
      final conversationHistory = await _buildConversationHistory(
        conversationId: conversationId,
        contextualMessage: contextualMessage,
        webContext: webContext,
      );

      // 🤖 Stream from Gemini
      await _streamFromGemini(
        conversationHistory: conversationHistory,
        contextualMessage: contextualMessage + webContext,
        aiMessageId: aiMessageId,
        conversationId: conversationId,
        onStreamUpdate: onStreamUpdate,
      );
    } catch (e) {
      Logger.error('Error streaming AI response: $e');
      provider.updateStreamingMessage(
        aiMessageId,
        'Sorry, I encountered an error. Please try again.',
      );
      await provider.saveMessageToFirestore(
        conversationId,
        provider.getConversationMessages(conversationId).last,
      );
      rethrow;
    } finally {
      _currentStreamingMessageId = '';
      _isPaused = false;
    }
  }

  /// 🌐 Perform web search for real-time information
  Future<String> _performWebSearch(
    String message,
    String aiMessageId,
    Function(String content)? onStreamUpdate,
  ) async {
    final searchQuery = _extractSearchQuery(message);
    if (searchQuery.isEmpty) return '';

    try {
      // Show searching indicator
      provider.updateStreamingMessage(aiMessageId, '🌐 Searching web...\n');
      onStreamUpdate?.call('🌐 Searching web...\n');

      await Future.delayed(const Duration(milliseconds: 500));

      final searchResult = await webSearchService.search(searchQuery);
      return '\n\n[Web Search Context for "$searchQuery"]: ${searchResult.answer}\n';
    } catch (e) {
      Logger.info('Web search failed, continuing without: $e');
      return '';
    }
  }

  /// 🧠 Build conversation history with smart context management
  Future<List<Map<String, String>>> _buildConversationHistory({
    required String conversationId,
    required String contextualMessage,
    required String webContext,
  }) async {
    final allMessages = provider.getConversationMessages(conversationId);

    // Use smart context manager if enabled
    if (enableSmartContext &&
        smartContextManager != null &&
        intentDetector != null &&
        conversationState != null) {
      return await _buildSmartContext(
        allMessages: allMessages,
        contextualMessage: contextualMessage,
        webContext: webContext,
      );
    }

    // Fallback: Use simple last N messages approach
    return _buildSimpleContext(allMessages);
  }

  /// 🧠 Build context using intelligent manager
  Future<List<Map<String, String>>> _buildSmartContext({
    required List<ChatMessage> allMessages,
    required String contextualMessage,
    required String webContext,
  }) async {
    try {
      // Detect user intent
      final currentMessage = contextualMessage + webContext;
      final intent = intentDetector!.detectIntent(
        currentMessage,
        recentMessages: allMessages.map((m) => m.content).toList(),
      );
      final confidence = intentDetector!.getConfidence(currentMessage, intent);

      Logger.info(
        '🎯 Detected Intent: $intent (confidence: ${(confidence * 100).toStringAsFixed(1)}%)',
      );

      // Build smart context
      final systemPrompt = await _buildSystemPrompt();
      final smartContext = await smartContextManager!.buildContext(
        currentQuery: currentMessage,
        allMessages: allMessages,
        state: conversationState!,
        systemPrompt: systemPrompt,
      );

      // Convert to Gemini format
      return smartContext.map((msg) {
        return {
          'role': msg.role == 'assistant' ? 'model' : msg.role,
          'content': msg.content,
        };
      }).toList();
    } catch (e) {
      Logger.error('Smart context failed, using simple context: $e');
      return _buildSimpleContext(allMessages);
    }
  }

  /// 📋 Build simple context (last N messages)
  List<Map<String, String>> _buildSimpleContext(List<ChatMessage> allMessages) {
    final recentMessages = allMessages.length > maxContextMessages
        ? allMessages.sublist(allMessages.length - maxContextMessages)
        : allMessages;

    return recentMessages.map((msg) {
      return {
        'role': msg.sender == MessageSender.user ? 'user' : 'model',
        'content': msg.content,
      };
    }).toList();
  }

  /// 🤖 Stream from Gemini API
  Future<void> _streamFromGemini({
    required List<Map<String, String>> conversationHistory,
    required String contextualMessage,
    required String aiMessageId,
    required String conversationId,
    Function(String content)? onStreamUpdate,
  }) async {
    final systemPrompt = await _buildSystemPrompt();
    StringBuffer accumulatedContent = StringBuffer();

    // Use sendMessageStream from GeminiService
    final stream = geminiService.sendMessageStream(
      messages: conversationHistory,
      systemInstruction: systemPrompt,
    );

    _streamSubscription = stream.listen(
      (result) {
        if (result.isSuccess) {
          final token = result.data ?? '';
          if (!_isPaused) {
            accumulatedContent.write(token);
            final currentContent = accumulatedContent.toString();
            provider.updateStreamingMessage(aiMessageId, currentContent);
            onStreamUpdate?.call(currentContent);
          }
        } else {
          final error = result.error;
          Logger.error('Stream error: $error');
          provider.updateStreamingMessage(
            aiMessageId,
            'Sorry, I encountered an error. Please try again.',
          );
        }
      },
      onDone: () async {
        // Save final message to Firestore
        final messages = provider.getConversationMessages(conversationId);
        if (messages.isNotEmpty) {
          final lastMessage = messages.last;
          await provider.saveMessageToFirestore(conversationId, lastMessage);

          // 🧠 INTELLIGENT DIAGRAM SUGGESTION - Analyze if response would benefit from a visual
          // This runs in background and notifies via callback if diagram is recommended
          _analyzeForDiagramSuggestion(
            responseContent: lastMessage.content,
            userQuery: contextualMessage,
            conversationId: conversationId,
          );
        }
        _streamSubscription = null;
      },
      onError: (error) {
        Logger.error('Stream subscription error: $error');
        _streamSubscription = null;
      },
    );
  }

  /// 🧠 Analyze AI response to determine if a diagram would enhance understanding
  /// This uses the intelligent DiagramNecessityAnalyzer to make smart decisions
  Future<void> _analyzeForDiagramSuggestion({
    required String responseContent,
    required String userQuery,
    required String conversationId,
  }) async {
    // Don't analyze very short responses
    if (responseContent.length < 100) return;

    try {
      // Prepare content for analysis
      final contentToAnalyze = '''
User Question: $userQuery

AI Response: $responseContent
''';

      // Create a flashcard-like structure for the analyzer
      final contentItem = {
        'question': userQuery,
        'answer': responseContent,
        'subject': 'General',
        'topic': 'AI Tutor Response',
      };

      List<DiagramNecessityResult> results;

      // Try to use the best available analysis method
      if (EnvironmentConfig.openAIApiKey.isNotEmpty) {
        // Full intelligence with LLM (OpenAI GPT-4o)
        final claudeService = ClaudeService();
        EmbeddingService? embeddingService;

        if (EnvironmentConfig.geminiApiKey.isNotEmpty) {
          embeddingService = EmbeddingService();
          embeddingService.initialize(EnvironmentConfig.geminiApiKey);
        }

        results = await DiagramNecessityAnalyzer.analyzeWithFullIntelligence(
          documentText: contentToAnalyze,
          flashcardsData: [contentItem],
          subject: 'General',
          maxDiagrams: 1,
          claudeService: claudeService,
          embeddingService: embeddingService,
          minScore:
              50.0, // Higher threshold for chat - only suggest when really helpful
          llmThreshold: 60.0,
        );
      } else if (EnvironmentConfig.geminiApiKey.isNotEmpty) {
        // Embedding-based analysis
        final embeddingService = EmbeddingService();
        embeddingService.initialize(EnvironmentConfig.geminiApiKey);

        results = await DiagramNecessityAnalyzer.analyzeWithEmbeddings(
          documentText: contentToAnalyze,
          flashcardsData: [contentItem],
          subject: 'General',
          maxDiagrams: 1,
          embeddingService: embeddingService,
          minScore: 50.0,
        );
      } else {
        // Token-based fallback
        results = DiagramNecessityAnalyzer.analyzeWithDocument(
          documentText: contentToAnalyze,
          flashcardsData: [contentItem],
          subject: 'General',
          maxDiagrams: 1,
          minScore: 50.0,
        );
      }

      // Check if a diagram would be helpful
      if (results.isNotEmpty && results.first.shouldHaveDiagram) {
        final result = results.first;

        // Log the suggestion (UI notification would be handled by the screen)
        Logger.info(
            '🧠 DIAGRAM SUGGESTION: Response would benefit from a ${result.recommendedType.name} diagram '
            '(score: ${result.necessityScore.toStringAsFixed(1)}, confidence: ${(result.confidence * 100).toInt()}%)');

        // Notify via provider that a diagram is suggested
        // The UI can show a "Generate diagram?" button
        _onDiagramSuggested?.call(
          conversationId: conversationId,
          diagramType: result.recommendedType.name,
          reason: result.reasoning,
          confidence: result.confidence,
          suggestedPrompt: _generateDiagramPromptFromResponse(
            responseContent: responseContent,
            userQuery: userQuery,
            diagramType: result.recommendedType.name,
          ),
        );
      }
    } catch (e) {
      // Don't fail the chat flow if diagram analysis fails
      Logger.warning('⚠️ Diagram analysis failed (non-critical): $e');
    }
  }

  /// Generate a diagram prompt based on the AI response content
  String _generateDiagramPromptFromResponse({
    required String responseContent,
    required String userQuery,
    required String diagramType,
  }) {
    // Extract key concepts from response (first 500 chars for prompt)
    final keyContent = responseContent.length > 500
        ? responseContent.substring(0, 500)
        : responseContent;

    final typeDescriptions = {
      'flowchart': 'Educational flowchart showing step-by-step process',
      'labeled_diagram': 'Detailed labeled diagram with clear annotations',
      'comparison': 'Side-by-side comparison chart',
      'cycle': 'Circular cycle diagram showing continuous process',
      'hierarchy': 'Hierarchical tree diagram showing relationships',
      'timeline': 'Timeline showing sequence of events',
      'concept_map': 'Concept map showing interconnected ideas',
      'anatomical': 'Anatomical diagram with labeled parts',
      'molecular': 'Molecular structure diagram',
      'process': 'Process diagram with labeled steps',
    };

    final typeDescription =
        typeDescriptions[diagramType] ?? 'Educational diagram';

    return '''
$typeDescription to illustrate the concept.

Topic: $userQuery

Key concepts to visualize: $keyContent

Requirements:
- Clean, professional educational style
- Clear labels with readable text
- Color-coded sections for clarity
- White or light background
''';
  }

  /// Callback for when a diagram is suggested
  void Function({
    required String conversationId,
    required String diagramType,
    required String reason,
    required double confidence,
    required String suggestedPrompt,
  })? _onDiagramSuggested;

  /// Set callback for diagram suggestions
  void setOnDiagramSuggested(
      void Function({
        required String conversationId,
        required String diagramType,
        required String reason,
        required double confidence,
        required String suggestedPrompt,
      }) callback) {
    _onDiagramSuggested = callback;
  }

  /// ⏸️ Pause streaming
  void pauseStreaming() {
    _isPaused = true;
  }

  /// ▶️ Resume streaming
  void resumeStreaming() {
    _isPaused = false;
  }

  /// ⏹️ Stop streaming completely
  void stopStreaming() {
    _streamSubscription?.cancel();
    _streamSubscription = null;
    _currentStreamingMessageId = '';
    _isPaused = false;
  }

  /// 🗑️ Delete a message
  Future<void> deleteMessage({
    required String messageId,
    required String conversationId,
    VoidCallback? onComplete,
    Function(Object error)? onError,
  }) async {
    try {
      provider.removeMessage(conversationId, messageId);
      onComplete?.call();
    } catch (e) {
      Logger.error('Error deleting message: $e');
      onError?.call(e);
    }
  }

  /// ✏️ Edit a message
  Future<void> editMessage({
    required String messageId,
    required String conversationId,
    required String newContent,
    VoidCallback? onComplete,
    Function(Object error)? onError,
  }) async {
    try {
      final messages = provider.getConversationMessages(conversationId);
      final messageIndex = messages.indexWhere((m) => m.id == messageId);

      if (messageIndex != -1) {
        final updatedMessage =
            messages[messageIndex].copyWith(content: newContent);
        await provider.saveMessageToFirestore(conversationId, updatedMessage);
        provider.addMessageDirect(updatedMessage);
        onComplete?.call();
      }
    } catch (e) {
      Logger.error('Error editing message: $e');
      onError?.call(e);
    }
  }

  /// 🔄 Regenerate AI response
  Future<void> regenerateResponse({
    required String conversationId,
    required String messageId,
    String? editedUserMessage,
    Function(String content)? onStreamUpdate,
    VoidCallback? onComplete,
    Function(Object error)? onError,
  }) async {
    try {
      final messages = provider.getConversationMessages(conversationId);
      final messageIndex = messages.indexWhere((m) => m.id == messageId);

      if (messageIndex > 0) {
        // Get the user message before this AI response
        final userMessage = messages[messageIndex - 1];
        final messageToSend = editedUserMessage ?? userMessage.content;

        // Remove the old AI response
        provider.removeMessage(conversationId, messageId);

        // Send new request
        await sendMessage(
          message: messageToSend,
          conversationId: conversationId,
          onStreamUpdate: onStreamUpdate,
          onComplete: onComplete,
          onError: onError,
        );
      }
    } catch (e) {
      Logger.error('Error regenerating response: $e');
      onError?.call(e);
    }
  }

  /// 🌐 Check if message needs real-time web information
  bool _needsRealTimeInfo(String message) {
    final lowerMessage = message.toLowerCase();

    // Time-sensitive keywords
    final timeKeywords = [
      'today',
      'now',
      'current',
      'latest',
      'recent',
      'yesterday',
      'this week',
      'this month',
      'this year',
      '2024',
      '2025',
    ];

    // Event/news keywords
    final eventKeywords = [
      'news',
      'price',
      'stock',
      'weather',
      'score',
      'result',
      'update',
      'announcement',
      'release',
      'event',
    ];

    // Check for time-sensitive or event-related content
    return timeKeywords.any((keyword) => lowerMessage.contains(keyword)) ||
        eventKeywords.any((keyword) => lowerMessage.contains(keyword));
  }

  /// 🔍 Extract search query from message
  String _extractSearchQuery(String message) {
    // Remove context markers
    final cleanMessage = message
        .replaceAll(RegExp(r'Context Type:.*?\n'), '')
        .replaceAll(RegExp(r'Context Name:.*?\n'), '')
        .replaceAll(RegExp(r'Context Content:.*?\n\n'), '')
        .replaceAll(RegExp(r'User Question:\s*'), '')
        .trim();

    // Limit query length
    if (cleanMessage.length > 100) {
      return cleanMessage.substring(0, 100);
    }

    return cleanMessage;
  }

  /// 📝 Build system prompt for AI (with custom instructions)
  Future<String> _buildSystemPrompt() async {
    // Fetch user's custom instructions
    final customInstructions = await provider.getCustomInstructions();

    Logger.info('🔧 Building system prompt with custom instructions:');
    Logger.info(
        '  - aboutMe: ${customInstructions['aboutMe']?.isNotEmpty == true ? "✅ SET" : "❌ EMPTY"}');
    Logger.info(
        '  - customInstructions: ${customInstructions['customInstructions']?.isNotEmpty == true ? "✅ SET" : "❌ EMPTY"}');
    Logger.info(
        '  - preferredStyle: ${customInstructions['preferredStyle']?.isNotEmpty == true ? "✅ SET" : "❌ EMPTY"}');

    final basePrompt = '''
You are an advanced AI tutor assistant with expertise across multiple subjects.
Your role is to provide clear, accurate, and helpful educational support.

Key behaviors:
- Be encouraging and supportive
- Break down complex topics into understandable parts
- Use examples and analogies when helpful
- Ask clarifying questions if the user's intent is unclear
- Admit when you're not sure and suggest ways to find accurate information
- Format responses with proper markdown for readability
- Use bullet points, numbered lists, and code blocks when appropriate

When explaining concepts:
1. Start with a simple explanation
2. Provide a detailed explanation if needed
3. Give practical examples
4. Suggest practice problems or exercises
5. Offer to clarify any confusing points

Remember: Your goal is to help the user learn and understand, not just provide answers.
''';

    // ✅ CRITICAL: Add custom instructions if they exist
    // This ensures AI ALWAYS follows user's personalized preferences
    final buffer = StringBuffer(basePrompt);

    if (customInstructions['aboutMe']?.isNotEmpty ?? false) {
      buffer.writeln('\n--- USER CONTEXT ---');
      buffer.writeln(customInstructions['aboutMe']);
    }

    if (customInstructions['customInstructions']?.isNotEmpty ?? false) {
      buffer.writeln('\n--- CUSTOM INSTRUCTIONS (MUST FOLLOW ALWAYS) ---');
      buffer.writeln(customInstructions['customInstructions']);
      buffer.writeln('These instructions must be applied to EVERY response.');
    }

    if (customInstructions['preferredStyle']?.isNotEmpty ?? false) {
      buffer.writeln('\n--- PREFERRED RESPONSE STYLE ---');
      buffer.writeln(customInstructions['preferredStyle']);
    }

    final finalPrompt = buffer.toString();
    Logger.info('📋 Final system prompt length: ${finalPrompt.length} chars');
    Logger.info(
        '📋 Custom instructions included: ${finalPrompt.contains("CUSTOM INSTRUCTIONS")}');

    return finalPrompt;
  }

  /// 🧹 Dispose resources
  void dispose() {
    _streamSubscription?.cancel();
    _streamSubscription = null;
  }
}
