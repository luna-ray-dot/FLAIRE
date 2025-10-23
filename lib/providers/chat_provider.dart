import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/integration_service.dart';
import '../services/chatgpt_service_v2.dart';
import '../core/result/result.dart';
import 'streaming_provider.dart';

/// Chat provider for managing AI tutor conversations
class ChatProvider extends ChangeNotifier {
  ChatProvider({required IntegrationService integrationService})
      : _integrationService = integrationService;
  final IntegrationService _integrationService;

  List<Map<String, dynamic>> _chatHistory = [];
  bool _isLoading = false;
  String? _error;
  bool _isTyping = false;

  // Streaming support (Week 2 Day 6)
  bool _streamingEnabled = false;
  final StreamingProvider _streamingProvider = StreamingProvider();

  // Getters
  List<Map<String, dynamic>> get messages => _chatHistory;
  List<Map<String, dynamic>> get chatHistory => _chatHistory;
  bool get isLoading => _isLoading;
  bool get isTyping => _isTyping;
  String? get error => _error;

  // Streaming getters
  bool get streamingEnabled => _streamingEnabled;
  StreamingProvider get streamingProvider => _streamingProvider;
  bool get isStreaming => _streamingProvider.isStreaming;

  /// Send message to AI tutor
  Future<Result<String>> sendMessage(String message) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _integrationService.chatWithTutor(
        message: message,
        context: 'general',
      );

      if (result.isSuccess) {
        _chatHistory.add({
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'message': message,
          'response': result.data!['response'],
          'timestamp': DateTime.now().toIso8601String(),
          'isUser': true,
        });
        return Result.success(result.data!['response'] ?? '');
      } else {
        _error = result.errorMessage;
        return Result.error(result.errorMessage!);
      }
    } catch (e) {
      _error = e.toString();
      return Result.error(e.toString());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Send message to AI tutor (legacy method)
  Future<Result<String>> sendMessageLegacy({
    required String message,
    required String currentTopic,
  }) async {
    _setLoading(true);
    _setTyping(true);

    try {
      final result = await _integrationService.chatWithTutor(
        message: message,
        context: currentTopic,
      );

      if (result.isSuccess) {
        final response = result.data!['response']?.toString() ?? '';

        // Add user message to history
        _chatHistory.add({
          'role': 'user',
          'content': message,
          'timestamp': DateTime.now(),
        });

        // Add AI response to history
        _chatHistory.add({
          'role': 'assistant',
          'content': response,
          'timestamp': DateTime.now(),
        });

        _error = null;
        return Result.success(response);
      } else {
        _error = result.errorMessage;
        return Result.error(result.errorMessage ?? 'Failed to send message');
      }
    } catch (e) {
      _error = e.toString();
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
      _setTyping(false);
    }
  }

  /// Clear chat history
  void clearChatHistory() {
    _chatHistory.clear();
    notifyListeners();
  }

  /// Load chat history
  Future<void> loadChatHistory() async {
    _setLoading(true);
    try {
      final result = await _integrationService.getChatHistory();
      if (result.isSuccess) {
        _chatHistory = result.data ?? [];
        _error = null;
      } else {
        _error = result.errorMessage;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  /// Export chat history
  Future<Result<String>> exportChatHistory() async {
    _setLoading(true);
    try {
      final result = await _integrationService.exportChatHistory();
      if (result.isError) {
        return Result.error(result.errorMessage!);
      }
      // Convert map to JSON string
      final jsonString = jsonEncode(result.data);
      return Result.success(jsonString);
    } catch (e) {
      return Result.error(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setTyping(bool typing) {
    _isTyping = typing;
    notifyListeners();
  }

  /// Clear chat history (alias for clearChatHistory)
  void clearChat() {
    clearChatHistory();
  }

  /// Retry last message
  void retryMessage(Map<String, dynamic> message) {
    // Implementation for retrying a message
    sendMessage(message['message'] ?? '');
  }

  // ============================================================================
  // STREAMING SUPPORT (NEW - Week 2 Day 6)
  // ============================================================================

  /// Toggle streaming mode on/off
  void setStreamingEnabled(bool enabled) {
    _streamingEnabled = enabled;
    notifyListeners();
  }

  /// Send message with streaming response
  ///
  /// Uses real-time streaming for AI responses with <100ms first token latency.
  /// The streaming state is managed by the internal StreamingProvider.
  ///
  /// Usage:
  /// ```dart
  /// await chatProvider.sendMessageStreaming(
  ///   message: 'Explain quantum computing',
  ///   chatGPTService: service,
  /// );
  ///
  /// // Listen to streaming updates
  /// chatProvider.streamingProvider.addListener(() {
  ///   print(chatProvider.streamingProvider.accumulatedText);
  /// });
  /// ```
  Future<void> sendMessageStreaming({
    required String message,
    required ChatGPTServiceV2 chatGPTService,
    String? context,
  }) async {
    _setLoading(true);
    _error = null;

    // Add user message to history
    final userMessage = {
      'role': 'user',
      'content': message,
      'timestamp': DateTime.now(),
    };
    _chatHistory.add(userMessage);
    notifyListeners();

    try {
      // Prepare messages for API
      final messages = _chatHistory
          .map((msg) => {
                'role': msg['role'],
                'content': msg['content'],
              })
          .toList();

      // Start streaming
      _streamingProvider.startStreaming(
        stream: chatGPTService.streamRequest(messages: messages),
        onComplete: () {
          // Add AI response to history after streaming completes
          _chatHistory.add({
            'role': 'assistant',
            'content': _streamingProvider.accumulatedText,
            'timestamp': DateTime.now(),
          });
          _setLoading(false);
          notifyListeners();
        },
        onError: (error) {
          _error = error.toString();
          _setLoading(false);
          notifyListeners();
        },
      );
    } catch (e) {
      _error = e.toString();
      _setLoading(false);
      notifyListeners();
    }
  }

  /// Cancel current streaming operation
  void cancelStreaming() {
    _streamingProvider.cancelStreaming();
    _setLoading(false);
  }

  @override
  void dispose() {
    _streamingProvider.dispose();
    super.dispose();
  }
}
