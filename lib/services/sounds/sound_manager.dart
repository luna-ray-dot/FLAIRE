import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

enum SoundEvent {
  // Messages
  messageSent,
  messageReceived,
  messageEdited,
  messageDeleted,
  mention,

  // Reactions & Interactions
  reaction,
  replyReceived,
  pinned,

  // Groups
  groupCreated,
  groupJoined,
  memberJoined,
  memberLeft,
  roleChanged,

  // Study Events
  flashcardFlip,
  flashcardCorrect,
  flashcardWrong,
  quizStarted,
  quizCompleted,
  studySessionStarted,
  studySessionCompleted,
  timerTick,
  timerComplete,

  // Achievements & Gamification
  achievementUnlocked,
  levelUp,
  streakMilestone,
  leaderboardRankUp,
  xpEarned,
  badgeEarned,
  questComplete,
  dailyReward,

  // Marketplace
  addToCart,
  removeFromCart,
  addToWishlist,
  purchase,
  saleReceived,
  itemUnlocked,

  // Verification & Account
  verificationApproved,
  verificationSubmitted,

  // Notifications
  notificationHigh,
  notificationNormal,
  notificationLow,
  alert,
  announcement,
  systemUpdate,
  promotion,

  // UI Interactions
  buttonPress,
  buttonPressAlt,
  toggle,
  swipe,
  success,
  error,
  warning,
  pageTransition,

  // Ambient Sounds (for study mode)
  ambientRain,
  ambientOcean,
  ambientForest,
  ambientWhiteNoise,
  ambientBrownNoise,
  ambientLofi,
}

enum SoundTheme {
  defaultTheme,
  minimal,
  playful,
  professional,
  retro,
  nature,
  sciFi,
}

enum HapticPattern {
  light,
  medium,
  heavy,
  success,
  warning,
  error,
  selection,
}

class SoundManager {
  static final SoundManager instance = SoundManager._();
  SoundManager._();

  final AudioPlayer _effectsPlayer = AudioPlayer();
  final AudioPlayer _ambientPlayer = AudioPlayer();
  final AudioCache _cache = AudioCache();

  SoundPreferences _prefs = SoundPreferences();
  SoundTheme _currentTheme = SoundTheme.defaultTheme;

  // Sound library - maps sound events to file paths by theme
  final Map<SoundTheme, Map<SoundEvent, String>> _soundLibrary = {
    SoundTheme.defaultTheme: {
      // Messages
      SoundEvent.messageSent: 'sounds/default/message_sent.mp3',
      SoundEvent.messageReceived: 'sounds/default/message_received.mp3',
      SoundEvent.messageEdited: 'sounds/default/message_edited.mp3',
      SoundEvent.messageDeleted: 'sounds/default/message_deleted.mp3',
      SoundEvent.mention: 'sounds/default/mention.mp3',
      SoundEvent.reaction: 'sounds/default/reaction.mp3',
      SoundEvent.replyReceived: 'sounds/default/reply.mp3',
      SoundEvent.pinned: 'sounds/default/pin.mp3',

      // Groups
      SoundEvent.groupCreated: 'sounds/default/group_created.mp3',
      SoundEvent.groupJoined: 'sounds/default/group_joined.mp3',
      SoundEvent.memberJoined: 'sounds/default/member_joined.mp3',
      SoundEvent.memberLeft: 'sounds/default/member_left.mp3',
      SoundEvent.roleChanged: 'sounds/default/role_changed.mp3',

      // Study
      SoundEvent.flashcardFlip: 'sounds/default/card_flip.mp3',
      SoundEvent.flashcardCorrect: 'sounds/default/correct.mp3',
      SoundEvent.flashcardWrong: 'sounds/default/wrong.mp3',
      SoundEvent.quizStarted: 'sounds/default/quiz_start.mp3',
      SoundEvent.quizCompleted: 'sounds/default/quiz_complete.mp3',
      SoundEvent.studySessionStarted: 'sounds/default/session_start.mp3',
      SoundEvent.studySessionCompleted: 'sounds/default/session_complete.mp3',
      SoundEvent.timerTick: 'sounds/default/timer_tick.mp3',
      SoundEvent.timerComplete: 'sounds/default/timer_complete.mp3',

      // Achievements & Gamification
      SoundEvent.achievementUnlocked: 'sounds/default/achievement.mp3',
      SoundEvent.levelUp: 'sounds/default/levelup.mp3',
      SoundEvent.streakMilestone: 'sounds/default/streak.mp3',
      SoundEvent.leaderboardRankUp: 'sounds/default/rank_up.mp3',
      SoundEvent.xpEarned: 'sounds/default/xp.mp3',
      SoundEvent.badgeEarned: 'sounds/default/badge.mp3',
      SoundEvent.questComplete: 'sounds/default/quest_complete.mp3',
      SoundEvent.dailyReward: 'sounds/default/daily_reward.mp3',

      // Marketplace
      SoundEvent.addToCart: 'sounds/default/add_to_cart.mp3',
      SoundEvent.removeFromCart: 'sounds/default/remove_from_cart.mp3',
      SoundEvent.addToWishlist: 'sounds/default/wishlist.mp3',
      SoundEvent.purchase: 'sounds/default/purchase.mp3',
      SoundEvent.saleReceived: 'sounds/default/sale.mp3',
      SoundEvent.itemUnlocked: 'sounds/default/unlock.mp3',

      // Verification
      SoundEvent.verificationApproved: 'sounds/default/verified.mp3',
      SoundEvent.verificationSubmitted: 'sounds/default/submitted.mp3',

      // Notifications
      SoundEvent.notificationHigh: 'sounds/default/notification_high.mp3',
      SoundEvent.notificationNormal: 'sounds/default/notification.mp3',
      SoundEvent.notificationLow: 'sounds/default/notification_low.mp3',
      SoundEvent.alert: 'sounds/default/alert.mp3',
      SoundEvent.announcement: 'sounds/default/announcement.mp3',
      SoundEvent.systemUpdate: 'sounds/default/system_update.mp3',
      SoundEvent.promotion: 'sounds/default/promotion.mp3',

      // UI
      SoundEvent.buttonPress: 'sounds/default/click.mp3',
      SoundEvent.buttonPressAlt: 'sounds/default/click_alt.mp3',
      SoundEvent.toggle: 'sounds/default/toggle.mp3',
      SoundEvent.swipe: 'sounds/default/swipe.mp3',
      SoundEvent.success: 'sounds/default/success.mp3',
      SoundEvent.error: 'sounds/default/error.mp3',
      SoundEvent.warning: 'sounds/default/warning.mp3',
      SoundEvent.pageTransition: 'sounds/default/page_turn.mp3',
    },
    SoundTheme.minimal: {
      SoundEvent.messageSent: 'sounds/minimal/tick.mp3',
      SoundEvent.messageReceived: 'sounds/minimal/pop.mp3',
      SoundEvent.flashcardCorrect: 'sounds/minimal/ding.mp3',
      SoundEvent.flashcardWrong: 'sounds/minimal/buzz.mp3',
      SoundEvent.achievementUnlocked: 'sounds/minimal/chime.mp3',
      SoundEvent.buttonPress: 'sounds/minimal/tap.mp3',
      // ... more minimal sounds
    },
    SoundTheme.playful: {
      SoundEvent.messageSent: 'sounds/playful/whoosh.mp3',
      SoundEvent.messageReceived: 'sounds/playful/boop.mp3',
      SoundEvent.flashcardCorrect: 'sounds/playful/yay.mp3',
      SoundEvent.flashcardWrong: 'sounds/playful/oops.mp3',
      SoundEvent.achievementUnlocked: 'sounds/playful/tada.mp3',
      SoundEvent.levelUp: 'sounds/playful/powerup.mp3',
      // ... more playful sounds
    },
  };

  // Ambient sounds
  final Map<SoundEvent, String> _ambientSounds = {
    SoundEvent.ambientRain: 'sounds/ambient/rain_loop.mp3',
    SoundEvent.ambientOcean: 'sounds/ambient/ocean_loop.mp3',
    SoundEvent.ambientForest: 'sounds/ambient/forest_loop.mp3',
    SoundEvent.ambientWhiteNoise: 'sounds/ambient/white_noise_loop.mp3',
    SoundEvent.ambientBrownNoise: 'sounds/ambient/brown_noise_loop.mp3',
    SoundEvent.ambientLofi: 'sounds/ambient/lofi_loop.mp3',
  };

  // Haptic feedback patterns
  final Map<HapticPattern, Function> _hapticPatterns = {
    HapticPattern.light: () => HapticFeedback.lightImpact(),
    HapticPattern.medium: () => HapticFeedback.mediumImpact(),
    HapticPattern.heavy: () => HapticFeedback.heavyImpact(),
    HapticPattern.success: () async {
      await HapticFeedback.lightImpact();
      await Future.delayed(const Duration(milliseconds: 50));
      await HapticFeedback.lightImpact();
    },
    HapticPattern.warning: () async {
      await HapticFeedback.mediumImpact();
      await Future.delayed(const Duration(milliseconds: 100));
      await HapticFeedback.mediumImpact();
    },
    HapticPattern.error: () async {
      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 50));
      await HapticFeedback.heavyImpact();
      await Future.delayed(const Duration(milliseconds: 50));
      await HapticFeedback.heavyImpact();
    },
    HapticPattern.selection: () => HapticFeedback.selectionClick(),
  };

  // Initialize sound manager
  Future<void> initialize() async {
    _prefs = await SoundPreferences.load();
    _currentTheme = _prefs.theme;

    // Preload common sounds
    await _preloadSounds();
  }

  // Play sound effect
  Future<void> playSound(
    SoundEvent event, {
    double? volume,
    bool withHaptic = false,
  }) async {
    if (!_prefs.soundEnabled) return;

    final category = _getSoundCategory(event);
    if (!_prefs.isCategoryEnabled(category)) return;

    final soundFile = _getSoundFile(event);
    if (soundFile == null) return;

    final finalVolume = (volume ?? 1.0) *
        _prefs.masterVolume *
        _prefs.getCategoryVolume(category);

    try {
      await _effectsPlayer.play(
        AssetSource(soundFile),
        volume: finalVolume,
      );

      if (withHaptic && _prefs.enableHaptics) {
        await playHaptic(_getHapticForEvent(event));
      }
    } catch (e) {
      print('Error playing sound: $e');
    }
  }

  // Play sound with haptic feedback
  Future<void> playSoundWithHaptic(
    SoundEvent event, {
    HapticPattern pattern = HapticPattern.light,
  }) async {
    await playSound(event);
    if (_prefs.enableHaptics) {
      await playHaptic(pattern);
    }
  }

  // Play haptic feedback
  Future<void> playHaptic(HapticPattern pattern) async {
    if (!_prefs.enableHaptics) return;

    try {
      await _hapticPatterns[pattern]?.call();
    } catch (e) {
      print('Error playing haptic: $e');
    }
  }

  // Play ambient sound (looping)
  Future<void> playAmbient(SoundEvent ambientEvent) async {
    if (!_prefs.soundEnabled || !_prefs.enableAmbient) return;

    final soundFile = _ambientSounds[ambientEvent];
    if (soundFile == null) return;

    try {
      await _ambientPlayer.play(
        AssetSource(soundFile),
        volume: _prefs.masterVolume * _prefs.ambientVolume,
      );
      await _ambientPlayer.setReleaseMode(ReleaseMode.loop);
    } catch (e) {
      print('Error playing ambient sound: $e');
    }
  }

  // Stop ambient sound
  Future<void> stopAmbient() async {
    await _ambientPlayer.stop();
  }

  // Set ambient volume
  Future<void> setAmbientVolume(double volume) async {
    await _ambientPlayer.setVolume(volume * _prefs.masterVolume);
  }

  // Change sound theme
  Future<void> setTheme(SoundTheme theme) async {
    _currentTheme = theme;
    _prefs = _prefs.copyWith(theme: theme);
    await _prefs.save();
  }

  // Update preferences
  Future<void> updatePreferences(SoundPreferences prefs) async {
    _prefs = prefs;
    await _prefs.save();
  }

  // Helper methods
  String? _getSoundFile(SoundEvent event) {
    // Try current theme first
    var file = _soundLibrary[_currentTheme]?[event];

    // Fallback to default theme if not found
    file ??= _soundLibrary[SoundTheme.defaultTheme]?[event];

    return file;
  }

  SoundCategory _getSoundCategory(SoundEvent event) {
    if ([
      SoundEvent.messageSent,
      SoundEvent.messageReceived,
      SoundEvent.messageEdited,
      SoundEvent.messageDeleted,
      SoundEvent.mention,
      SoundEvent.reaction,
      SoundEvent.replyReceived,
    ].contains(event)) {
      return SoundCategory.messages;
    }

    if ([
      SoundEvent.flashcardFlip,
      SoundEvent.flashcardCorrect,
      SoundEvent.flashcardWrong,
      SoundEvent.quizStarted,
      SoundEvent.quizCompleted,
      SoundEvent.studySessionStarted,
      SoundEvent.studySessionCompleted,
      SoundEvent.timerTick,
      SoundEvent.timerComplete,
    ].contains(event)) {
      return SoundCategory.study;
    }

    if ([
      SoundEvent.achievementUnlocked,
      SoundEvent.levelUp,
      SoundEvent.streakMilestone,
      SoundEvent.leaderboardRankUp,
      SoundEvent.xpEarned,
    ].contains(event)) {
      return SoundCategory.achievements;
    }

    if ([
      SoundEvent.notificationHigh,
      SoundEvent.notificationNormal,
      SoundEvent.notificationLow,
      SoundEvent.alert,
    ].contains(event)) {
      return SoundCategory.notifications;
    }

    return SoundCategory.ui;
  }

  HapticPattern _getHapticForEvent(SoundEvent event) {
    switch (event) {
      case SoundEvent.flashcardCorrect:
      case SoundEvent.achievementUnlocked:
      case SoundEvent.success:
        return HapticPattern.success;

      case SoundEvent.flashcardWrong:
      case SoundEvent.error:
        return HapticPattern.error;

      case SoundEvent.warning:
      case SoundEvent.alert:
        return HapticPattern.warning;

      case SoundEvent.buttonPress:
      case SoundEvent.toggle:
        return HapticPattern.selection;

      default:
        return HapticPattern.light;
    }
  }

  Future<void> _preloadSounds() async {
    // Preload commonly used sounds for better performance
    final commonSounds = [
      SoundEvent.messageSent,
      SoundEvent.messageReceived,
      SoundEvent.flashcardCorrect,
      SoundEvent.flashcardWrong,
      SoundEvent.buttonPress,
    ];

    for (var event in commonSounds) {
      final soundFile = _getSoundFile(event);
      if (soundFile != null) {
        try {
          await _cache.load(soundFile);
        } catch (e) {
          print('Error preloading sound $soundFile: $e');
        }
      }
    }
  }

  // Dispose
  void dispose() {
    _effectsPlayer.dispose();
    _ambientPlayer.dispose();
  }
}

enum SoundCategory {
  messages,
  study,
  achievements,
  notifications,
  ui,
}

class SoundPreferences {
  final bool soundEnabled;
  final bool enableHaptics;
  final bool enableAmbient;
  final double masterVolume;
  final double ambientVolume;
  final SoundTheme theme;
  final Map<SoundCategory, bool> categoryEnabled;
  final Map<SoundCategory, double> categoryVolumes;

  SoundPreferences({
    this.soundEnabled = true,
    this.enableHaptics = true,
    this.enableAmbient = false,
    this.masterVolume = 0.7,
    this.ambientVolume = 0.3,
    this.theme = SoundTheme.defaultTheme,
    Map<SoundCategory, bool>? categoryEnabled,
    Map<SoundCategory, double>? categoryVolumes,
  })  : categoryEnabled = categoryEnabled ??
            {for (var cat in SoundCategory.values) cat: true},
        categoryVolumes =
            categoryVolumes ?? {for (var cat in SoundCategory.values) cat: 1.0};

  bool isCategoryEnabled(SoundCategory category) =>
      categoryEnabled[category] ?? true;

  double getCategoryVolume(SoundCategory category) =>
      categoryVolumes[category] ?? 1.0;

  SoundPreferences copyWith({
    bool? soundEnabled,
    bool? enableHaptics,
    bool? enableAmbient,
    double? masterVolume,
    double? ambientVolume,
    SoundTheme? theme,
    Map<SoundCategory, bool>? categoryEnabled,
    Map<SoundCategory, double>? categoryVolumes,
  }) {
    return SoundPreferences(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      enableHaptics: enableHaptics ?? this.enableHaptics,
      enableAmbient: enableAmbient ?? this.enableAmbient,
      masterVolume: masterVolume ?? this.masterVolume,
      ambientVolume: ambientVolume ?? this.ambientVolume,
      theme: theme ?? this.theme,
      categoryEnabled: categoryEnabled ?? this.categoryEnabled,
      categoryVolumes: categoryVolumes ?? this.categoryVolumes,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sound_prefs', jsonEncode(toJson()));
  }

  static Future<SoundPreferences> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('sound_prefs');
    if (json == null) return SoundPreferences();
    return SoundPreferences.fromJson(jsonDecode(json));
  }

  Map<String, dynamic> toJson() {
    return {
      'soundEnabled': soundEnabled,
      'enableHaptics': enableHaptics,
      'enableAmbient': enableAmbient,
      'masterVolume': masterVolume,
      'ambientVolume': ambientVolume,
      'theme': theme.name,
      'categoryEnabled': categoryEnabled.map((k, v) => MapEntry(k.name, v)),
      'categoryVolumes': categoryVolumes.map((k, v) => MapEntry(k.name, v)),
    };
  }

  factory SoundPreferences.fromJson(Map<String, dynamic> json) {
    return SoundPreferences(
      soundEnabled: json['soundEnabled'] as bool,
      enableHaptics: json['enableHaptics'] as bool,
      enableAmbient: json['enableAmbient'] as bool? ?? false,
      masterVolume: json['masterVolume'] as double,
      ambientVolume: json['ambientVolume'] as double? ?? 0.3,
      theme: SoundTheme.values.byName(json['theme'] as String),
      categoryEnabled: (json['categoryEnabled'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(SoundCategory.values.byName(k), v as bool),
      ),
      categoryVolumes: (json['categoryVolumes'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(SoundCategory.values.byName(k), v as double),
      ),
    );
  }
}
