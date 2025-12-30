import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Voice Preview Service
///
/// Handles playback of 30-second voice samples from ElevenLabs
/// for voice selection UI components.
class VoicePreviewService {
  static final VoicePreviewService _instance = VoicePreviewService._internal();
  factory VoicePreviewService() => _instance;
  VoicePreviewService._internal();

  final AudioPlayer _player = AudioPlayer();
  String? _currentlyPlayingVoiceId;
  bool _isPlaying = false;

  /// Get the currently playing voice ID
  String? get currentlyPlayingVoiceId => _currentlyPlayingVoiceId;

  /// Check if a voice is currently playing
  bool get isPlaying => _isPlaying;

  /// Check if a specific voice is currently playing
  bool isVoicePlaying(String voiceId) =>
      _isPlaying && _currentlyPlayingVoiceId == voiceId;

  /// Play voice preview from ElevenLabs
  ///
  /// Automatically stops any currently playing preview
  /// and starts the new one. Auto-stops after 30 seconds.
  Future<void> playPreview({
    required String voiceId,
    required String previewUrl,
    VoidCallback? onComplete,
    Function(String)? onError,
  }) async {
    try {
      // Stop any current playback
      if (_isPlaying) {
        await stop();
      }

      _currentlyPlayingVoiceId = voiceId;
      _isPlaying = true;

      // Play the preview URL
      await _player.play(UrlSource(previewUrl));

      debugPrint('🎵 Playing voice preview: $voiceId');

      // Auto-stop after 30 seconds
      Future.delayed(const Duration(seconds: 30), () async {
        if (_currentlyPlayingVoiceId == voiceId && _isPlaying) {
          await stop();
          onComplete?.call();
        }
      });

      // Listen for completion
      _player.onPlayerComplete.listen((_) {
        if (_currentlyPlayingVoiceId == voiceId) {
          _isPlaying = false;
          _currentlyPlayingVoiceId = null;
          onComplete?.call();
        }
      });
    } catch (e) {
      debugPrint('❌ Error playing voice preview: $e');
      _isPlaying = false;
      _currentlyPlayingVoiceId = null;
      onError?.call(e.toString());
    }
  }

  /// Stop the currently playing preview
  Future<void> stop() async {
    try {
      await _player.stop();
      _isPlaying = false;
      _currentlyPlayingVoiceId = null;
      debugPrint('⏹️ Voice preview stopped');
    } catch (e) {
      debugPrint('❌ Error stopping voice preview: $e');
    }
  }

  /// Pause the currently playing preview
  Future<void> pause() async {
    try {
      await _player.pause();
      debugPrint('⏸️ Voice preview paused');
    } catch (e) {
      debugPrint('❌ Error pausing voice preview: $e');
    }
  }

  /// Resume the paused preview
  Future<void> resume() async {
    try {
      await _player.resume();
      debugPrint('▶️ Voice preview resumed');
    } catch (e) {
      debugPrint('❌ Error resuming voice preview: $e');
    }
  }

  /// Set volume (0.0 to 1.0)
  Future<void> setVolume(double volume) async {
    try {
      await _player.setVolume(volume.clamp(0.0, 1.0));
    } catch (e) {
      debugPrint('❌ Error setting volume: $e');
    }
  }

  /// Dispose the audio player
  Future<void> dispose() async {
    try {
      await _player.dispose();
      _isPlaying = false;
      _currentlyPlayingVoiceId = null;
      debugPrint('🗑️ Voice preview service disposed');
    } catch (e) {
      debugPrint('❌ Error disposing voice preview service: $e');
    }
  }
}
