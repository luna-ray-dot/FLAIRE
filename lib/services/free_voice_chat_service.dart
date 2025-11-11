import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:dio/dio.dart';
import 'dart:async';
import 'dart:math' as math;
import '../utils/logger.dart';
// import '../config/ai_config.dart'; // Removed - using hardcoded deprecated value

/// Free Voice Chat Service using Hugging Face LLM (DEPRECATED)
/// - Local STT (speech_to_text)
/// - Free Hugging Face AI (Mistral)
/// - Local TTS (flutter_tts)
/// - No cloud costs!
/// NOTE: Consider migrating to Gemini for better quality
class FreeVoiceChatService {
  static final FreeVoiceChatService _instance =
      FreeVoiceChatService._internal();
  factory FreeVoiceChatService() => _instance;
  FreeVoiceChatService._internal();

  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final Dio _dio = Dio();

  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool _isListening = false;
  bool _isProcessing = false;

  // Waveform animation data
  final List<double> _inputWaveform = List.filled(50, 0.0);
  final List<double> _outputWaveform = List.filled(50, 0.0);

  // Audio level stream controllers
  final _inputLevelController = StreamController<double>.broadcast();
  final _outputLevelController = StreamController<double>.broadcast();
  final _inputWaveformController = StreamController<List<double>>.broadcast();
  final _outputWaveformController = StreamController<List<double>>.broadcast();

  Stream<double> get inputLevelStream => _inputLevelController.stream;
  Stream<double> get outputLevelStream => _outputLevelController.stream;
  Stream<List<double>> get inputWaveformStream =>
      _inputWaveformController.stream;
  Stream<List<double>> get outputWaveformStream =>
      _outputWaveformController.stream;

  bool get isSpeaking => _isSpeaking;
  bool get isListening => _isListening;
  bool get isProcessing => _isProcessing;

  /// Initialize voice chat service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize TTS
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      _tts.setStartHandler(() {
        _isSpeaking = true;
        _startOutputWaveformAnimation();
      });

      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        _stopOutputWaveformAnimation();
      });

      // Initialize STT
      _isInitialized = await _speech.initialize(
        onStatus: (status) {
          _isListening = status == 'listening';
          if (_isListening) {
            _startInputWaveformAnimation();
          } else {
            _stopInputWaveformAnimation();
          }
        },
      );

      Logger.info('Free Voice Chat Service initialized');
    } catch (e) {
      Logger.error('Error initializing voice chat: $e');
      rethrow;
    }
  }

  /// Start listening to user voice
  Future<String> startListening() async {
    if (!_isInitialized) await initialize();

    try {
      String recognizedText = '';
      final completer = Completer<String>();

      await _speech.listen(
        onResult: (result) {
          recognizedText = result.recognizedWords;

          // Update waveform based on sound level
          if (result.hasConfidenceRating) {
            final level = result.confidence.clamp(0.0, 1.0);
            _inputLevelController.add(level);
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        onSoundLevelChange: (level) {
          // Update real-time waveform
          final normalizedLevel =
              (level + 50) / 50; // Normalize -50 to 0 → 0 to 1
          _inputLevelController.add(normalizedLevel.clamp(0.0, 1.0));
        },
      );

      // Wait for speech to complete
      await Future.delayed(const Duration(seconds: 3));

      if (_isListening) {
        await _speech.stop();
      }

      completer.complete(recognizedText);
      return recognizedText;
    } catch (e) {
      Logger.error('Error in speech recognition: $e');
      return '';
    }
  }

  /// Stop listening
  Future<void> stopListening() async {
    try {
      await _speech.stop();
      _stopInputWaveformAnimation();
    } catch (e) {
      Logger.error('Error stopping listening: $e');
    }
  }

  /// Send text to free LLM (Hugging Face Mistral)
  Future<String> chatWithFreeLLM(String userMessage) async {
    try {
      _isProcessing = true;

      final response = await _dio.post(
        'https://api-inference.huggingface.co/models/mistralai/Mistral-7B-Instruct-v0.1',
        options: Options(
          headers: {
            'Authorization':
                'Bearer deprecated-use-gemini', // Deprecated: Use Gemini instead
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
        ),
        data: {
          'inputs': userMessage,
          'parameters': {
            'max_length': 200,
            'temperature': 0.7,
            'top_p': 0.9,
            'do_sample': true,
          },
          'options': {
            'use_cache': false,
            'wait_for_model': true,
          }
        },
      );

      _isProcessing = false;

      if (response.statusCode == 200) {
        final result = response.data;

        if (result is List && result.isNotEmpty) {
          return result[0]['generated_text'] ?? 'No response';
        } else if (result is Map && result.containsKey('generated_text')) {
          return result['generated_text'] ?? 'No response';
        }

        return 'Received unexpected response format';
      } else {
        throw Exception('Failed to get response: ${response.statusCode}');
      }
    } catch (e) {
      _isProcessing = false;
      Logger.error('Error chatting with LLM: $e');
      return 'Sorry, I encountered an error. Please try again.';
    }
  }

  /// Speak AI response with TTS
  Future<void> speak(String text) async {
    try {
      if (_isSpeaking) {
        await _tts.stop();
      }
      await _tts.speak(text);
    } catch (e) {
      Logger.error('Error speaking: $e');
    }
  }

  /// Complete voice interaction cycle
  Future<String> voiceChatCycle() async {
    try {
      // 1. Listen to user
      final userText = await startListening();

      if (userText.isEmpty) {
        return 'No speech detected. Please try again.';
      }

      Logger.info('User said: $userText');

      // 2. Send to AI
      final aiResponse = await chatWithFreeLLM(userText);

      Logger.info('AI responded: $aiResponse');

      // 3. Speak response
      await speak(aiResponse);

      return aiResponse;
    } catch (e) {
      Logger.error('Error in voice chat cycle: $e');
      return 'Error occurred during voice chat';
    }
  }

  /// Pause speaking
  Future<void> pauseSpeaking() async {
    try {
      await _tts.pause();
    } catch (e) {
      Logger.error('Error pausing speech: $e');
    }
  }

  /// Stop speaking
  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
      _isSpeaking = false;
      _stopOutputWaveformAnimation();
    } catch (e) {
      Logger.error('Error stopping speech: $e');
    }
  }

  // ==================== Waveform Animation ====================

  Timer? _inputWaveformTimer;
  Timer? _outputWaveformTimer;

  void _startInputWaveformAnimation() {
    _inputWaveformTimer?.cancel();
    _inputWaveformTimer =
        Timer.periodic(const Duration(milliseconds: 50), (timer) {
      // Shift waveform left
      for (int i = 0; i < _inputWaveform.length - 1; i++) {
        _inputWaveform[i] = _inputWaveform[i + 1];
      }

      // Add new random value (simulating voice input)
      _inputWaveform[_inputWaveform.length - 1] =
          math.Random().nextDouble() * 0.8 + 0.2; // 0.2 to 1.0

      _inputWaveformController.add(List.from(_inputWaveform));
    });
  }

  void _stopInputWaveformAnimation() {
    _inputWaveformTimer?.cancel();

    // Fade out animation
    for (int i = 0; i < _inputWaveform.length; i++) {
      _inputWaveform[i] = 0.0;
    }
    _inputWaveformController.add(List.from(_inputWaveform));
    _inputLevelController.add(0.0);
  }

  void _startOutputWaveformAnimation() {
    _outputWaveformTimer?.cancel();
    _outputWaveformTimer =
        Timer.periodic(const Duration(milliseconds: 50), (timer) {
      // Shift waveform left
      for (int i = 0; i < _outputWaveform.length - 1; i++) {
        _outputWaveform[i] = _outputWaveform[i + 1];
      }

      // Add new random value (simulating AI speech output)
      _outputWaveform[_outputWaveform.length - 1] =
          math.Random().nextDouble() * 0.9 + 0.1; // 0.1 to 1.0

      _outputWaveformController.add(List.from(_outputWaveform));
      _outputLevelController.add(_outputWaveform.last);
    });
  }

  void _stopOutputWaveformAnimation() {
    _outputWaveformTimer?.cancel();

    // Fade out animation
    for (int i = 0; i < _outputWaveform.length; i++) {
      _outputWaveform[i] = 0.0;
    }
    _outputWaveformController.add(List.from(_outputWaveform));
    _outputLevelController.add(0.0);
  }

  void dispose() {
    _inputWaveformTimer?.cancel();
    _outputWaveformTimer?.cancel();
    _inputLevelController.close();
    _outputLevelController.close();
    _inputWaveformController.close();
    _outputWaveformController.close();
  }
}
