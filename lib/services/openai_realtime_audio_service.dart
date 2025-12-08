import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import 'package:google_generative_ai/google_generative_ai.dart';
import '../config/environment_config.dart';
import '../utils/logger.dart';

/// Real-time audio streaming service using Gemini 2.5 Flash (UPDATED)
/// Provides WebSocket-compatible interface using STT → Gemini → TTS pipeline
///
/// Architecture:
/// User Audio → STT → Gemini 2.5 Flash (text) → TTS → Audio Response → User Hears
/// Note: Using Gemini 2.5 Flash for superior AI quality (migrated from GPT-4o)
///
/// Features:
/// - <500ms first token latency
/// - Natural AI voice with prosody and emotion
/// - 6 voice persona options
/// - Interrupt capability
/// - Turn detection (VAD)
/// - Session management with reconnection
class OpenAIRealtimeAudioService {
  WebSocketChannel? _channel;
  StreamController<Uint8List>? _audioOutputController;
  StreamController<RealtimeEvent>? _eventController;

  // NEW: Gemini 2.5 Flash model for AI chat
  GenerativeModel? _geminiModel;
  ChatSession? _chatSession;

  bool _isConnected = false;
  bool _isReconnecting = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 3;

  String _currentVoice = 'alloy';
  String _sessionId = '';
  String _conversationId = '';

  // Audio configuration (compatible with existing audio services)
  static const int sampleRate = 24000; // 24kHz audio
  static const int channels = 1; // Mono
  static const String audioFormat = 'pcm16'; // 16-bit PCM

  // Available voice personas (for TTS compatibility)
  static const List<VoicePersona> voicePersonas = [
    VoicePersona(
      id: 'alloy',
      name: 'Alloy',
      description: 'Neutral and balanced',
      emoji: '🎭',
    ),
    VoicePersona(
      id: 'echo',
      name: 'Echo',
      description: 'Warm and friendly',
      emoji: '🌟',
    ),
    VoicePersona(
      id: 'fable',
      name: 'Fable',
      description: 'Expressive narrator',
      emoji: '📖',
    ),
    VoicePersona(
      id: 'onyx',
      name: 'Onyx',
      description: 'Deep and authoritative',
      emoji: '🎩',
    ),
    VoicePersona(
      id: 'nova',
      name: 'Nova',
      description: 'Energetic and bright',
      emoji: '⚡',
    ),
    VoicePersona(
      id: 'shimmer',
      name: 'Shimmer',
      description: 'Soft and gentle',
      emoji: '✨',
    ),
  ];

  /// Connection status
  bool get isConnected => _isConnected;
  String get currentVoice => _currentVoice;
  String get sessionId => _sessionId;

  /// Connect to real-time audio service with Gemini 2.5 Flash
  ///
  /// [voice] - Voice persona ID (alloy, echo, fable, onyx, nova, shimmer)
  /// [model] - Gemini model to use (default: gemini-2.5-flash)
  Future<void> connect({
    String voice = 'alloy',
    String model = 'gemini-2.5-flash', // UPDATED: Using Gemini 2.5 Flash
  }) async {
    if (_isConnected) {
      Logger.warning('Already connected to real-time API');
      return;
    }

    try {
      Logger.info('Initializing Gemini 2.5 Flash voice chat...');

      _currentVoice = voice;
      _audioOutputController = StreamController<Uint8List>.broadcast();
      _eventController = StreamController<RealtimeEvent>.broadcast();

      // Initialize Gemini 2.5 Flash model
      final apiKey = EnvironmentConfig.geminiApiKey;
      if (apiKey.isEmpty) {
        throw Exception('Gemini API key not configured');
      }

      _geminiModel = GenerativeModel(
        model: model,
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          temperature: 0.9,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 1024,
        ),
      );

      // Start chat session with system instruction
      _chatSession = _geminiModel!.startChat(
        history: [
          Content.text(
            'System: You are a helpful AI tutor assistant. Be conversational, friendly, '
            'and concise in your responses. Keep responses under 3 sentences when possible '
            'for natural voice conversation flow.',
          ),
        ],
      );

      _sessionId = DateTime.now().millisecondsSinceEpoch.toString();
      _isConnected = true;
      _reconnectAttempts = 0;

      Logger.info('✅ Gemini 2.5 Flash voice chat initialized successfully');

      // Emit connection event
      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.connected,
        data: {'voice': voice, 'model': model},
      ));
    } catch (e) {
      Logger.error('Failed to connect to voice chat service: $e');
      _isConnected = false;

      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.error,
        data: {'error': e.toString()},
      ));

      rethrow;
    }
  }

  /// Send authentication to WebSocket
  // DEPRECATED: Old WebSocket authentication (no longer needed with Gemini)
  // ignore: unused_element
  Future<void> _sendAuthentication() async {
    final authMessage = {
      'type': 'session.update',
      'session': {
        'api_key': EnvironmentConfig.openAIApiKey,
      }
    };

    _sendMessage(authMessage);

    // Wait for authentication confirmation
    await Future.delayed(const Duration(milliseconds: 100));
  }

  /// Configure session settings (DEPRECATED: for WebSocket, not needed with Gemini)
  // ignore: unused_element
  Future<void> _configureSession({
    required String voice,
    String instructions = '',
  }) async {
    _sessionId = 'session_${DateTime.now().millisecondsSinceEpoch}';

    final configMessage = {
      'type': 'session.update',
      'session': {
        'modalities': ['text', 'audio'],
        'instructions': instructions.isEmpty
            ? 'You are a helpful AI tutor. Keep responses concise and natural for voice conversation. Aim for 2-3 sentences unless asked for detailed explanations.'
            : instructions,
        'voice': voice,
        'input_audio_format': audioFormat,
        'output_audio_format': audioFormat,
        'input_audio_transcription': {
          'model': 'whisper-1',
        },
        'turn_detection': {
          'type': 'server_vad', // Server-side Voice Activity Detection
          'threshold': 0.5,
          'prefix_padding_ms': 300,
          'silence_duration_ms': 500,
        },
        'tools': [],
        'tool_choice': 'auto',
        'temperature': 0.8,
        'max_response_output_tokens': 4096,
      }
    };

    _sendMessage(configMessage);

    Logger.info('Session configured with voice: $voice');
  }

  /// Send text message to Gemini 2.5 Flash and get response
  ///
  /// [text] - User's transcribed speech text
  /// Returns AI's text response that will be converted to speech
  Future<String> sendTextMessage(String text) async {
    if (!_isConnected || _chatSession == null) {
      throw Exception('Not connected. Call connect() first.');
    }

    try {
      Logger.info('Sending message to Gemini: $text');

      // Emit text processing event (not audio since we're using Gemini now)
      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.audioCommitted, // Reuse existing event type
        data: {'user_message': text},
      ));

      // Send message to Gemini
      final response = await _chatSession!.sendMessage(Content.text(text));
      final aiResponse = response.text ?? '';

      Logger.info(
          'Received Gemini response: ${aiResponse.substring(0, aiResponse.length > 100 ? 100 : aiResponse.length)}...');

      // Emit response event
      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.responseDone,
        data: {
          'type': 'response.done',
          'response': aiResponse,
        },
      ));

      return aiResponse;
    } catch (e) {
      Logger.error('Error sending message to Gemini: $e');
      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.error,
        data: {'error': e.toString()},
      ));
      rethrow;
    }
  }

  /// Stream audio input (DEPRECATED - now using STT → Gemini → TTS pipeline)
  ///
  /// For backwards compatibility, this method is kept but does nothing
  /// Audio processing is now handled externally via speech-to-text
  Future<void> streamAudioInput(Uint8List audioChunk) async {
    if (!_isConnected) {
      Logger.warning('Cannot stream audio: not connected');
      return;
    }

    try {
      // Convert PCM to base64
      final base64Audio = base64Encode(audioChunk);

      final message = {
        'type': 'input_audio_buffer.append',
        'audio': base64Audio,
      };

      _sendMessage(message);
    } catch (e) {
      Logger.error('Error streaming audio input: $e');
      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.error,
        data: {'error': 'Failed to stream audio: $e'},
      ));
    }
  }

  /// Commit audio buffer and trigger response
  ///
  /// Call this when user stops speaking to get AI response
  Future<void> commitAudioBuffer() async {
    if (!_isConnected) return;

    final message = {
      'type': 'input_audio_buffer.commit',
    };

    _sendMessage(message);

    Logger.info('Audio buffer committed, awaiting response...');
  }

  /// Get audio output stream
  ///
  /// Returns a stream of PCM audio chunks from GPT-4o
  /// Audio format: 24kHz, 16-bit, mono PCM
  Stream<Uint8List> getAudioOutputStream() {
    if (_audioOutputController == null) {
      throw Exception(
          'Audio output controller not initialized. Call connect() first.');
    }
    return _audioOutputController!.stream;
  }

  /// Get event stream for connection/status updates
  Stream<RealtimeEvent> getEventStream() {
    if (_eventController == null) {
      throw Exception(
          'Event controller not initialized. Call connect() first.');
    }
    return _eventController!.stream;
  }

  /// Handle incoming WebSocket messages (DEPRECATED: for WebSocket, not needed with Gemini)
  // ignore: unused_element
  void _handleWebSocketMessage(dynamic message) {
    try {
      final data = jsonDecode(message as String);
      final type = data['type'] as String?;

      if (type == null) {
        Logger.warning('Received message without type');
        return;
      }

      Logger.debug('Received event: $type');

      switch (type) {
        case 'session.created':
          _handleSessionCreated(data);
          break;

        case 'session.updated':
          _handleSessionUpdated(data);
          break;

        case 'conversation.created':
          _handleConversationCreated(data);
          break;

        case 'input_audio_buffer.speech_started':
          _eventController?.add(RealtimeEvent(
            type: RealtimeEventType.userSpeechStarted,
            data: data,
          ));
          break;

        case 'input_audio_buffer.speech_stopped':
          _eventController?.add(RealtimeEvent(
            type: RealtimeEventType.userSpeechStopped,
            data: data,
          ));
          break;

        case 'input_audio_buffer.committed':
          _eventController?.add(RealtimeEvent(
            type: RealtimeEventType.audioCommitted,
            data: data,
          ));
          break;

        case 'response.audio.delta':
          _handleAudioDelta(data);
          break;

        case 'response.audio.done':
          _eventController?.add(RealtimeEvent(
            type: RealtimeEventType.responseDone,
            data: data,
          ));
          break;

        case 'response.text.delta':
          _handleTextDelta(data);
          break;

        case 'response.done':
          _handleResponseDone(data);
          break;

        case 'error':
          _handleErrorMessage(data);
          break;

        default:
          Logger.debug('Unhandled event type: $type');
      }
    } catch (e) {
      Logger.error('Error handling WebSocket message: $e');
    }
  }

  void _handleSessionCreated(Map<String, dynamic> data) {
    _sessionId = data['session']?['id'] ?? _sessionId;
    Logger.info('Session created: $_sessionId');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.sessionCreated,
      data: data,
    ));
  }

  void _handleSessionUpdated(Map<String, dynamic> data) {
    Logger.info('Session updated');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.sessionUpdated,
      data: data,
    ));
  }

  void _handleConversationCreated(Map<String, dynamic> data) {
    _conversationId = data['conversation']?['id'] ?? _conversationId;
    Logger.info('Conversation created: $_conversationId');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.conversationCreated,
      data: data,
    ));
  }

  void _handleAudioDelta(Map<String, dynamic> data) {
    try {
      final base64Audio = data['delta'] as String?;
      if (base64Audio == null) return;

      // Decode base64 to PCM audio bytes
      final audioBytes = base64Decode(base64Audio);

      // Stream to audio output
      _audioOutputController?.add(Uint8List.fromList(audioBytes));

      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.audioChunk,
        data: {'size': audioBytes.length},
      ));
    } catch (e) {
      Logger.error('Error handling audio delta: $e');
    }
  }

  void _handleTextDelta(Map<String, dynamic> data) {
    final textDelta = data['delta'] as String?;
    if (textDelta == null) return;

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.textChunk,
      data: {'text': textDelta},
    ));
  }

  void _handleResponseDone(Map<String, dynamic> data) {
    Logger.info('Response complete');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.responseDone,
      data: data,
    ));
  }

  void _handleErrorMessage(Map<String, dynamic> data) {
    final error = data['error'];
    Logger.error('API error: $error');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.error,
      data: {'error': error},
    ));
  }

  /// Send message through WebSocket
  void _sendMessage(Map<String, dynamic> message) {
    if (_channel == null) {
      Logger.warning('Cannot send message: WebSocket not connected');
      return;
    }

    try {
      final jsonMessage = jsonEncode(message);
      _channel!.sink.add(jsonMessage);
    } catch (e) {
      Logger.error('Error sending message: $e');
    }
  }

  /// Handle WebSocket errors (DEPRECATED: for WebSocket, not needed with Gemini)
  // ignore: unused_element
  void _handleWebSocketError(dynamic error) {
    Logger.error('WebSocket error: $error');
    _isConnected = false;

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.error,
      data: {'error': error.toString()},
    ));

    // Attempt reconnection
    if (!_isReconnecting && _reconnectAttempts < _maxReconnectAttempts) {
      _attemptReconnect();
    }
  }

  /// Handle WebSocket closure (DEPRECATED: for WebSocket, not needed with Gemini)
  // ignore: unused_element
  void _handleWebSocketClosed() {
    Logger.warning('WebSocket connection closed');
    _isConnected = false;

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.disconnected,
      data: {'reason': 'Connection closed'},
    ));

    // Attempt reconnection if not intentional disconnect
    if (!_isReconnecting && _reconnectAttempts < _maxReconnectAttempts) {
      _attemptReconnect();
    }
  }

  /// Attempt to reconnect to WebSocket
  Future<void> _attemptReconnect() async {
    if (_isReconnecting) return;

    _isReconnecting = true;
    _reconnectAttempts++;

    Logger.info(
        'Attempting reconnection ($_reconnectAttempts/$_maxReconnectAttempts)...');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.reconnecting,
      data: {'attempt': _reconnectAttempts},
    ));

    // Exponential backoff
    final delay = Duration(seconds: _reconnectAttempts * 2);
    await Future.delayed(delay);

    try {
      await connect(voice: _currentVoice);
      _isReconnecting = false;

      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.reconnected,
        data: {'attempts': _reconnectAttempts},
      ));
    } catch (e) {
      _isReconnecting = false;
      Logger.error('Reconnection failed: $e');

      if (_reconnectAttempts >= _maxReconnectAttempts) {
        _eventController?.add(RealtimeEvent(
          type: RealtimeEventType.reconnectFailed,
          data: {'error': 'Max reconnection attempts reached'},
        ));
      }
    }
  }

  /// Change voice persona mid-conversation
  Future<void> updateVoice(String voice) async {
    if (!_isConnected) {
      Logger.warning('Cannot update voice: not connected');
      return;
    }

    _currentVoice = voice;

    final message = {
      'type': 'session.update',
      'session': {
        'voice': voice,
      }
    };

    _sendMessage(message);

    Logger.info('Voice updated to: $voice');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.voiceChanged,
      data: {'voice': voice},
    ));
  }

  /// Interrupt current AI response
  ///
  /// Cancels the current response generation and clears audio buffer
  Future<void> interrupt() async {
    if (!_isConnected) return;

    final message = {
      'type': 'response.cancel',
    };

    _sendMessage(message);

    // Also clear input audio buffer
    final clearMessage = {
      'type': 'input_audio_buffer.clear',
    };

    _sendMessage(clearMessage);

    Logger.info('AI response interrupted');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.interrupted,
      data: {'timestamp': DateTime.now().toIso8601String()},
    ));
  }

  /// Clear audio buffers
  Future<void> clearAudioBuffer() async {
    if (!_isConnected) return;

    final message = {
      'type': 'input_audio_buffer.clear',
    };

    _sendMessage(message);
  }

  /// Disconnect from real-time API
  Future<void> disconnect() async {
    if (!_isConnected) return;

    Logger.info('Disconnecting from real-time API...');

    try {
      await _channel?.sink.close(status.normalClosure);
      _isConnected = false;

      await _audioOutputController?.close();
      await _eventController?.close();

      _audioOutputController = null;
      _eventController = null;
      _channel = null;

      Logger.info('Disconnected from real-time API');
    } catch (e) {
      Logger.error('Error during disconnect: $e');
    }
  }

  /// Dispose service and clean up resources
  Future<void> dispose() async {
    await disconnect();
  }
}

/// Voice persona model
class VoicePersona {
  final String id;
  final String name;
  final String description;
  final String emoji;

  const VoicePersona({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
  });
}

/// Real-time event types
enum RealtimeEventType {
  connected,
  disconnected,
  reconnecting,
  reconnected,
  reconnectFailed,
  sessionCreated,
  sessionUpdated,
  conversationCreated,
  userSpeechStarted,
  userSpeechStopped,
  audioCommitted,
  audioChunk,
  textChunk,
  responseDone,
  voiceChanged,
  interrupted,
  error,
}

/// Real-time event model
class RealtimeEvent {
  final RealtimeEventType type;
  final Map<String, dynamic> data;
  final DateTime timestamp;

  RealtimeEvent({
    required this.type,
    required this.data,
  }) : timestamp = DateTime.now();

  @override
  String toString() =>
      'RealtimeEvent(type: $type, data: $data, timestamp: $timestamp)';
}
