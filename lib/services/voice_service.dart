import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../utils/logger.dart';

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();

  bool _isSpeaking = false;
  bool _isListening = false;
  bool _speechInitialized = false;

  bool get isSpeaking => _isSpeaking;
  bool get isListening => _isListening;

  // ==================== Text-to-Speech ====================

  Future<void> initializeTTS() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      _tts.setStartHandler(() {
        _isSpeaking = true;
        Logger.info('TTS started');
      });

      _tts.setCompletionHandler(() {
        _isSpeaking = false;
        Logger.info('TTS completed');
      });

      _tts.setErrorHandler((msg) {
        _isSpeaking = false;
        Logger.error('TTS error: $msg');
      });

      Logger.info('TTS initialized successfully');
    } catch (e) {
      Logger.error('Failed to initialize TTS: $e');
    }
  }

  Future<void> speak(String text) async {
    try {
      if (_isSpeaking) {
        await stop();
      }
      await _tts.speak(text);
    } catch (e) {
      Logger.error('Error speaking text: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
      _isSpeaking = false;
    } catch (e) {
      Logger.error('Error stopping TTS: $e');
    }
  }

  Future<void> pause() async {
    try {
      await _tts.pause();
    } catch (e) {
      Logger.error('Error pausing TTS: $e');
    }
  }

  // ==================== Speech-to-Text ====================

  Future<bool> initializeSTT() async {
    if (_speechInitialized) return true;

    try {
      _speechInitialized = await _speech.initialize(
        onStatus: (status) {
          Logger.info('STT status: $status');
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
          }
        },
        onError: (error) {
          Logger.error('STT error: ${error.errorMsg}');
          _isListening = false;
        },
      );

      Logger.info('STT initialized: $_speechInitialized');
      return _speechInitialized;
    } catch (e) {
      Logger.error('Failed to initialize STT: $e');
      return false;
    }
  }

  Future<void> startListening({
    required Function(String) onResult,
    String locale = 'en_US',
  }) async {
    if (!_speechInitialized) {
      final initialized = await initializeSTT();
      if (!initialized) {
        Logger.error('STT not initialized');
        return;
      }
    }

    if (_isListening) {
      Logger.warning('Already listening');
      return;
    }

    try {
      _isListening = true;
      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords);
          if (result.finalResult) {
            _isListening = false;
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        localeId: locale,
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      );
      Logger.info('Started listening');
    } catch (e) {
      Logger.error('Error starting listening: $e');
      _isListening = false;
    }
  }

  Future<void> stopListening() async {
    try {
      await _speech.stop();
      _isListening = false;
      Logger.info('Stopped listening');
    } catch (e) {
      Logger.error('Error stopping listening: $e');
    }
  }

  Future<void> cancelListening() async {
    try {
      await _speech.cancel();
      _isListening = false;
      Logger.info('Cancelled listening');
    } catch (e) {
      Logger.error('Error cancelling listening: $e');
    }
  }

  bool get isAvailable => _speech.isAvailable;

  // ==================== Cleanup ====================

  void dispose() {
    _tts.stop();
    _speech.stop();
  }
}
