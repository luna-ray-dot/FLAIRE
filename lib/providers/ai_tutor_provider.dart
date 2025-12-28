import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io';
import '../models/chat_message.dart';
import '../models/chat_conversation.dart';
import '../models/groups/group_message.dart';
import '../services/gemini_service.dart';
import '../services/ai_proxy_service.dart';
import '../config/ai_config.dart';
import '../config/ai_tutor_system_prompts.dart';
import '../utils/logger.dart';
import '../utils/error_messages.dart';

/// AI Tutor provider for managing chat interactions
///
/// Enterprise-grade provider with proper resource management.
/// Stream subscriptions are tracked and properly disposed.
/// Now powered by Gemini 2.0 Flash for 50% cost savings!
/// ✅ ENHANCED: Local message caching for offline resilience
class AITutorProvider extends ChangeNotifier {
  AITutorProvider({GeminiService? geminiService})
      : _geminiService =
            geminiService ?? GeminiService(apiKey: AIConfig.geminiAPIKey) {
    _loadSettings();
    _initializeUser();
    _loadCachedMessages(); // Load any cached messages on startup
  }
  final GeminiService _geminiService;
  final AIProxyService _aiProxy = AIProxyService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Stream subscription tracking for proper cleanup
  StreamSubscription<User?>? _authStateSubscription;

  List<ChatMessage> _messages = [];
  final List<ChatConversation> _conversations = [];
  bool _isLoading = false;
  String? _currentUserId;
  String _currentConversationId = '';

  // ✅ Pending messages queue for retry when network returns
  final List<Map<String, dynamic>> _pendingMessages = [];

  // Settings
  bool _isDarkMode = false;
  ThemeMode _themeMode = ThemeMode.system;
  bool _saveChatHistory = true;
  bool _crossDeviceSync = true;
  int _autoDeleteDays = 30;
  bool _voiceInputEnabled = true;
  bool _ttsEnabled = true;
  String _voiceLanguage = 'English';
  double _speechRate = 0.5;
  String _aiModel = 'gpt-5-mini';
  double _responseLength = 0.7;
  bool _imageAnalysisEnabled = true;
  bool _dataCollectionEnabled = false;

  List<ChatMessage> get messages => _messages;
  List<ChatConversation> get conversations => _conversations;
  bool get isLoading => _isLoading;
  String get currentConversationId => _currentConversationId;

  // Expose Gemini service for advanced use cases (like voice chat)
  GeminiService get geminiService => _geminiService;

  // Settings getters
  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _themeMode;
  bool get saveChatHistory => _saveChatHistory;
  bool get crossDeviceSync => _crossDeviceSync;
  int get autoDeleteDays => _autoDeleteDays;
  bool get voiceInputEnabled => _voiceInputEnabled;
  bool get ttsEnabled => _ttsEnabled;
  String get voiceLanguage => _voiceLanguage;
  double get speechRate => _speechRate;
  String get aiModel => _aiModel;
  double get responseLength => _responseLength;
  bool get imageAnalysisEnabled => _imageAnalysisEnabled;
  bool get dataCollectionEnabled => _dataCollectionEnabled;

  set userId(String userId) {
    _currentUserId = userId;
  }

  /// Initialize user from Firebase Auth
  void _initializeUser() {
    final user = _auth.currentUser;
    if (user != null) {
      _currentUserId = user.uid;
      Logger.info('AITutorProvider: User initialized - ${user.uid}');
    } else {
      Logger.warning('AITutorProvider: No user logged in');
    }

    // Cancel existing subscription before creating new one
    _authStateSubscription?.cancel();

    // Listen for auth state changes with proper subscription tracking
    _authStateSubscription = _auth.authStateChanges().listen(
      (User? user) {
        if (user != null) {
          _currentUserId = user.uid;
          Logger.info('AITutorProvider: User changed - ${user.uid}');
          notifyListeners();
        } else {
          _currentUserId = null;
          _messages = [];
          Logger.info('AITutorProvider: User logged out');
          notifyListeners();
        }
      },
      onError: (error) {
        Logger.error('AITutorProvider: Auth state error - $error');
      },
    );
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool('isDarkMode') ?? false;
    _themeMode = ThemeMode.values[prefs.getInt('themeMode') ?? 0];
    _saveChatHistory = prefs.getBool('saveChatHistory') ?? true;
    _crossDeviceSync = prefs.getBool('crossDeviceSync') ?? true;
    _autoDeleteDays = prefs.getInt('autoDeleteDays') ?? 30;
    _voiceInputEnabled = prefs.getBool('voiceInputEnabled') ?? true;
    _ttsEnabled = prefs.getBool('ttsEnabled') ?? true;
    _voiceLanguage = prefs.getString('voiceLanguage') ?? 'English';
    _speechRate = prefs.getDouble('speechRate') ?? 0.5;
    _aiModel = prefs.getString('aiModel') ?? 'gpt-5-mini';
    _responseLength = prefs.getDouble('responseLength') ?? 0.7;
    _imageAnalysisEnabled = prefs.getBool('imageAnalysisEnabled') ?? true;
    _dataCollectionEnabled = prefs.getBool('dataCollectionEnabled') ?? false;

    // Defer notification to avoid setState during build
    Future.microtask(() => notifyListeners());
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDarkMode);
    await prefs.setInt('themeMode', _themeMode.index);
    await prefs.setBool('saveChatHistory', _saveChatHistory);
    await prefs.setBool('crossDeviceSync', _crossDeviceSync);
    await prefs.setInt('autoDeleteDays', _autoDeleteDays);
    await prefs.setBool('voiceInputEnabled', _voiceInputEnabled);
    await prefs.setBool('ttsEnabled', _ttsEnabled);
    await prefs.setString('voiceLanguage', _voiceLanguage);
    await prefs.setDouble('speechRate', _speechRate);
    await prefs.setString('aiModel', _aiModel);
    await prefs.setDouble('responseLength', _responseLength);
    await prefs.setBool('imageAnalysisEnabled', _imageAnalysisEnabled);
    await prefs.setBool('dataCollectionEnabled', _dataCollectionEnabled);
  }

  // Start new conversation
  /// ✅ ENHANCED: Saves conversation ID for restoration
  void startNewConversation(String conversationId) {
    _currentConversationId = conversationId;
    _messages = [];
    saveCurrentConversationId(); // ✅ Save for restoration
    notifyListeners();
  }

  /// Set conversation ID without clearing messages (for loading existing conversations)
  /// ✅ ENHANCED: Saves conversation ID for restoration
  void setCurrentConversationId(String conversationId) {
    _currentConversationId = conversationId;
    saveCurrentConversationId(); // ✅ Save for restoration
    // Don't clear messages or notify - this is just setting the ID for loading
  }

  // Send message with context
  Future<void> sendMessageWithContext(
    String conversationId,
    String originalMessage,
    String contextualMessage,
    MessageType type, {
    String? imagePath,
    String? contextType,
    String? contextId,
  }) async {
    if (_currentUserId == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      // Add user message (save original message, not contextual)
      final userMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.user,
        content: originalMessage,
        type: type,
        timestamp: DateTime.now(),
        imagePath: imagePath,
      );

      _messages.add(userMessage);
      notifyListeners();

      // Generate AI response using contextual message for better responses
      final ai = await _aiProxy.openaiChat(
        model: _aiModel.isNotEmpty ? _aiModel : 'gpt-5-mini',
        messages: [
          {
            'role': 'system',
            'content': AITutorSystemPrompts.ultraSmartTutor,
          },
          {'role': 'user', 'content': contextualMessage},
        ],
        temperature: _responseLength,
      );

      final aiResponseText = ai.content;

      // Add AI message
      final aiMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.ai,
        content: aiResponseText,
        type: MessageType.text,
        timestamp: DateTime.now(),
      );

      _messages.add(aiMessage);

      // Save to Firestore if enabled with context metadata
      if (_saveChatHistory) {
        await _saveMessageWithContext(userMessage, contextType, contextId);
        await _saveMessage(aiMessage);
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Error sending message with context: $e');

      // Add user-friendly error message to chat
      final errorMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.ai,
        content: ErrorMessages.fromException(e),
        type: MessageType.text,
        timestamp: DateTime.now(),
      );
      _messages.add(errorMessage);
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Send message
  Future<void> sendMessage(
    String conversationId,
    String content,
    MessageType type, {
    String? imagePath,
  }) async {
    if (_currentUserId == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      // Add user message
      final userMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.user,
        content: content,
        type: type,
        timestamp: DateTime.now(),
        imagePath: imagePath,
      );

      _messages.add(userMessage);
      notifyListeners();

      // Generate AI response using OpenAI via secure Functions proxy
      // (Required: AI Tutor uses gpt-5-mini by default.)
      final ai = await _aiProxy.openaiChat(
        model: _aiModel.isNotEmpty ? _aiModel : 'gpt-5-mini',
        messages: [
          {
            'role': 'system',
            'content': AITutorSystemPrompts.ultraSmartTutor,
          },
          {'role': 'user', 'content': content},
        ],
        temperature: _responseLength,
      );

      final aiResponseText = ai.content;

      // Add AI message
      final aiMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.ai,
        content: aiResponseText,
        type: MessageType.text,
        timestamp: DateTime.now(),
      );

      _messages.add(aiMessage);

      // Save to Firestore if enabled
      if (_saveChatHistory) {
        await _saveMessage(userMessage);
        await _saveMessage(aiMessage);
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Error sending message: $e');

      // Add user-friendly error message to chat
      final errorMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.ai,
        content: ErrorMessages.fromException(e),
        type: MessageType.text,
        timestamp: DateTime.now(),
      );
      _messages.add(errorMessage);
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get conversation messages
  List<ChatMessage> getConversationMessages(String conversationId) {
    return _messages
        .where((msg) => msg.conversationId == conversationId)
        .toList();
  }

  /// Load messages from Firestore for a specific conversation
  ///
  /// Call this when a conversation is selected from history to populate
  /// the in-memory message list with saved messages.
  Future<void> loadMessagesFromFirestore(String conversationId) async {
    if (_currentUserId == null) return;

    try {
      Logger.info(
          'Loading messages from Firestore for conversation: $conversationId');

      final messagesSnapshot = await _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .orderBy('timestamp', descending: false)
          .get();

      // Remove any existing messages for this conversation from memory
      _messages.removeWhere((msg) => msg.conversationId == conversationId);

      // Add loaded messages
      for (final doc in messagesSnapshot.docs) {
        try {
          final message = ChatMessage.fromMap(doc.data());
          _messages.add(message);
        } catch (e) {
          Logger.error('Error parsing message ${doc.id}: $e');
        }
      }

      Logger.info(
          'Loaded ${messagesSnapshot.docs.length} messages for conversation $conversationId');
      notifyListeners();
    } catch (e) {
      Logger.error('Error loading messages from Firestore: $e');
    }
  }

  // Send image with AI analysis
  Future<void> sendImageWithAnalysis(
    String conversationId,
    String imagePath,
    String fileName, {
    String? customPrompt,
  }) async {
    if (_currentUserId == null) return;

    _isLoading = true;
    notifyListeners();

    try {
      // Add user message with image
      final userMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.user,
        content: customPrompt ?? 'Uploaded image: $fileName',
        type: MessageType.image,
        timestamp: DateTime.now(),
        imagePath: imagePath,
      );

      _messages.add(userMessage);
      notifyListeners();

      // Convert image to base64
      final imageFile = File(imagePath);
      final imageBytes = await imageFile.readAsBytes();

      // Determine the prompt to use
      final analysisPrompt = customPrompt ??
          '''Analyze this image in the context of learning and studying. 
        
Please provide:
1. A description of what you see
2. Any text visible in the image (OCR)
3. Educational content or concepts shown
4. How this relates to studying/learning
5. Suggestions for using this in study materials

Be detailed and helpful for a student trying to learn from this image.''';

      // Analyze image using Gemini Vision
      final result = await _geminiService.analyzeImageWithQuestion(
        imageBytes: imageBytes,
        question: analysisPrompt,
      );

      final analysisText = result.isSuccess
          ? result.data!
          : 'Sorry, I could not analyze the image: ${result.errorMessage}';

      // Add AI analysis message
      final aiMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.ai,
        content: analysisText,
        type: MessageType.text,
        timestamp: DateTime.now(),
      );

      _messages.add(aiMessage);

      // Save to Firestore if enabled
      if (_saveChatHistory) {
        await _saveMessage(userMessage);
        await _saveMessage(aiMessage);
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Error analyzing image: $e');

      // Add user-friendly error message
      final errorMessage = ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: conversationId,
        sender: MessageSender.ai,
        content: ErrorMessages.fromException(e),
        type: MessageType.text,
        timestamp: DateTime.now(),
      );
      _messages.add(errorMessage);
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Regenerate response
  Future<void> regenerateResponse(
      String conversationId, String messageId) async {
    try {
      // Find the message to regenerate
      final messageIndex = _messages.indexWhere((msg) => msg.id == messageId);
      if (messageIndex == -1) return;

      final message = _messages[messageIndex];
      if (message.sender != MessageSender.ai) return;

      _isLoading = true;
      notifyListeners();

      // Get the previous user message for context
      String userPrompt = message.content;
      if (messageIndex > 0) {
        final prevMessage = _messages[messageIndex - 1];
        if (prevMessage.sender == MessageSender.user) {
          userPrompt = prevMessage.content;
        }
      }

      // Generate new response using Gemini
      final result = await _geminiService.sendMessage(
        messages: [
          {'role': 'user', 'content': userPrompt}
        ],
        systemInstruction: AITutorSystemPrompts.ultraSmartTutor,
      );

      final newResponseText = result.isSuccess
          ? result.data!
          : 'Sorry, I could not regenerate the response: ${result.errorMessage}';

      // Update message
      _messages[messageIndex] = message.copyWith(
        content: newResponseText,
        timestamp: DateTime.now(),
      );

      // Save to Firestore if enabled
      if (_saveChatHistory) {
        await _saveMessage(_messages[messageIndex]);
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Error regenerating response: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Send feedback
  Future<void> sendFeedback(
      String conversationId, String messageId, bool isPositive) async {
    try {
      // Find the message and update its feedback state
      final messageIndex = _messages.indexWhere((msg) => msg.id == messageId);
      if (messageIndex != -1) {
        _messages[messageIndex] = _messages[messageIndex].copyWith(
          feedback: isPositive,
        );
        notifyListeners();
      }

      // Save feedback to Firestore
      await _firestore.collection('feedback').add({
        'conversationId': conversationId,
        'messageId': messageId,
        'isPositive': isPositive,
        'timestamp': DateTime.now(),
        'userId': _currentUserId,
      });

      // Update the message in Firestore with feedback
      if (_saveChatHistory && messageIndex != -1) {
        await _saveMessage(_messages[messageIndex]);
      }

      Logger.info('Feedback sent: ${isPositive ? 'positive' : 'negative'}');
    } catch (e) {
      Logger.error('Error sending feedback: $e');
    }
  }

  // Rename conversation
  Future<void> renameConversation(
      String conversationId, String newTitle) async {
    try {
      // Update in Firestore
      await _firestore.collection('conversations').doc(conversationId).update({
        'title': newTitle,
        'updatedAt': DateTime.now(),
      });

      // Update local conversations
      final conversationIndex =
          _conversations.indexWhere((conv) => conv.id == conversationId);
      if (conversationIndex != -1) {
        _conversations[conversationIndex] =
            _conversations[conversationIndex].copyWith(
          title: newTitle,
        );
        notifyListeners();
      }
    } catch (e) {
      Logger.error('Error renaming conversation: $e');
    }
  }

  // Delete conversation
  Future<void> deleteConversation(String conversationId) async {
    try {
      // Delete from Firestore
      await _firestore.collection('conversations').doc(conversationId).delete();

      // Delete messages
      final messagesSnapshot = await _firestore
          .collection('messages')
          .where('conversationId', isEqualTo: conversationId)
          .get();

      for (final doc in messagesSnapshot.docs) {
        await doc.reference.delete();
      }

      // Remove from local list
      _conversations.removeWhere((conv) => conv.id == conversationId);
      _messages.removeWhere((msg) => msg.conversationId == conversationId);

      notifyListeners();
    } catch (e) {
      Logger.error('Error deleting conversation: $e');
    }
  }

  // Get filtered conversations
  List<ChatConversation> getFilteredConversations(String query) {
    if (query.isEmpty) return _conversations;

    return _conversations
        .where((conv) =>
            conv.title.toLowerCase().contains(query.toLowerCase()) ||
            conv.lastMessage.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }

  // Load chat history
  Future<void> loadChatHistory() async {
    if (_currentUserId == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      final QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(_currentUserId!)
          .collection('chat_history')
          .orderBy('timestamp', descending: true)
          .limit(50)
          .get();

      _messages = snapshot.docs
          .map((doc) => ChatMessage.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      Logger.error('Error loading chat history: $e');
      _isLoading = false;
      notifyListeners();
    }
  }

  // ...existing code...

  // Save message to Firestore
  Future<void> _saveMessage(ChatMessage message) async {
    if (_currentUserId == null) return;

    try {
      await _firestore
          .collection('users')
          .doc(_currentUserId!)
          .collection('chat_history')
          .doc(message.id)
          .set(message.toMap());
    } catch (e) {
      Logger.error('Error saving message: $e');
    }
  }

  // Save message with context metadata
  Future<void> _saveMessageWithContext(
    ChatMessage message,
    String? contextType,
    String? contextId,
  ) async {
    if (_currentUserId == null) return;

    try {
      final messageData = message.toMap();

      // Add context metadata
      if (contextType != null) {
        messageData['contextType'] = contextType;
      }
      if (contextId != null) {
        messageData['contextId'] = contextId;
      }

      await _firestore
          .collection('users')
          .doc(_currentUserId!)
          .collection('chat_history')
          .doc(message.id)
          .set(messageData);
    } catch (e) {
      Logger.error('Error saving message with context: $e');
    }
  }

  // Clear chat history
  Future<void> clearChat() async {
    if (_currentUserId == null) return;

    try {
      // Clear local messages
      _messages.clear();
      notifyListeners();

      // Clear Firestore messages
      final QuerySnapshot snapshot = await _firestore
          .collection('users')
          .doc(_currentUserId!)
          .collection('chat_history')
          .get();

      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }

      Logger.info('Chat history cleared');
    } catch (e) {
      Logger.error('Error clearing chat: $e');
    }
  }

  // Get suggested questions
  List<String> getSuggestedQuestions() {
    return [
      'Explain this concept to me',
      'Give me practice problems',
      'What should I focus on?',
      'Help me understand this topic',
      'Create flashcards for this',
      'What are the key points?',
    ];
  }

  // Get quick actions
  List<Map<String, dynamic>> getQuickActions() {
    return [
      {
        'title': 'Create Flashcards',
        'icon': Icons.quiz,
        'action': 'create_flashcards',
      },
      {
        'title': 'Practice Problems',
        'icon': Icons.assignment,
        'action': 'practice_problems',
      },
      {
        'title': 'Study Plan',
        'icon': Icons.schedule,
        'action': 'study_plan',
      },
      {
        'title': 'Topic Summary',
        'icon': Icons.summarize,
        'action': 'topic_summary',
      },
    ];
  }

  // Settings methods
  void setDarkMode(bool value) {
    _isDarkMode = value;
    _saveSettings();
    notifyListeners();
  }

  void setThemeMode(ThemeMode value) {
    _themeMode = value;
    _saveSettings();
    notifyListeners();
  }

  void setSaveChatHistory(bool value) {
    _saveChatHistory = value;
    _saveSettings();
    notifyListeners();
  }

  void setCrossDeviceSync(bool value) {
    _crossDeviceSync = value;
    _saveSettings();
    notifyListeners();
  }

  void setAutoDeleteDays(int value) {
    _autoDeleteDays = value;
    _saveSettings();
    notifyListeners();
  }

  void setVoiceInputEnabled(bool value) {
    _voiceInputEnabled = value;
    _saveSettings();
    notifyListeners();
  }

  void setTtsEnabled(bool value) {
    _ttsEnabled = value;
    _saveSettings();
    notifyListeners();
  }

  void setVoiceLanguage(String value) {
    _voiceLanguage = value;
    _saveSettings();
    notifyListeners();
  }

  void setSpeechRate(double value) {
    _speechRate = value;
    _saveSettings();
    notifyListeners();
  }

  void setAiModel(String value) {
    _aiModel = value;
    _saveSettings();
    notifyListeners();
  }

  void setResponseLength(double value) {
    _responseLength = value;
    _saveSettings();
    notifyListeners();
  }

  void setImageAnalysisEnabled(bool value) {
    _imageAnalysisEnabled = value;
    _saveSettings();
    notifyListeners();
  }

  void setDataCollectionEnabled(bool value) {
    _dataCollectionEnabled = value;
    _saveSettings();
    notifyListeners();
  }

  // Clear all data
  Future<void> clearAllData() async {
    try {
      // Clear local data
      _messages.clear();
      _conversations.clear();

      // Clear Firestore data
      if (_currentUserId != null) {
        // Delete all conversations
        final conversationsSnapshot = await _firestore
            .collection('conversations')
            .where('userId', isEqualTo: _currentUserId)
            .get();

        for (final doc in conversationsSnapshot.docs) {
          await doc.reference.delete();
        }

        // Delete all messages
        final messagesSnapshot = await _firestore
            .collection('messages')
            .where('userId', isEqualTo: _currentUserId)
            .get();

        for (final doc in messagesSnapshot.docs) {
          await doc.reference.delete();
        }
      }

      notifyListeners();
    } catch (e) {
      Logger.error('Error clearing all data: $e');
    }
  }

  /// Add a message directly to the conversation (for feature integrations)
  void addMessage(String conversationId, ChatMessage message) {
    if (_currentConversationId == conversationId) {
      _messages.add(message);
      notifyListeners();
    }
  }

  /// Add a message to current conversation without conversation ID check
  /// Prevents duplicate messages by checking message ID
  void addMessageDirect(ChatMessage message) {
    // Check for duplicate message ID to prevent duplicates
    final existingIndex = _messages.indexWhere((m) => m.id == message.id);
    if (existingIndex != -1) {
      // Update existing message instead of adding duplicate
      _messages[existingIndex] = message;
    } else {
      _messages.add(message);
    }
    notifyListeners();
  }

  /// Remove a message from the conversation (for progress tracking)
  void removeMessage(String conversationId, String messageId) {
    if (_currentConversationId == conversationId) {
      _messages.removeWhere((msg) => msg.id == messageId);
      notifyListeners();
    }
  }

  // ============================================================================
  // STREAMING SUPPORT (Real-time token-by-token display)
  // ============================================================================

  /// Update a streaming message's content in real-time
  void updateStreamingMessage(String messageId, String content) {
    final index = _messages.indexWhere((msg) => msg.id == messageId);
    if (index != -1) {
      _messages[index] = _messages[index].copyWith(content: content);
      notifyListeners();
    }
  }

  /// Save a single message to Firestore (without triggering full conversation flow)
  /// ✅ ENHANCED: Adds local caching and retry queue for offline resilience
  Future<void> saveMessageToFirestore(
    String conversationId,
    ChatMessage message,
  ) async {
    if (_currentUserId == null || !_saveChatHistory) return;

    // ✅ Always cache locally first for offline resilience
    await _cacheMessageLocally(conversationId, message);

    try {
      final messageDoc = _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc(message.id);

      await messageDoc.set(message.toMap());
      Logger.info('✅ Message saved to Firestore: ${message.id}');

      // Remove from pending queue if it was there
      _pendingMessages.removeWhere((m) => m['messageId'] == message.id);
    } catch (e) {
      Logger.error('Error saving message to Firestore: $e');
      // ✅ Add to pending queue for retry when network returns
      _addToPendingQueue(conversationId, message);
    }
  }

  /// ✅ Cache message locally for offline access
  Future<void> _cacheMessageLocally(
      String conversationId, ChatMessage message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cacheKey = 'cached_messages_$conversationId';

      // Get existing cached messages
      final existingJson = prefs.getString(cacheKey);
      List<Map<String, dynamic>> cached = [];
      if (existingJson != null) {
        cached = List<Map<String, dynamic>>.from(json.decode(existingJson));
      }

      // Add new message (avoid duplicates)
      if (!cached.any((m) => m['id'] == message.id)) {
        cached.add(message.toMap());
        // Keep only last 100 messages per conversation to avoid storage bloat
        if (cached.length > 100) {
          cached = cached.sublist(cached.length - 100);
        }
        await prefs.setString(cacheKey, json.encode(cached));
        Logger.info('✅ Message cached locally: ${message.id}');
      }
    } catch (e) {
      Logger.warning('⚠️ Failed to cache message locally: $e');
    }
  }

  /// ✅ Add message to pending queue for retry
  void _addToPendingQueue(String conversationId, ChatMessage message) {
    if (!_pendingMessages.any((m) => m['messageId'] == message.id)) {
      _pendingMessages.add({
        'conversationId': conversationId,
        'messageId': message.id,
        'message': message.toMap(),
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
      Logger.info('📝 Message added to pending queue: ${message.id}');
    }
  }

  /// ✅ Load cached messages on startup
  Future<void> _loadCachedMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastConversationId = prefs.getString('last_conversation_id');

      if (lastConversationId != null) {
        final cacheKey = 'cached_messages_$lastConversationId';
        final cachedJson = prefs.getString(cacheKey);

        if (cachedJson != null) {
          final cached =
              List<Map<String, dynamic>>.from(json.decode(cachedJson));
          for (final msgData in cached) {
            try {
              final msg = ChatMessage.fromMap(msgData);
              if (!_messages.any((m) => m.id == msg.id)) {
                _messages.add(msg);
              }
            } catch (e) {
              Logger.warning('⚠️ Failed to parse cached message: $e');
            }
          }
          if (_messages.isNotEmpty) {
            _currentConversationId = lastConversationId;
            Logger.info('✅ Loaded ${_messages.length} cached messages');
            notifyListeners();
          }
        }
      }
    } catch (e) {
      Logger.warning('⚠️ Failed to load cached messages: $e');
    }
  }

  /// ✅ Retry pending messages when network returns
  Future<void> retryPendingMessages() async {
    if (_pendingMessages.isEmpty || _currentUserId == null) return;

    Logger.info('🔄 Retrying ${_pendingMessages.length} pending messages...');

    final toRetry = List<Map<String, dynamic>>.from(_pendingMessages);
    for (final pending in toRetry) {
      try {
        final messageDoc = _firestore
            .collection('users')
            .doc(_currentUserId)
            .collection('conversations')
            .doc(pending['conversationId'])
            .collection('messages')
            .doc(pending['messageId']);

        await messageDoc.set(pending['message']);
        _pendingMessages
            .removeWhere((m) => m['messageId'] == pending['messageId']);
        Logger.info('✅ Pending message saved: ${pending['messageId']}');
      } catch (e) {
        Logger.warning('⚠️ Failed to retry message: ${pending['messageId']}');
      }
    }
  }

  /// ✅ Save current conversation ID for restoration
  Future<void> saveCurrentConversationId() async {
    if (_currentConversationId.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_conversation_id', _currentConversationId);
    }
  }

  /// Get selected AI model (for streaming)
  String? get selectedModel => _aiModel;

  // ============================================================================
  // ✅ CHATGPT FEATURES: Edit Messages, Reactions, Favorites
  // ============================================================================

  /// Update an existing message's content (for Edit feature)
  Future<void> updateMessage(
    String conversationId,
    String messageId,
    String newContent,
  ) async {
    if (_currentUserId == null || !_saveChatHistory) return;

    try {
      // Update in Firestore
      await _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc(messageId)
          .update({'content': newContent});

      // Update in local state
      final index = _messages.indexWhere((msg) => msg.id == messageId);
      if (index != -1) {
        _messages[index] = _messages[index].copyWith(content: newContent);
        notifyListeners();
      }

      Logger.info('Message updated: $messageId');
    } catch (e) {
      Logger.error('Error updating message: $e');
      throw Exception('Failed to update message: $e');
    }
  }

  /// Delete all messages after a specific message (for Edit & Regenerate feature)
  Future<void> deleteMessagesAfter(
    String conversationId,
    String messageId,
  ) async {
    if (_currentUserId == null || !_saveChatHistory) return;

    try {
      // Get all messages in the conversation
      final messagesSnapshot = await _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .orderBy('timestamp')
          .get();

      // Find the index of the target message
      final messageDocs = messagesSnapshot.docs;
      final targetIndex = messageDocs.indexWhere((doc) => doc.id == messageId);

      if (targetIndex == -1) {
        Logger.warning('Message not found: $messageId');
        return;
      }

      // Delete all messages after the target message
      final batch = _firestore.batch();
      for (int i = targetIndex + 1; i < messageDocs.length; i++) {
        batch.delete(messageDocs[i].reference);
      }
      await batch.commit();

      // Update local state
      final messages = _messages.toList();
      final localIndex = messages.indexWhere((msg) => msg.id == messageId);
      if (localIndex != -1) {
        _messages = messages.sublist(0, localIndex + 1);
        notifyListeners();
      }

      Logger.info('Deleted messages after: $messageId');
    } catch (e) {
      Logger.error('Error deleting messages: $e');
      throw Exception('Failed to delete messages: $e');
    }
  }

  /// Add reaction to a message
  Future<void> addReaction(
    String conversationId,
    String messageId,
    String emoji,
  ) async {
    if (_currentUserId == null || !_saveChatHistory) return;

    try {
      await _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc(messageId)
          .update({
        'reactions': FieldValue.arrayUnion([emoji])
      });

      // Update local state
      final index = _messages.indexWhere((msg) => msg.id == messageId);
      if (index != -1) {
        final reactions = List<String>.from(_messages[index].reactions ?? []);
        reactions.add(emoji);
        _messages[index] = _messages[index].copyWith(reactions: reactions);
        notifyListeners();
      }

      Logger.info('Reaction added: $emoji to $messageId');
    } catch (e) {
      Logger.error('Error adding reaction: $e');
    }
  }

  /// Remove reaction from a message
  Future<void> removeReaction(
    String conversationId,
    String messageId,
    String emoji,
  ) async {
    if (_currentUserId == null || !_saveChatHistory) return;

    try {
      await _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc(messageId)
          .update({
        'reactions': FieldValue.arrayRemove([emoji])
      });

      // Update local state
      final index = _messages.indexWhere((msg) => msg.id == messageId);
      if (index != -1) {
        final reactions = List<String>.from(_messages[index].reactions ?? []);
        reactions.remove(emoji);
        _messages[index] = _messages[index].copyWith(reactions: reactions);
        notifyListeners();
      }

      Logger.info('Reaction removed: $emoji from $messageId');
    } catch (e) {
      Logger.error('Error removing reaction: $e');
    }
  }

  /// Toggle favorite status of a message
  Future<void> toggleFavorite(
    String conversationId,
    String messageId,
  ) async {
    if (_currentUserId == null || !_saveChatHistory) return;

    try {
      final index = _messages.indexWhere((msg) => msg.id == messageId);
      if (index == -1) return;

      final newFavoriteStatus = !(_messages[index].isFavorite ?? false);

      await _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc(messageId)
          .update({'isFavorite': newFavoriteStatus});

      // Update local state
      _messages[index] =
          _messages[index].copyWith(isFavorite: newFavoriteStatus);
      notifyListeners();

      Logger.info(
          'Favorite toggled: ${newFavoriteStatus ? "added" : "removed"} for $messageId');
    } catch (e) {
      Logger.error('Error toggling favorite: $e');
    }
  }

  /// Get all favorite messages across all conversations
  Future<List<ChatMessage>> getFavoriteMessages() async {
    if (_currentUserId == null) return [];

    try {
      final conversationsSnapshot = await _firestore
          .collection('users')
          .doc(_currentUserId)
          .collection('conversations')
          .get();

      final List<ChatMessage> favorites = [];

      for (final convDoc in conversationsSnapshot.docs) {
        final messagesSnapshot = await convDoc.reference
            .collection('messages')
            .where('isFavorite', isEqualTo: true)
            .orderBy('timestamp', descending: true)
            .get();

        for (final msgDoc in messagesSnapshot.docs) {
          favorites.add(ChatMessage.fromMap(msgDoc.data()));
        }
      }

      return favorites;
    } catch (e) {
      Logger.error('Error fetching favorite messages: $e');
      return [];
    }
  }

  // ============================================================================
  // ✅ CHATGPT FEATURES: Custom Instructions & User Preferences
  // ============================================================================

  /// Get user's custom instructions from Firestore
  Future<Map<String, String>> getCustomInstructions() async {
    if (_currentUserId == null) {
      return {
        'customInstructions': '',
        'aboutMe': '',
        'preferredStyle': '',
      };
    }

    try {
      final userDoc =
          await _firestore.collection('users').doc(_currentUserId).get();

      if (!userDoc.exists) {
        return {
          'customInstructions': '',
          'aboutMe': '',
          'preferredStyle': '',
        };
      }

      final preferences =
          userDoc.data()?['preferences'] as Map<String, dynamic>? ?? {};

      return {
        'customInstructions': preferences['customInstructions'] ?? '',
        'aboutMe': preferences['aboutMe'] ?? '',
        'preferredStyle': preferences['preferredStyle'] ?? '',
      };
    } catch (e) {
      Logger.error('Error fetching custom instructions: $e');
      return {
        'customInstructions': '',
        'aboutMe': '',
        'preferredStyle': '',
      };
    }
  }

  /// Save user's custom instructions to Firestore
  Future<void> saveCustomInstructions({
    String? customInstructions,
    String? aboutMe,
    String? preferredStyle,
  }) async {
    if (_currentUserId == null) return;

    try {
      final updateData = <String, dynamic>{};

      if (customInstructions != null) {
        updateData['preferences.customInstructions'] = customInstructions;
      }
      if (aboutMe != null) {
        updateData['preferences.aboutMe'] = aboutMe;
      }
      if (preferredStyle != null) {
        updateData['preferences.preferredStyle'] = preferredStyle;
      }

      await _firestore
          .collection('users')
          .doc(_currentUserId)
          .update(updateData);

      Logger.info('Custom instructions saved successfully');
    } catch (e) {
      Logger.error('Error saving custom instructions: $e');
      throw Exception('Failed to save custom instructions: $e');
    }
  }

  /// Dispose of all resources
  ///
  /// IMPORTANT: This method MUST be called when the provider is no longer
  /// needed to prevent memory leaks from active stream subscriptions.
  @override
  void dispose() {
    _authStateSubscription?.cancel();
    _authStateSubscription = null;
    Logger.debug('AITutorProvider: Disposed resources');
    super.dispose();
  }
}
