import 'dart:async';
import 'package:flutter/foundation.dart';
import '../config/environment_config.dart';
import 'chatgpt_service_v2.dart';
import '../providers/streaming_provider.dart';
import '../utils/logger.dart';
import 'user_preferences_service.dart';

/// Centralized streaming integration service
///
/// This service provides a unified interface for all streaming operations
/// across the FLAIRE application. It manages streaming state, error handling,
/// reconnection logic, and integrates with user preferences.
///
/// Features:
/// - Automatic reconnection on network failures
/// - User preference management (streaming on/off)
/// - Fallback to non-streaming responses
/// - Performance monitoring
/// - Resource cleanup
class StreamingIntegrationService {
  static final StreamingIntegrationService _instance =
      StreamingIntegrationService._internal();
  factory StreamingIntegrationService() => _instance;
  StreamingIntegrationService._internal();

  // Services
  late ChatGPTServiceV2 _chatGPTService;
  final UserPreferencesService _preferencesService = UserPreferencesService();
  bool _initialized = false;

  // Streaming state
  bool _streamingEnabled = true; // Default to enabled
  final Map<String, StreamingProvider> _activeStreams = {};

  // Reconnection settings
  static const int _maxReconnectAttempts = 3;
  static const Duration _reconnectDelay = Duration(seconds: 2);

  // Performance tracking
  final Map<String, DateTime> _streamStartTimes = {};
  final Map<String, int> _tokenCounts = {};

  /// Initialize the streaming service
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Initialize ChatGPT service
      _chatGPTService = ChatGPTServiceV2(
        apiKey: EnvironmentConfig.openAIApiKey,
      );

      // Load user preferences
      await _loadStreamingPreference();

      _initialized = true;
      Logger.info('StreamingIntegrationService initialized');
    } catch (e) {
      Logger.error('Failed to initialize streaming service', null, e, null);
      rethrow;
    }
  }

  /// Check if streaming is enabled
  bool get isStreamingEnabled => _streamingEnabled;

  /// Set streaming enabled/disabled
  Future<void> setStreamingEnabled(bool enabled) async {
    _streamingEnabled = enabled;
    await _saveStreamingPreference(enabled);
    Logger.info('Streaming ${enabled ? 'enabled' : 'disabled'}');
  }

  /// Stream chat response with automatic error recovery
  Stream<String> streamChatResponse({
    required String conversationId,
    required List<Map<String, dynamic>> messages,
    String? model,
    double temperature = 0.7,
    int? maxTokens,
    VoidCallback? onComplete,
    void Function(Object error)? onError,
  }) async* {
    // Check if streaming is enabled
    if (!_streamingEnabled) {
      // Fall back to non-streaming
      // Convert messages to expected type
      final stringMessages = messages
          .map((m) => m.map((k, v) => MapEntry(k, v.toString())))
          .toList();

      final result = await _chatGPTService.chatWithMessages(
        messages: stringMessages,
        model: model,
        temperature: temperature,
        maxTokens: maxTokens,
      );

      if (result.isSuccess) {
        yield result.data!;
        onComplete?.call();
      } else {
        onError?.call(Exception(result.errorMessage));
      }
      return;
    }

    // Start performance tracking
    _streamStartTimes[conversationId] = DateTime.now();
    _tokenCounts[conversationId] = 0;

    // Try streaming with retry logic
    int attempt = 0;
    while (attempt < _maxReconnectAttempts) {
      try {
        await for (final token in _chatGPTService.streamChat(
          messages: messages,
          model: model,
          temperature: temperature,
          maxTokens: maxTokens,
          onError: onError,
        )) {
          _tokenCounts[conversationId] =
              (_tokenCounts[conversationId] ?? 0) + 1;
          yield token;
        }

        // Success - log performance
        _logStreamingPerformance(conversationId);
        onComplete?.call();
        return;
      } catch (e) {
        attempt++;
        Logger.warning(
          'Streaming attempt $attempt/$_maxReconnectAttempts failed',
          null,
          e,
          null,
        );

        if (attempt >= _maxReconnectAttempts) {
          // Max retries reached - fall back to non-streaming
          Logger.error(
            'Streaming failed after $attempt attempts, falling back to non-streaming',
            null,
            e,
            null,
          );

          try {
            // Convert messages to expected type
            final stringMessages = messages
                .map((m) => m.map((k, v) => MapEntry(k, v.toString())))
                .toList();

            final result = await _chatGPTService.chatWithMessages(
              messages: stringMessages,
              model: model,
              temperature: temperature,
              maxTokens: maxTokens,
            );

            if (result.isSuccess) {
              yield result.data!;
              onComplete?.call();
            } else {
              onError?.call(Exception(result.errorMessage));
            }
          } catch (fallbackError) {
            onError?.call(fallbackError);
          }
          return;
        }

        // Wait before retry
        await Future.delayed(_reconnectDelay * attempt);
      }
    }
  }

  /// Stream course generation with progress updates
  Stream<String> streamCourseGeneration({
    required String conversationId,
    required String subject,
    required String difficulty,
    required int weeks,
    VoidCallback? onComplete,
    void Function(Object error)? onError,
  }) async* {
    if (!_streamingEnabled) {
      // Fall back to non-streaming - would need to implement in ChatGPTServiceV2
      onError?.call(Exception(
          'Streaming disabled, course generation not available in non-streaming mode'));
      return;
    }

    _streamStartTimes[conversationId] = DateTime.now();
    _tokenCounts[conversationId] = 0;

    int attempt = 0;
    while (attempt < _maxReconnectAttempts) {
      try {
        await for (final token in _chatGPTService.streamCourseGeneration(
          subject: subject,
          difficulty: difficulty,
          weeks: weeks,
          onError: onError,
        )) {
          _tokenCounts[conversationId] =
              (_tokenCounts[conversationId] ?? 0) + 1;
          yield token;
        }

        _logStreamingPerformance(conversationId);
        onComplete?.call();
        return;
      } catch (e) {
        attempt++;
        if (attempt >= _maxReconnectAttempts) {
          onError?.call(e);
          return;
        }
        await Future.delayed(_reconnectDelay * attempt);
      }
    }
  }

  /// Stream document analysis
  Stream<String> streamDocumentAnalysis({
    required String conversationId,
    required String documentText,
    required String analysisType,
    VoidCallback? onComplete,
    void Function(Object error)? onError,
  }) async* {
    if (!_streamingEnabled) {
      onError?.call(Exception('Streaming disabled'));
      return;
    }

    _streamStartTimes[conversationId] = DateTime.now();
    _tokenCounts[conversationId] = 0;

    int attempt = 0;
    while (attempt < _maxReconnectAttempts) {
      try {
        await for (final token in _chatGPTService.streamDocumentAnalysis(
          documentText: documentText,
          analysisType: analysisType,
          onError: onError,
        )) {
          _tokenCounts[conversationId] =
              (_tokenCounts[conversationId] ?? 0) + 1;
          yield token;
        }

        _logStreamingPerformance(conversationId);
        onComplete?.call();
        return;
      } catch (e) {
        attempt++;
        if (attempt >= _maxReconnectAttempts) {
          onError?.call(e);
          return;
        }
        await Future.delayed(_reconnectDelay * attempt);
      }
    }
  }

  /// Stream Socratic explanation
  Stream<String> streamSocraticExplanation({
    required String conversationId,
    required String question,
    required String context,
    List<Map<String, dynamic>>? previousMessages,
    VoidCallback? onComplete,
    void Function(Object error)? onError,
  }) async* {
    if (!_streamingEnabled) {
      onError?.call(Exception('Streaming disabled'));
      return;
    }

    _streamStartTimes[conversationId] = DateTime.now();
    _tokenCounts[conversationId] = 0;

    int attempt = 0;
    while (attempt < _maxReconnectAttempts) {
      try {
        await for (final token in _chatGPTService.streamSocraticExplanation(
          question: question,
          context: context,
          previousMessages: previousMessages,
          onError: onError,
        )) {
          _tokenCounts[conversationId] =
              (_tokenCounts[conversationId] ?? 0) + 1;
          yield token;
        }

        _logStreamingPerformance(conversationId);
        onComplete?.call();
        return;
      } catch (e) {
        attempt++;
        if (attempt >= _maxReconnectAttempts) {
          onError?.call(e);
          return;
        }
        await Future.delayed(_reconnectDelay * attempt);
      }
    }
  }

  /// Stream quiz generation
  Stream<String> streamQuizGeneration({
    required String conversationId,
    required String topic,
    required int questionCount,
    required String difficulty,
    VoidCallback? onComplete,
    void Function(Object error)? onError,
  }) async* {
    if (!_streamingEnabled) {
      onError?.call(Exception('Streaming disabled'));
      return;
    }

    _streamStartTimes[conversationId] = DateTime.now();
    _tokenCounts[conversationId] = 0;

    int attempt = 0;
    while (attempt < _maxReconnectAttempts) {
      try {
        await for (final token in _chatGPTService.streamQuizGeneration(
          topic: topic,
          questionCount: questionCount,
          difficulty: difficulty,
          onError: onError,
        )) {
          _tokenCounts[conversationId] =
              (_tokenCounts[conversationId] ?? 0) + 1;
          yield token;
        }

        _logStreamingPerformance(conversationId);
        onComplete?.call();
        return;
      } catch (e) {
        attempt++;
        if (attempt >= _maxReconnectAttempts) {
          onError?.call(e);
          return;
        }
        await Future.delayed(_reconnectDelay * attempt);
      }
    }
  }

  /// Cancel a specific streaming operation
  void cancelStream(String conversationId) {
    final provider = _activeStreams[conversationId];
    if (provider != null) {
      provider.cancelStreaming();
      _activeStreams.remove(conversationId);
      _cleanupStreamTracking(conversationId);
    }
  }

  /// Cancel all active streams
  void cancelAllStreams() {
    for (final provider in _activeStreams.values) {
      provider.cancelStreaming();
    }
    _activeStreams.clear();
    _streamStartTimes.clear();
    _tokenCounts.clear();
    _chatGPTService.cancelAllStreaming();
  }

  /// Get streaming statistics
  Map<String, dynamic> getStreamingStats(String conversationId) {
    final startTime = _streamStartTimes[conversationId];
    final tokenCount = _tokenCounts[conversationId] ?? 0;

    if (startTime == null) {
      return {};
    }

    final duration = DateTime.now().difference(startTime);
    final tokensPerSecond = tokenCount / duration.inSeconds.clamp(1, 9999);

    return {
      'conversationId': conversationId,
      'tokenCount': tokenCount,
      'duration': duration.inMilliseconds,
      'tokensPerSecond': tokensPerSecond.toStringAsFixed(2),
    };
  }

  /// Load streaming preference from storage
  Future<void> _loadStreamingPreference() async {
    try {
      _streamingEnabled = _preferencesService.streamingEnabled;
      Logger.info('Loaded streaming preference: $_streamingEnabled');
    } catch (e) {
      Logger.error('Failed to load streaming preference', null, e, null);
      _streamingEnabled = true; // Default to enabled
    }
  }

  /// Save streaming preference to storage
  Future<void> _saveStreamingPreference(bool enabled) async {
    try {
      await _preferencesService.setStreamingEnabled(enabled);
      Logger.info('Streaming preference saved: $enabled');
    } catch (e) {
      Logger.error('Failed to save streaming preference', null, e, null);
    }
  }

  /// Log streaming performance metrics
  void _logStreamingPerformance(String conversationId) {
    final stats = getStreamingStats(conversationId);
    if (stats.isNotEmpty) {
      Logger.info('Streaming performance: ${stats.toString()}');
    }
    _cleanupStreamTracking(conversationId);
  }

  /// Clean up tracking data for a conversation
  void _cleanupStreamTracking(String conversationId) {
    _streamStartTimes.remove(conversationId);
    _tokenCounts.remove(conversationId);
  }

  /// Dispose of resources
  void dispose() {
    cancelAllStreams();
    _chatGPTService.dispose();
    _initialized = false;
  }
}
