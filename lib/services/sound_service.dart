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

    // AI Tutor Sounds
    _soundPaths['ai_thinking'] = 'sounds/default/timer_tick.mp3';
    _soundPaths['ai_response'] = 'sounds/default/notification_low.mp3';
    _soundPaths['ai_suggestion'] = 'sounds/default/mention.mp3';
    _soundPaths['voice_activated'] = 'sounds/default/session_start.mp3';
    _soundPaths['voice_end'] = 'sounds/default/session_complete.mp3';
    _soundPaths['ai_listening'] = 'sounds/minimal/tick.mp3';
    _soundPaths['explanation_complete'] = 'sounds/default/success.mp3';

    // Podcast Sounds
    _soundPaths['podcast_generating'] = 'sounds/default/timer_tick.mp3';
    _soundPaths['podcast_ready'] = 'sounds/default/quest_complete.mp3';
    _soundPaths['podcast_pause_quiz'] = 'sounds/default/alert.mp3';
    _soundPaths['podcast_resume'] = 'sounds/minimal/pop.mp3';
    _soundPaths['podcast_bookmark'] = 'sounds/default/pin.mp3';
    _soundPaths['podcast_speed_change'] = 'sounds/minimal/tick.mp3';
    _soundPaths['podcast_chapter'] = 'sounds/default/page_turn.mp3';

    // Review Sounds
    _soundPaths['review_due'] = 'sounds/default/notification_high.mp3';
    _soundPaths['review_streak_risk'] = 'sounds/default/alert.mp3';
    _soundPaths['review_mastered'] = 'sounds/default/unlock.mp3';
    _soundPaths['review_demoted'] = 'sounds/minimal/buzz.mp3';
    _soundPaths['review_perfect'] = 'sounds/default/quest_complete.mp3';
    _soundPaths['review_half'] = 'sounds/minimal/chime.mp3';

    // Friends Sounds
    _soundPaths['friend_online'] = 'sounds/default/mention.mp3';
    _soundPaths['friend_challenge'] = 'sounds/default/promotion.mp3';
    _soundPaths['friend_passed_you'] = 'sounds/default/alert.mp3';
    _soundPaths['friend_studying'] = 'sounds/default/group_joined.mp3';
    _soundPaths['duo_streak'] = 'sounds/default/verified.mp3';
    _soundPaths['friend_applause'] = 'sounds/default/levelup.mp3';

    // Profile Sounds
    _soundPaths['profile_updated'] = 'sounds/default/success.mp3';
    _soundPaths['goal_set'] = 'sounds/default/verified.mp3';
    _soundPaths['focus_mode_start'] = 'sounds/default/session_start.mp3';
    _soundPaths['focus_mode_end'] = 'sounds/default/session_complete.mp3';
    _soundPaths['milestone_reached'] = 'sounds/default/quest_complete.mp3';
    _soundPaths['settings_changed'] = 'sounds/minimal/pop.mp3';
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
  // AI TUTOR SOUNDS
  // ============================================================================

  /// Play AI thinking sound
  Future<void> playAIThinking() async {
    await playSound('ai_thinking');
  }

  /// Play AI response sound
  Future<void> playAIResponse() async {
    await playFeedback('ai_response', HapticType.light);
  }

  /// Play AI suggestion sound
  Future<void> playAISuggestion() async {
    await playFeedback('ai_suggestion', HapticType.medium);
  }

  /// Play voice activated sound
  Future<void> playVoiceActivated() async {
    await playFeedback('voice_activated', HapticType.medium);
  }

  /// Play voice end sound
  Future<void> playVoiceEnd() async {
    await playFeedback('voice_end', HapticType.light);
  }

  /// Play AI listening sound
  Future<void> playAIListening() async {
    await playSound('ai_listening');
  }

  /// Play explanation complete sound
  Future<void> playExplanationComplete() async {
    await playFeedback('explanation_complete', HapticType.medium);
  }

  // ============================================================================
  // PODCAST SOUNDS
  // ============================================================================

  /// Play podcast generating sound
  Future<void> playPodcastGenerating() async {
    await playSound('podcast_generating');
  }

  /// Play podcast ready sound
  Future<void> playPodcastReady() async {
    await playFeedback('podcast_ready', HapticType.heavy);
  }

  /// Play podcast pause quiz sound
  Future<void> playPodcastPauseQuiz() async {
    await playFeedback('podcast_pause_quiz', HapticType.medium);
  }

  /// Play podcast resume sound
  Future<void> playPodcastResume() async {
    await playFeedback('podcast_resume', HapticType.light);
  }

  /// Play podcast bookmark sound
  Future<void> playPodcastBookmark() async {
    await playFeedback('podcast_bookmark', HapticType.light);
  }

  /// Play podcast speed change sound
  Future<void> playPodcastSpeedChange() async {
    await playSound('podcast_speed_change');
  }

  /// Play podcast chapter sound
  Future<void> playPodcastChapter() async {
    await playFeedback('podcast_chapter', HapticType.light);
  }

  // ============================================================================
  // REVIEW SOUNDS
  // ============================================================================

  /// Play review due sound
  Future<void> playReviewDue() async {
    await playFeedback('review_due', HapticType.medium);
  }

  /// Play review streak at risk sound
  Future<void> playReviewStreakRisk() async {
    await playFeedback('review_streak_risk', HapticType.heavy);
  }

  /// Play review mastered sound
  Future<void> playReviewMastered() async {
    await playFeedback('review_mastered', HapticType.heavy);
  }

  /// Play review demoted sound
  Future<void> playReviewDemoted() async {
    await playFeedback('review_demoted', HapticType.selection);
  }

  /// Play review perfect sound
  Future<void> playReviewPerfect() async {
    await playFeedback('review_perfect', HapticType.heavy);
  }

  /// Play review half sound
  Future<void> playReviewHalf() async {
    await playFeedback('review_half', HapticType.light);
  }

  // ============================================================================
  // FRIENDS SOUNDS
  // ============================================================================

  /// Play friend online sound
  Future<void> playFriendOnline() async {
    await playFeedback('friend_online', HapticType.light);
  }

  /// Play friend challenge sound
  Future<void> playFriendChallenge() async {
    await playFeedback('friend_challenge', HapticType.heavy);
  }

  /// Play friend passed you sound
  Future<void> playFriendPassedYou() async {
    await playFeedback('friend_passed_you', HapticType.medium);
  }

  /// Play friend studying sound
  Future<void> playFriendStudying() async {
    await playFeedback('friend_studying', HapticType.light);
  }

  /// Play duo streak sound
  Future<void> playDuoStreak() async {
    await playFeedback('duo_streak', HapticType.heavy);
  }

  /// Play friend applause sound
  Future<void> playFriendApplause() async {
    await playFeedback('friend_applause', HapticType.heavy);
  }

  // ============================================================================
  // PROFILE SOUNDS
  // ============================================================================

  /// Play profile updated sound
  Future<void> playProfileUpdated() async {
    await playFeedback('profile_updated', HapticType.medium);
  }

  /// Play goal set sound
  Future<void> playGoalSet() async {
    await playFeedback('goal_set', HapticType.heavy);
  }

  /// Play focus mode start sound
  Future<void> playFocusModeStart() async {
    await playFeedback('focus_mode_start', HapticType.medium);
  }

  /// Play focus mode end sound
  Future<void> playFocusModeEnd() async {
    await playFeedback('focus_mode_end', HapticType.medium);
  }

  /// Play milestone reached sound
  Future<void> playMilestoneReached() async {
    await playFeedback('milestone_reached', HapticType.heavy);
  }

  /// Play settings changed sound
  Future<void> playSettingsChanged() async {
    await playFeedback('settings_changed', HapticType.light);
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
