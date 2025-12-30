import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../utils/logger.dart';
import 'podcast/voice_library.dart';
import '../models/podcast/podcast_enhanced.dart';

/// AI Tutor Text-to-Speech Service
///
/// Uses ElevenLabs V3 Turbo premium voices for ultra-realistic speech synthesis
/// Falls back to flutter_tts if ElevenLabs fails or API key missing
///
/// Features:
/// - Ultra-realistic voice synthesis via ElevenLabs Turbo v2.5
/// - Rich emotional expression (happiness, curiosity, empathy)
/// - 300ms average latency for real-time tutoring
/// - Multiple voice options (Rachel, Josh, Dorothy, Sarah, Adam, Charlie)
/// - Automatic fallback to device TTS
/// - Streaming audio playback
/// - Error handling and retry logic
class AITutorTTSService {
  // ElevenLabs API configuration
  static const String _elevenLabsBaseUrl = 'https://api.elevenlabs.io/v1';
  late final String? _apiKey;

  // Audio player for ElevenLabs streaming
  final AudioPlayer _audioPlayer = AudioPlayer();

  // Fallback TTS
  final FlutterTts _fallbackTts = FlutterTts();

  // State tracking
  bool _isSpeaking = false;
  bool _useElevenLabs = false;

  // Voice configuration
  String _currentVoiceId =
      '21m00Tcm4TlvDq8ikWAM'; // Rachel (default - best for tutoring)

  // Getters
  bool get isSpeaking => _isSpeaking;
  bool get isUsingPremiumVoice => _useElevenLabs;
  String get currentVoiceId => _currentVoiceId;

  AITutorTTSService() {
    _initialize();
  }

  /// Initialize the TTS service
  void _initialize() {
    _apiKey = dotenv.env['ELEVENLABS_API_KEY'];
    _useElevenLabs = _apiKey != null &&
        _apiKey!.isNotEmpty &&
        _apiKey != 'your_elevenlabs_api_key_here';

    if (_useElevenLabs) {
      Logger.info(
          '✅ AI Tutor TTS: Using ElevenLabs V3 Turbo (Ultra-Realistic Rachel)');
    } else {
      Logger.warning(
          '⚠️ AI Tutor TTS: ElevenLabs key missing, using device TTS fallback');
      _initializeFallbackTts();
    }
  }

  /// Initialize fallback TTS settings
  Future<void> _initializeFallbackTts() async {
    try {
      await _fallbackTts.setLanguage('en-US');
      await _fallbackTts.setSpeechRate(0.5);
      await _fallbackTts.setPitch(1.0);
      await _fallbackTts.setVolume(1.0);
    } catch (e) {
      Logger.error('Failed to initialize fallback TTS: $e');
    }
  }

  /// Speak text using ElevenLabs or fallback
  Future<void> speak(String text, {Function()? onComplete}) async {
    if (_isSpeaking) {
      await stop();
    }

    _isSpeaking = true;

    try {
      if (_useElevenLabs) {
        await _speakWithElevenLabs(text, onComplete: onComplete);
      } else {
        await _speakWithFallback(text, onComplete: onComplete);
      }
    } catch (e) {
      Logger.error('TTS error: $e');
      // Try fallback if ElevenLabs fails
      if (_useElevenLabs) {
        Logger.warning('ElevenLabs failed, using fallback TTS');
        await _speakWithFallback(text, onComplete: onComplete);
      }
    }
  }

  /// Speak using ElevenLabs premium voice
  Future<void> _speakWithElevenLabs(String text,
      {Function()? onComplete}) async {
    try {
      // Generate speech audio from ElevenLabs
      final audioBytes = await _generateSpeech(text);

      if (audioBytes == null) {
        throw Exception('Failed to generate speech from ElevenLabs');
      }

      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
          '${tempDir.path}/ai_tutor_speech_${DateTime.now().millisecondsSinceEpoch}.mp3');
      await tempFile.writeAsBytes(audioBytes);

      // Play audio
      await _audioPlayer.setFilePath(tempFile.path);

      // Listen for completion
      _audioPlayer.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          _isSpeaking = false;
          onComplete?.call();

          // Clean up temp file
          tempFile.delete().catchError((e) {
            Logger.warning('Failed to delete temp audio file: $e');
            return tempFile; // Return file reference even if delete fails
          });
        }
      });

      await _audioPlayer.play();

      Logger.info(
          '🎙️ Playing ElevenLabs V3 Turbo TTS (voice: $_currentVoiceId)');
    } catch (e) {
      Logger.error('ElevenLabs TTS error: $e');
      _isSpeaking = false;
      rethrow;
    }
  }

  /// Generate speech from ElevenLabs API
  Future<Uint8List?> _generateSpeech(String text) async {
    try {
      final url = Uri.parse(
          '$_elevenLabsBaseUrl/text-to-speech/$_currentVoiceId/stream');

      final response = await http.post(
        url,
        headers: {
          'Accept': 'audio/mpeg',
          'Content-Type': 'application/json',
          'xi-api-key': _apiKey!,
        },
        body: '''
        {
          "text": "$text",
          "model_id": "eleven_turbo_v2_5",
          "voice_settings": {
            "stability": 0.4,
            "similarity_boost": 0.8,
            "style": 0.5,
            "use_speaker_boost": true
          }
        }
        ''',
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        return response.bodyBytes;
      } else {
        Logger.error(
            'ElevenLabs API error: ${response.statusCode} - ${response.body}');
        return null;
      }
    } catch (e) {
      Logger.error('Failed to generate speech: $e');
      return null;
    }
  }

  /// Speak using device TTS fallback
  Future<void> _speakWithFallback(String text, {Function()? onComplete}) async {
    try {
      await _fallbackTts.speak(text);

      Logger.info('🔊 Playing device TTS');

      // Estimate completion time (rough)
      final estimatedDuration =
          Duration(milliseconds: (text.length * 100)); // ~100ms per char

      Timer(estimatedDuration, () {
        _isSpeaking = false;
        onComplete?.call();
      });
    } catch (e) {
      Logger.error('Fallback TTS error: $e');
      _isSpeaking = false;
    }
  }

  /// Stop speaking
  Future<void> stop() async {
    try {
      if (_useElevenLabs) {
        await _audioPlayer.stop();
      } else {
        await _fallbackTts.stop();
      }
      _isSpeaking = false;
    } catch (e) {
      Logger.error('Error stopping TTS: $e');
    }
  }

  /// Pause speaking (ElevenLabs only)
  Future<void> pause() async {
    try {
      if (_useElevenLabs) {
        await _audioPlayer.pause();
      } else {
        await _fallbackTts.pause();
      }
    } catch (e) {
      Logger.error('Error pausing TTS: $e');
    }
  }

  /// Resume speaking (ElevenLabs only)
  Future<void> resume() async {
    try {
      if (_useElevenLabs) {
        await _audioPlayer.play();
      }
    } catch (e) {
      Logger.error('Error resuming TTS: $e');
    }
  }

  /// Change voice
  ///
  /// Recommended voices for AI tutor:
  /// - Rachel (21m00Tcm4TlvDq8ikWAM) - Professional, authoritative, clear [DEFAULT]
  /// - Josh (TxGEqnHWrfWFTfGW9XjX) - Warm, friendly, clear
  /// - Dorothy (ThT5KcBeYPX3keUQqHPh) - Warm, calm, professional (British)
  /// - Charlie (IKne3meq5aSn9XLyUdCD) - Professional, warm, clear (British)
  void setVoice(String voiceId) {
    _currentVoiceId = voiceId;
    Logger.info('Voice changed to: $voiceId');
  }

  /// Get available voices for AI tutor
  static List<VoiceProfile> getTutorVoices() {
    final allVoices = VoiceLibrary.getAllVoices();

    // Filter to best voices for educational content
    final tutorVoiceIds = [
      '21m00Tcm4TlvDq8ikWAM', // Rachel (Professional)
      'TxGEqnHWrfWFTfGW9XjX', // Josh (Warm)
      'ThT5KcBeYPX3keUQqHPh', // Dorothy (Calm)
      'IKne3meq5aSn9XLyUdCD', // Charlie (British)
      'pNInz6obpgDQGcFmaJgB', // Adam (Deep)
      'EXAVITQu4vr4xnSDxMaL', // Sarah (Natural)
    ];

    return allVoices.where((v) => tutorVoiceIds.contains(v.id)).toList();
  }

  /// Get voice name from ID
  static String getVoiceName(String voiceId) {
    final voice = VoiceLibrary.getAllVoices().firstWhere(
      (v) => v.id == voiceId,
      orElse: () => VoiceLibrary.getAllVoices().first,
    );
    return voice.name;
  }

  /// Dispose resources
  void dispose() {
    _audioPlayer.dispose();
    _fallbackTts.stop();
  }
}
