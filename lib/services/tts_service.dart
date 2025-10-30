import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Text-to-Speech Service for reading flashcards and other content
/// Provides word-by-word highlighting, speed control, and multiple languages
class TTSService {
  static final TTSService _instance = TTSService._internal();
  factory TTSService() => _instance;
  TTSService._internal();

  final FlutterTts _flutterTts = FlutterTts();

  // State
  bool _isPlaying = false;
  bool _isPaused = false;
  String _currentText = '';
  int _currentWordStart = 0;
  int _currentWordEnd = 0;

  // Settings
  double _speed = 1.0;
  double _pitch = 1.0;
  double _volume = 1.0;
  String _language = 'en-US';
  bool _autoPlayOnFlip = false;
  bool _highlightWords = true;

  // Callbacks for UI updates
  VoidCallback? _onStateChanged;
  void Function(int start, int end, String word)? _onWordProgress;
  VoidCallback? _onComplete;

  /// Initialize TTS with saved preferences
  Future<void> initialize() async {
    await _loadPreferences();

    await _flutterTts.setLanguage(_language);
    await _flutterTts.setSpeechRate(_speed);
    await _flutterTts.setVolume(_volume);
    await _flutterTts.setPitch(_pitch);

    // iOS specific settings
    await _flutterTts.setSharedInstance(true);
    await _flutterTts.setIosAudioCategory(
      IosTextToSpeechAudioCategory.playback,
      [
        IosTextToSpeechAudioCategoryOptions.allowBluetooth,
        IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
        IosTextToSpeechAudioCategoryOptions.mixWithOthers,
      ],
      IosTextToSpeechAudioMode.voicePrompt,
    );

    // Set up handlers
    _flutterTts.setStartHandler(() {
      _isPlaying = true;
      _isPaused = false;
      _onStateChanged?.call();
    });

    _flutterTts.setCompletionHandler(() {
      _isPlaying = false;
      _isPaused = false;
      _currentWordStart = 0;
      _currentWordEnd = 0;
      _onStateChanged?.call();
      _onComplete?.call();
    });

    _flutterTts.setCancelHandler(() {
      _isPlaying = false;
      _isPaused = false;
      _currentWordStart = 0;
      _currentWordEnd = 0;
      _onStateChanged?.call();
    });

    _flutterTts.setErrorHandler((msg) {
      debugPrint('TTS Error: $msg');
      _isPlaying = false;
      _isPaused = false;
      _onStateChanged?.call();
    });

    _flutterTts.setPauseHandler(() {
      _isPaused = true;
      _onStateChanged?.call();
    });

    _flutterTts.setContinueHandler(() {
      _isPaused = false;
      _onStateChanged?.call();
    });

    // Word-by-word progress callback
    _flutterTts.setProgressHandler((text, start, end, word) {
      _currentWordStart = start;
      _currentWordEnd = end;
      _onWordProgress?.call(start, end, word);
    });
  }

  /// Load saved preferences
  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _speed = prefs.getDouble('tts_speed') ?? 1.0;
    _pitch = prefs.getDouble('tts_pitch') ?? 1.0;
    _volume = prefs.getDouble('tts_volume') ?? 1.0;
    _language = prefs.getString('tts_language') ?? 'en-US';
    _autoPlayOnFlip = prefs.getBool('tts_auto_play') ?? false;
    _highlightWords = prefs.getBool('tts_highlight_words') ?? true;
  }

  /// Save preferences
  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('tts_speed', _speed);
    await prefs.setDouble('tts_pitch', _pitch);
    await prefs.setDouble('tts_volume', _volume);
    await prefs.setString('tts_language', _language);
    await prefs.setBool('tts_auto_play', _autoPlayOnFlip);
    await prefs.setBool('tts_highlight_words', _highlightWords);
  }

  /// Speak entire text
  Future<void> speak(String text) async {
    if (text.isEmpty) return;

    await stop(); // Stop any current speech
    _currentText = text;
    await _flutterTts.speak(text);
  }

  /// Speak from specific character position
  Future<void> speakFromPosition(String text, int startIndex) async {
    if (text.isEmpty || startIndex < 0 || startIndex >= text.length) return;

    await stop();
    _currentText = text;
    final textToSpeak = text.substring(startIndex);
    await _flutterTts.speak(textToSpeak);
  }

  /// Pause current speech
  Future<void> pause() async {
    if (_isPlaying && !_isPaused) {
      await _flutterTts.pause();
    }
  }

  /// Resume paused speech
  Future<void> resume() async {
    if (_isPaused) {
      // On some platforms, we need to speak again from the current position
      if (_currentText.isNotEmpty) {
        await _flutterTts.speak(_currentText);
      }
    }
  }

  /// Stop current speech
  Future<void> stop() async {
    if (_isPlaying || _isPaused) {
      await _flutterTts.stop();
    }
  }

  /// Toggle play/pause
  Future<void> togglePlayPause(String text) async {
    if (_isPlaying) {
      if (_isPaused) {
        await resume();
      } else {
        await pause();
      }
    } else {
      await speak(text);
    }
  }

  /// Set speech rate (0.5 - 2.0)
  Future<void> setSpeed(double speed) async {
    _speed = speed.clamp(0.5, 2.0);
    await _flutterTts.setSpeechRate(_speed);
    await _savePreferences();
    _onStateChanged?.call();
  }

  /// Set pitch (0.5 - 2.0)
  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.5, 2.0);
    await _flutterTts.setPitch(_pitch);
    await _savePreferences();
    _onStateChanged?.call();
  }

  /// Set volume (0.0 - 1.0)
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    await _flutterTts.setVolume(_volume);
    await _savePreferences();
    _onStateChanged?.call();
  }

  /// Set language
  Future<void> setLanguage(String language) async {
    _language = language;
    await _flutterTts.setLanguage(language);
    await _savePreferences();
    _onStateChanged?.call();
  }

  /// Set auto-play on flip
  Future<void> setAutoPlayOnFlip(bool autoPlay) async {
    _autoPlayOnFlip = autoPlay;
    await _savePreferences();
    _onStateChanged?.call();
  }

  /// Set word highlighting
  Future<void> setHighlightWords(bool highlight) async {
    _highlightWords = highlight;
    await _savePreferences();
    _onStateChanged?.call();
  }

  /// Get available languages
  Future<List<dynamic>> getLanguages() async {
    return await _flutterTts.getLanguages;
  }

  /// Get available voices
  Future<List<dynamic>> getVoices() async {
    return await _flutterTts.getVoices;
  }

  /// Set voice
  Future<void> setVoice(Map<String, String> voice) async {
    await _flutterTts.setVoice(voice);
  }

  /// Register state change callback
  void setStateChangedCallback(VoidCallback callback) {
    _onStateChanged = callback;
  }

  /// Register word progress callback
  void setWordProgressCallback(
      void Function(int start, int end, String word) callback) {
    _onWordProgress = callback;
  }

  /// Register completion callback
  void setCompletionCallback(VoidCallback callback) {
    _onComplete = callback;
  }

  /// Clear all callbacks
  void clearCallbacks() {
    _onStateChanged = null;
    _onWordProgress = null;
    _onComplete = null;
  }

  // Getters
  bool get isPlaying => _isPlaying;
  bool get isPaused => _isPaused;
  double get speed => _speed;
  double get pitch => _pitch;
  double get volume => _volume;
  String get language => _language;
  bool get autoPlayOnFlip => _autoPlayOnFlip;
  bool get highlightWords => _highlightWords;
  int get currentWordStart => _currentWordStart;
  int get currentWordEnd => _currentWordEnd;
  String get currentText => _currentText;

  /// Dispose
  void dispose() {
    stop();
    clearCallbacks();
  }
}
