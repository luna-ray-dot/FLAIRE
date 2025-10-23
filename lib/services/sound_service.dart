import 'dart:async';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import '../utils/logger.dart';

/// Comprehensive sound service for audio feedback throughout the app
class SoundService {
  factory SoundService() => _instance;
  SoundService._internal();
  static final SoundService _instance = SoundService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  final Map<String, String> _soundPaths = {};
  bool _isInitialized = false;
  bool _soundsEnabled = true;
  bool _hapticsEnabled = true;
  double _volume = 0.7;

  // Sound categories (removed unused category constants to avoid analyzer warnings)

  /// Initialize the sound service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Load sound settings from preferences
      await _loadSettings();

      // Initialize sound paths
      _initializeSoundPaths();

      // Configure audio player
      await _audioPlayer.setVolume(_volume);
      await _audioPlayer.setReleaseMode(ReleaseMode.stop);

      _isInitialized = true;
      Logger.info('Sound service initialized successfully');
    } catch (e) {
      Logger.error('Failed to initialize sound service: $e');
    }
  }

  /// Load sound settings from SharedPreferences
  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundsEnabled = prefs.getBool('sounds_enabled') ?? true;
      _hapticsEnabled = prefs.getBool('haptics_enabled') ?? true;
      _volume = prefs.getDouble('sound_volume') ?? 0.7;
    } catch (e) {
      Logger.error('Error loading sound settings: $e');
    }
  }

  /// Save sound settings to SharedPreferences
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('sounds_enabled', _soundsEnabled);
      await prefs.setBool('haptics_enabled', _hapticsEnabled);
      await prefs.setDouble('sound_volume', _volume);
    } catch (e) {
      Logger.error('Error saving sound settings: $e');
    }
  }

  /// Initialize sound file paths
  void _initializeSoundPaths() {
    // UI Sounds
    _soundPaths['button_tap'] = 'sounds/ui/button_tap.mp3';
    _soundPaths['button_confirm'] = 'sounds/ui/button_confirm.mp3';
    _soundPaths['button_cancel'] = 'sounds/ui/button_cancel.mp3';
    _soundPaths['menu_open'] = 'sounds/ui/menu_open.mp3';
    _soundPaths['menu_close'] = 'sounds/ui/menu_close.mp3';
    _soundPaths['page_turn'] = 'sounds/ui/page_turn.mp3';
    _soundPaths['swipe'] = 'sounds/ui/swipe.mp3';
    _soundPaths['scroll'] = 'sounds/ui/scroll.mp3';

    // Flashcard Sounds
    _soundPaths['card_flip'] = 'sounds/flashcard/card_flip.mp3';
    _soundPaths['card_flip_back'] = 'sounds/flashcard/card_flip_back.mp3';
    _soundPaths['correct_answer'] = 'sounds/flashcard/correct_answer.mp3';
    _soundPaths['incorrect_answer'] = 'sounds/flashcard/incorrect_answer.mp3';
    _soundPaths['card_complete'] = 'sounds/flashcard/card_complete.mp3';
    _soundPaths['session_start'] = 'sounds/flashcard/session_start.mp3';
    _soundPaths['session_complete'] = 'sounds/flashcard/session_complete.mp3';

    // Battle Sounds
    _soundPaths['battle_start'] = 'sounds/battle/battle_start.mp3';
    _soundPaths['battle_end'] = 'sounds/battle/battle_end.mp3';
    _soundPaths['battle_win'] = 'sounds/battle/battle_win.mp3';
    _soundPaths['battle_lose'] = 'sounds/battle/battle_lose.mp3';
    _soundPaths['battle_tie'] = 'sounds/battle/battle_tie.mp3';
    _soundPaths['question_timer'] = 'sounds/battle/question_timer.mp3';
    _soundPaths['time_warning'] = 'sounds/battle/time_warning.mp3';
    _soundPaths['power_up'] = 'sounds/battle/power_up.mp3';
    _soundPaths['lifeline_used'] = 'sounds/battle/lifeline_used.mp3';

    // Achievement Sounds
    _soundPaths['achievement_unlock'] =
        'sounds/achievement/achievement_unlock.mp3';
    _soundPaths['level_up'] = 'sounds/achievement/level_up.mp3';
    _soundPaths['streak_milestone'] = 'sounds/achievement/streak_milestone.mp3';
    _soundPaths['perfect_score'] = 'sounds/achievement/perfect_score.mp3';
    _soundPaths['xp_gain'] = 'sounds/achievement/xp_gain.mp3';

    // Notification Sounds
    _soundPaths['notification_general'] =
        'sounds/notification/notification_general.mp3';
    _soundPaths['notification_urgent'] =
        'sounds/notification/notification_urgent.mp3';
    _soundPaths['notification_reminder'] =
        'sounds/notification/notification_reminder.mp3';
    _soundPaths['message_received'] =
        'sounds/notification/message_received.mp3';

    // Study Sounds
    _soundPaths['study_start'] = 'sounds/study/study_start.mp3';
    _soundPaths['study_pause'] = 'sounds/study/study_pause.mp3';
    _soundPaths['study_resume'] = 'sounds/study/study_resume.mp3';
    _soundPaths['study_complete'] = 'sounds/study/study_complete.mp3';
    _soundPaths['break_start'] = 'sounds/study/break_start.mp3';
    _soundPaths['break_end'] = 'sounds/study/break_end.mp3';
  }

  /// Play a sound effect
  Future<void> playSound(String soundKey, {double? volume}) async {
    if (!_soundsEnabled || !_isInitialized) return;

    try {
      final soundPath = _soundPaths[soundKey];
      if (soundPath == null) {
        Logger.warning('Sound not found: $soundKey');
        return;
      }

      // Use system sound if file doesn't exist
      if (!await _soundFileExists(soundPath)) {
        await _playSystemSound(soundKey);
        return;
      }

      await _audioPlayer.play(AssetSource(soundPath));
      if (volume != null) {
        await _audioPlayer.setVolume(volume);
      }
    } catch (e) {
      Logger.error('Error playing sound $soundKey: $e');
      // Fallback to system sound
      await _playSystemSound(soundKey);
    }
  }

  /// Check if sound file exists
  Future<bool> _soundFileExists(String path) async {
    try {
      // This would check if the asset exists
      // For now, we'll assume they exist
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Play system sound as fallback
  Future<void> _playSystemSound(String soundKey) async {
    try {
      switch (soundKey) {
        case 'button_tap':
        case 'card_flip':
          await HapticFeedback.lightImpact();
          break;
        case 'button_confirm':
        case 'correct_answer':
          await HapticFeedback.mediumImpact();
          break;
        case 'achievement_unlock':
        case 'level_up':
          await HapticFeedback.heavyImpact();
          break;
        case 'incorrect_answer':
        case 'button_cancel':
          await HapticFeedback.selectionClick();
          break;
        default:
          await HapticFeedback.lightImpact();
      }
    } catch (e) {
      Logger.error('Error playing system sound: $e');
    }
  }

  /// Play haptic feedback
  Future<void> playHaptic(HapticType type) async {
    if (!_hapticsEnabled) return;

    try {
      switch (type) {
        case HapticType.light:
          await HapticFeedback.lightImpact();
          break;
        case HapticType.medium:
          await HapticFeedback.mediumImpact();
          break;
        case HapticType.heavy:
          await HapticFeedback.heavyImpact();
          break;
        case HapticType.selection:
          await HapticFeedback.selectionClick();
          break;
        case HapticType.rigid:
          // Fallback: use heavyImpact on SDKs without rigidImpact
          await HapticFeedback.heavyImpact();
          break;
        case HapticType.soft:
          // Fallback: use lightImpact on SDKs without softImpact
          await HapticFeedback.lightImpact();
          break;
      }
    } catch (e) {
      Logger.error('Error playing haptic feedback: $e');
    }
  }

  /// Play sound and haptic together
  Future<void> playFeedback(String soundKey, HapticType hapticType) async {
    await Future.wait([
      playSound(soundKey),
      playHaptic(hapticType),
    ]);
  }

  // ============================================================================
  // UI SOUNDS
  // ============================================================================

  /// Play button tap sound
  Future<void> playButtonTap() async {
    await playFeedback('button_tap', HapticType.light);
  }

  /// Play button confirm sound
  Future<void> playButtonConfirm() async {
    await playFeedback('button_confirm', HapticType.medium);
  }

  /// Play button cancel sound
  Future<void> playButtonCancel() async {
    await playFeedback('button_cancel', HapticType.selection);
  }

  /// Play menu open sound
  Future<void> playMenuOpen() async {
    await playFeedback('menu_open', HapticType.light);
  }

  /// Play menu close sound
  Future<void> playMenuClose() async {
    await playFeedback('menu_close', HapticType.light);
  }

  /// Play page turn sound
  Future<void> playPageTurn() async {
    await playFeedback('page_turn', HapticType.light);
  }

  /// Play swipe sound
  Future<void> playSwipe() async {
    await playFeedback('swipe', HapticType.light);
  }

  /// Play scroll sound
  Future<void> playScroll() async {
    await playFeedback('scroll', HapticType.light);
  }

  // ============================================================================
  // FLASHCARD SOUNDS
  // ============================================================================

  /// Play card flip sound
  Future<void> playCardFlip() async {
    await playFeedback('card_flip', HapticType.light);
  }

  /// Play card flip back sound
  Future<void> playCardFlipBack() async {
    await playFeedback('card_flip_back', HapticType.light);
  }

  /// Play correct answer sound
  Future<void> playCorrectAnswer() async {
    await playFeedback('correct_answer', HapticType.medium);
  }

  /// Play incorrect answer sound
  Future<void> playIncorrectAnswer() async {
    await playFeedback('incorrect_answer', HapticType.selection);
  }

  /// Play card complete sound
  Future<void> playCardComplete() async {
    await playFeedback('card_complete', HapticType.medium);
  }

  /// Play session start sound
  Future<void> playSessionStart() async {
    await playFeedback('session_start', HapticType.medium);
  }

  /// Play session complete sound
  Future<void> playSessionComplete() async {
    await playFeedback('session_complete', HapticType.heavy);
  }

  // ============================================================================
  // BATTLE SOUNDS
  // ============================================================================

  /// Play battle start sound
  Future<void> playBattleStart() async {
    await playFeedback('battle_start', HapticType.heavy);
  }

  /// Play battle end sound
  Future<void> playBattleEnd() async {
    await playFeedback('battle_end', HapticType.medium);
  }

  /// Play battle win sound
  Future<void> playBattleWin() async {
    await playFeedback('battle_win', HapticType.heavy);
  }

  /// Play battle lose sound
  Future<void> playBattleLose() async {
    await playFeedback('battle_lose', HapticType.medium);
  }

  /// Play battle tie sound
  Future<void> playBattleTie() async {
    await playFeedback('battle_tie', HapticType.medium);
  }

  /// Play question timer sound
  Future<void> playQuestionTimer() async {
    await playSound('question_timer');
  }

  /// Play time warning sound
  Future<void> playTimeWarning() async {
    await playFeedback('time_warning', HapticType.rigid);
  }

  /// Play power up sound
  Future<void> playPowerUp() async {
    await playFeedback('power_up', HapticType.medium);
  }

  /// Play lifeline used sound
  Future<void> playLifelineUsed() async {
    await playFeedback('lifeline_used', HapticType.medium);
  }

  // ============================================================================
  // ACHIEVEMENT SOUNDS
  // ============================================================================

  /// Play achievement unlock sound
  Future<void> playAchievementUnlock() async {
    await playFeedback('achievement_unlock', HapticType.heavy);
  }

  /// Play level up sound
  Future<void> playLevelUp() async {
    await playFeedback('level_up', HapticType.heavy);
  }

  /// Play streak milestone sound
  Future<void> playStreakMilestone() async {
    await playFeedback('streak_milestone', HapticType.medium);
  }

  /// Play perfect score sound
  Future<void> playPerfectScore() async {
    await playFeedback('perfect_score', HapticType.heavy);
  }

  /// Play XP gain sound
  Future<void> playXpGain() async {
    await playFeedback('xp_gain', HapticType.light);
  }

  // ============================================================================
  // NOTIFICATION SOUNDS
  // ============================================================================

  /// Play general notification sound
  Future<void> playNotificationGeneral() async {
    await playFeedback('notification_general', HapticType.light);
  }

  /// Play urgent notification sound
  Future<void> playNotificationUrgent() async {
    await playFeedback('notification_urgent', HapticType.medium);
  }

  /// Play reminder notification sound
  Future<void> playNotificationReminder() async {
    await playFeedback('notification_reminder', HapticType.light);
  }

  /// Play message received sound
  Future<void> playMessageReceived() async {
    await playFeedback('message_received', HapticType.light);
  }

  // ============================================================================
  // STUDY SOUNDS
  // ============================================================================

  /// Play study start sound
  Future<void> playStudyStart() async {
    await playFeedback('study_start', HapticType.medium);
  }

  /// Play study pause sound
  Future<void> playStudyPause() async {
    await playFeedback('study_pause', HapticType.light);
  }

  /// Play study resume sound
  Future<void> playStudyResume() async {
    await playFeedback('study_resume', HapticType.light);
  }

  /// Play study complete sound
  Future<void> playStudyComplete() async {
    await playFeedback('study_complete', HapticType.heavy);
  }

  /// Play break start sound
  Future<void> playBreakStart() async {
    await playFeedback('break_start', HapticType.light);
  }

  /// Play break end sound
  Future<void> playBreakEnd() async {
    await playFeedback('break_end', HapticType.light);
  }

  // ============================================================================
  // SETTINGS
  // ============================================================================

  /// Enable or disable sounds
  Future<void> setSoundsEnabled(bool enabled) async {
    _soundsEnabled = enabled;
    await _saveSettings();
  }

  /// Enable or disable haptics
  Future<void> setHapticsEnabled(bool enabled) async {
    _hapticsEnabled = enabled;
    await _saveSettings();
  }

  /// Set sound volume
  Future<void> setVolume(double volume) async {
    _volume = volume.clamp(0.0, 1.0);
    await _audioPlayer.setVolume(_volume);
    await _saveSettings();
  }

  /// Get current settings
  bool get soundsEnabled => _soundsEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  double get volume => _volume;

  /// Dispose resources
  void dispose() {
    _audioPlayer.dispose();
  }
}

/// Haptic feedback types
enum HapticType {
  light,
  medium,
  heavy,
  selection,
  rigid,
  soft,
}
