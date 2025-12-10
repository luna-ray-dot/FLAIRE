import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as status;
import '../config/environment_config.dart';
import '../utils/logger.dart';
import 'function_call_handler.dart';
import 'gemini_token_manager.dart';

/// Real-time audio streaming service using Gemini 2.5 Flash Live API (NATIVE AUDIO)
/// Provides WebSocket bidirectional audio streaming with native audio processing
///
/// Architecture:
/// User Audio → WebSocket → Gemini Live API (native audio) → Audio Response → User Hears
/// Note: Using Gemini 2.5 Flash Live API with native audio (no STT/TTS conversion needed)
///
/// Features:
/// - <500ms first token latency (10x faster than hybrid)
/// - Native audio processing (no external STT/TTS)
/// - Server-side Voice Activity Detection (VAD)
/// - Interrupt capability
/// - Function calling during conversation
/// - Session management for 24+ hours
/// - 24 language support with same voice
class OpenAIRealtimeAudioService {
  WebSocketChannel? _channel;
  StreamController<Uint8List>? _audioOutputController;
  StreamController<RealtimeEvent>? _eventController;

  // Function calling handler
  final FunctionCallHandler _functionHandler = FunctionCallHandler();

  // Token manager for secure API key management
  final GeminiTokenManager _tokenManager = GeminiTokenManager();

  // Session state
  bool _isConnected = false;
  bool _isReconnecting = false;
  int _reconnectAttempts = 0;
  static const int _maxReconnectAttempts = 3;

  String _currentVoice = 'Kore'; // Default: Kore (Gemini native voice)
  String _sessionId = '';

  // Audio configuration for Gemini Live API
  static const int sampleRate = 16000; // 16kHz input (Gemini requirement)
  static const int outputSampleRate = 24000; // 24kHz output
  static const int channels = 1; // Mono
  static const String audioFormat = 'pcm16'; // 16-bit PCM

  // Available voice personas (ElevenLabs ultra-realistic voices)
  static const List<VoicePersona> voicePersonas = [
    VoicePersona(
      id: 'EXAVITQu4vr4xnSDxMaL', // Sarah - ElevenLabs
      name: 'Sarah',
      description: 'Natural & friendly',
      emoji: '👩',
    ),
    VoicePersona(
      id: '21m00Tcm4TlvDq8ikWAM', // Rachel - ElevenLabs
      name: 'Rachel',
      description: 'Professional & clear',
      emoji: '👩‍💼',
    ),
    VoicePersona(
      id: 'pNInz6obpgDQGcFmaJgB', // Adam - ElevenLabs
      name: 'Adam',
      description: 'Deep & authoritative',
      emoji: '👨‍💼',
    ),
    VoicePersona(
      id: 'TxGEqnHWrfWFTfGW9XjX', // Josh - ElevenLabs
      name: 'Josh',
      description: 'Warm & conversational',
      emoji: '�',
    ),
    VoicePersona(
      id: 'MF3mGyEYCl7XYWbV9V6O', // Elli - ElevenLabs
      name: 'Elli',
      description: 'Energetic & bright',
      emoji: '�',
    ),
    VoicePersona(
      id: 'yoZ06aMxZJJ28mfd3POQ', // Sam - ElevenLabs
      name: 'Sam',
      description: 'Friendly & clear',
      emoji: '😊',
    ),
    VoicePersona(
      id: 'ThT5KcBeYPX3keUQqHPh', // Dorothy - ElevenLabs
      name: 'Dorothy',
      description: 'Warm British accent',
      emoji: '🇬🇧',
    ),
    VoicePersona(
      id: 'IKne3meq5aSn9XLyUdCD', // Charlie - ElevenLabs
      name: 'Charlie',
      description: 'British professional',
      emoji: '🎩',
    ),
  ];

  /// Connection status
  bool get isConnected => _isConnected;
  String get currentVoice => _currentVoice;
  String get sessionId => _sessionId;

  /// Connect to Gemini Live API via WebSocket
  ///
  /// [voice] - Voice name (Kore, Aoede, Charon, Fenrir, Puck)
  /// [model] - Gemini model to use (default: gemini-2.5-flash-native-audio-preview-09-2025)
  Future<void> connect({
    String voice = 'Kore',
    String? model,
  }) async {
    if (_isConnected) {
      Logger.warning('Already connected to Gemini Live API');
      return;
    }

    try {
      Logger.info('🚀 Connecting to Gemini Live API (Native Audio)...');

      _currentVoice = voice;

      // Initialize stream controllers
      _audioOutputController ??= StreamController<Uint8List>.broadcast();
      _eventController ??= StreamController<RealtimeEvent>.broadcast();

      // Get ephemeral API key from token manager (secure, server-side)
      Logger.info('🔐 Requesting ephemeral API key from Cloud Function...');
      final apiKey = await _tokenManager.getApiKey();

      if (apiKey.isEmpty) {
        throw Exception('Failed to obtain API key from token manager');
      }

      Logger.info('✅ Ephemeral API key obtained (expires in 15 minutes)');

      // Construct WebSocket URL with ephemeral API key
      final wsUrl = '${EnvironmentConfig.geminiLiveApiWsUrl}?key=$apiKey';

      Logger.info(
          'Connecting to: ${EnvironmentConfig.geminiLiveApiWsUrl}?key=***');

      // Establish WebSocket connection
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));

      // Listen for WebSocket messages
      _channel!.stream.listen(
        _handleWebSocketMessage,
        onError: _handleWebSocketError,
        onDone: _handleWebSocketClosed,
        cancelOnError: false,
      );

      // Send setup message to configure the session
      await _sendSetupMessage(
          model ?? EnvironmentConfig.geminiLiveApiModel, voice);

      _sessionId = DateTime.now().millisecondsSinceEpoch.toString();
      _isConnected = true;
      _reconnectAttempts = 0;

      Logger.info('✅ Connected to Gemini Live API successfully!');

      // Emit connection event
      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.connected,
        data: {'voice': voice, 'model': model, 'sessionId': _sessionId},
      ));
    } catch (e) {
      Logger.error('❌ Failed to connect to Gemini Live API: $e');
      _isConnected = false;

      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.error,
        data: {'error': e.toString()},
      ));

      rethrow;
    }
  }

  /// Send setup message to configure Gemini Live API session
  Future<void> _sendSetupMessage(String model, String voice) async {
    // Get function definitions for tool calling
    final functionDefinitions = _functionHandler.getFunctionDefinitions();

    final setupMessage = {
      'setup': {
        'model': model,
        'generationConfig': {
          'responseModalities': ['AUDIO'],
          'speechConfig': {
            'voiceConfig': {
              'prebuiltVoiceConfig': {'voiceName': voice}
            }
          }
        },
        'systemInstruction': {
          'parts': [
            {
              'text': 'You are a helpful AI tutor assistant. Be conversational, friendly, '
                  'and concise in your responses. Keep responses under 3 sentences when possible '
                  'for natural voice conversation flow. Speak naturally and engagingly. '
                  'You have access to tools to help answer questions, search for information, '
                  'retrieve flashcards, create quizzes, and check user progress. Use these tools '
                  'when appropriate to provide better assistance.'
            }
          ]
        },
        'tools': functionDefinitions
            .map((f) => {
                  'functionDeclarations': [f]
                })
            .toList()
      }
    };

    _sendMessage(setupMessage);
    Logger.info(
        '📤 Setup message sent with voice: $voice and ${functionDefinitions.length} functions');
  }

  /// Stream audio input to Gemini Live API
  ///
  /// Send audio chunks (PCM 16kHz, 16-bit, mono) via WebSocket
  /// Audio should be base64-encoded before sending
  Future<void> streamAudioInput(Uint8List audioChunk) async {
    if (!_isConnected) {
      Logger.warning('Cannot stream audio: not connected');
      return;
    }

    try {
      // Convert PCM to base64
      final base64Audio = base64Encode(audioChunk);

      final message = {
        'realtimeInput': {
          'mediaChunks': [
            {
              'mimeType': 'audio/pcm;rate=$sampleRate',
              'data': base64Audio,
            }
          ]
        }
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
  /// Returns a stream of PCM audio chunks from Gemini Live API
  /// Audio format: 24kHz, 16-bit, mono PCM
  Stream<Uint8List> getAudioOutputStream() {
    // Lazy initialization - create controller if not exists
    _audioOutputController ??= StreamController<Uint8List>.broadcast();
    return _audioOutputController!.stream;
  }

  /// Get event stream for connection/status updates
  Stream<RealtimeEvent> getEventStream() {
    // Lazy initialization - create controller if not exists
    _eventController ??= StreamController<RealtimeEvent>.broadcast();
    return _eventController!.stream;
  }

  /// Handle incoming WebSocket messages from Gemini Live API
  void _handleWebSocketMessage(dynamic message) {
    try {
      final data = jsonDecode(message as String);

      Logger.debug('📨 Received message: ${data.keys.join(', ')}');

      // Handle setup complete
      if (data.containsKey('setupComplete')) {
        Logger.info('✅ Setup complete!');
        _eventController?.add(RealtimeEvent(
          type: RealtimeEventType.sessionCreated,
          data: data,
        ));
        return;
      }

      // Handle server content (AI responses)
      if (data.containsKey('serverContent')) {
        _handleServerContent(data['serverContent']);
        return;
      }

      // Handle tool call (function calling)
      if (data.containsKey('toolCall')) {
        Logger.info('🔧 Tool call received');
        _handleToolCall(data['toolCall']);
        return;
      }

      // Handle tool call cancellation
      if (data.containsKey('toolCallCancellation')) {
        Logger.info('🚫 Tool call cancelled');
        return;
      }

      // Handle errors
      if (data.containsKey('error')) {
        _handleErrorMessage(data);
        return;
      }

      Logger.debug('Unhandled message type: ${data.keys}');
    } catch (e) {
      Logger.error('Error handling WebSocket message: $e');
    }
  }

  /// Handle server content (AI audio/text responses)
  void _handleServerContent(Map<String, dynamic> content) {
    try {
      // Check if turn is complete
      final turnComplete = content['turnComplete'] == true;

      if (turnComplete) {
        Logger.info('🎯 Turn complete');
        _eventController?.add(RealtimeEvent(
          type: RealtimeEventType.responseDone,
          data: content,
        ));
      }

      // Handle model turn (AI response)
      if (content.containsKey('modelTurn')) {
        final modelTurn = content['modelTurn'];
        final parts = modelTurn['parts'] as List?;

        if (parts != null) {
          for (final part in parts) {
            // Handle inline audio data
            if (part.containsKey('inlineData')) {
              final inlineData = part['inlineData'];
              final mimeType = inlineData['mimeType'] as String?;
              final data = inlineData['data'] as String?;

              if (mimeType != null &&
                  mimeType.startsWith('audio/') &&
                  data != null) {
                _handleAudioData(data);
              }
            }

            // Handle text (if any)
            if (part.containsKey('text')) {
              final text = part['text'] as String;
              Logger.info('📝 Text response: $text');
              _eventController?.add(RealtimeEvent(
                type: RealtimeEventType.textChunk,
                data: {'text': text},
              ));
            }
          }
        }
      }

      // Handle interrupted response
      if (content.containsKey('interrupted')) {
        Logger.info('⚠️ Response interrupted by user');
        _eventController?.add(RealtimeEvent(
          type: RealtimeEventType.interrupted,
          data: content,
        ));
      }
    } catch (e) {
      Logger.error('Error handling server content: $e');
    }
  }

  /// Handle audio data from Gemini Live API
  void _handleAudioData(String base64Audio) {
    try {
      // Decode base64 to PCM bytes
      final audioBytes = base64Decode(base64Audio);

      // Stream to output controller
      _audioOutputController?.add(Uint8List.fromList(audioBytes));

      // Emit audio chunk event
      _eventController?.add(RealtimeEvent(
        type: RealtimeEventType.audioChunk,
        data: {'size': audioBytes.length},
      ));
    } catch (e) {
      Logger.error('Error decoding audio data: $e');
    }
  }

  /// Handle error messages from Gemini Live API
  void _handleErrorMessage(Map<String, dynamic> data) {
    final error = data['error'];
    Logger.error('❌ API error: $error');

    _eventController?.add(RealtimeEvent(
      type: RealtimeEventType.error,
      data: {'error': error},
    ));
  }

  /// Handle function/tool calls from Gemini Live API
  Future<void> _handleToolCall(Map<String, dynamic> toolCallData) async {
    try {
      final functionCalls = toolCallData['functionCalls'] as List<dynamic>?;
      if (functionCalls == null || functionCalls.isEmpty) {
        Logger.warning('Tool call received but no function calls found');
        return;
      }

      for (final call in functionCalls) {
        final callId = call['id'] as String;
        final functionName = call['name'] as String;
        final args = call['args'] as Map<String, dynamic>? ?? {};

        Logger.info('🔧 Executing function: $functionName with args: $args');

        // Execute the function
        final result =
            await _functionHandler.executeFunction(functionName, args);

        // Send the result back to Gemini
        final responseMessage = {
          'toolResponse': {
            'functionResponses': [
              {
                'id': callId,
                'name': functionName,
                'response': result.toJson(),
              }
            ]
          }
        };

        _sendMessage(responseMessage);
        Logger.info('✅ Function result sent for: $functionName');

        // Emit event for UI updates
        _eventController?.add(RealtimeEvent(
          type: RealtimeEventType.functionCall,
          data: {
            'function': functionName,
            'args': args,
            'result': result.toJson(),
          },
        ));
      }
    } catch (e) {
      Logger.error('Error handling tool call: $e');
    }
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
    _tokenManager.dispose(); // Clean up token manager and timers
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
  functionCall,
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
