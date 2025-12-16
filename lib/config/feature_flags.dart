import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Feature Flags Service
/// Controls feature availability with remote config support
/// Enables A/B testing, gradual rollouts, and kill switches
class FeatureFlags {
  static final FeatureFlags _instance = FeatureFlags._internal();
  factory FeatureFlags() => _instance;
  FeatureFlags._internal();

  SharedPreferences? _prefs;
  Map<String, dynamic> _remoteFlags = {};
  bool _initialized = false;

  // ============================================================================
  // INITIALIZATION
  // ============================================================================

  Future<void> initialize() async {
    if (_initialized) return;

    _prefs = await SharedPreferences.getInstance();
    await _loadRemoteFlags();
    _initialized = true;

    debugPrint('✅ Feature flags initialized');
  }

  Future<void> _loadRemoteFlags() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('config')
          .doc('feature_flags')
          .get();

      if (doc.exists) {
        _remoteFlags = doc.data() ?? {};
        debugPrint('✅ Loaded ${_remoteFlags.length} remote feature flags');
      }
    } catch (e) {
      debugPrint('⚠️ Failed to load remote feature flags: $e');
    }
  }

  // ============================================================================
  // CORE FEATURES
  // ============================================================================

  /// AI Tutor feature (Gemini/OpenAI integration)
  bool get aiTutorEnabled => _getFlag('ai_tutor_enabled', defaultValue: true);

  /// Live voice chat with Gemini Live API
  bool get liveVoiceChatEnabled =>
      _getFlag('live_voice_chat_enabled', defaultValue: true);

  /// Podcast generation feature
  bool get podcastGenerationEnabled =>
      _getFlag('podcast_generation_enabled', defaultValue: true);

  /// Real-time battles
  bool get battlesEnabled => _getFlag('battles_enabled', defaultValue: true);

  /// Marketplace for user-generated content
  bool get marketplaceEnabled =>
      _getFlag('marketplace_enabled', defaultValue: true);

  /// Groups and study communities
  bool get groupsEnabled => _getFlag('groups_enabled', defaultValue: true);

  /// Premium subscription features
  bool get premiumFeaturesEnabled =>
      _getFlag('premium_features_enabled', defaultValue: true);

  // ============================================================================
  // GAMIFICATION
  // ============================================================================

  /// XP and leveling system
  bool get gamificationEnabled =>
      _getFlag('gamification_enabled', defaultValue: true);

  /// Streak system
  bool get streaksEnabled => _getFlag('streaks_enabled', defaultValue: true);

  /// Leaderboards
  bool get leaderboardsEnabled =>
      _getFlag('leaderboards_enabled', defaultValue: true);

  /// Achievements
  bool get achievementsEnabled =>
      _getFlag('achievements_enabled', defaultValue: true);

  /// LP (Learning Points) economy
  bool get lpEconomyEnabled =>
      _getFlag('lp_economy_enabled', defaultValue: true);

  // ============================================================================
  // UI/UX FEATURES
  // ============================================================================

  /// Haptic feedback
  bool get hapticsEnabled => _getFlag('haptics_enabled', defaultValue: true);

  /// Sound effects
  bool get soundsEnabled => _getFlag('sounds_enabled', defaultValue: true);

  /// In-app notifications
  bool get inAppNotificationsEnabled =>
      _getFlag('in_app_notifications_enabled', defaultValue: true);

  /// Push notifications
  bool get pushNotificationsEnabled =>
      _getFlag('push_notifications_enabled', defaultValue: true);

  /// Dark mode
  bool get darkModeEnabled => _getFlag('dark_mode_enabled', defaultValue: true);

  /// Animations
  bool get animationsEnabled =>
      _getFlag('animations_enabled', defaultValue: true);

  // ============================================================================
  // EXPERIMENTAL FEATURES
  // ============================================================================

  /// AI Image Generation
  bool get aiImageGenerationEnabled =>
      _getFlag('ai_image_generation_enabled', defaultValue: false);

  /// AI Video Generation
  bool get aiVideoGenerationEnabled =>
      _getFlag('ai_video_generation_enabled', defaultValue: false);

  /// AR Study Mode
  bool get arStudyModeEnabled =>
      _getFlag('ar_study_mode_enabled', defaultValue: false);

  /// Collaborative Study Sessions
  bool get collaborativeStudyEnabled =>
      _getFlag('collaborative_study_enabled', defaultValue: false);

  /// Beta features
  bool get betaFeaturesEnabled =>
      _getFlag('beta_features_enabled', defaultValue: kDebugMode);

  // ============================================================================
  // KILL SWITCHES
  // ============================================================================

  /// Emergency maintenance mode
  bool get maintenanceMode => _getFlag('maintenance_mode', defaultValue: false);

  /// Disable all AI features
  bool get aiKillSwitch => _getFlag('ai_kill_switch', defaultValue: false);

  /// Disable all payments
  bool get paymentsKillSwitch =>
      _getFlag('payments_kill_switch', defaultValue: false);

  /// Disable registration
  bool get registrationDisabled =>
      _getFlag('registration_disabled', defaultValue: false);

  // ============================================================================
  // A/B TESTING
  // ============================================================================

  /// Get A/B test variant for a given experiment
  String getExperimentVariant(String experimentId,
      {String defaultVariant = 'control'}) {
    final key = 'experiment_$experimentId';
    return _remoteFlags[key]?.toString() ??
        _prefs?.getString(key) ??
        defaultVariant;
  }

  /// Check if user is in treatment group
  bool isInTreatment(String experimentId) {
    return getExperimentVariant(experimentId) == 'treatment';
  }

  // ============================================================================
  // HELPER METHODS
  // ============================================================================

  bool _getFlag(String key, {required bool defaultValue}) {
    // Remote config takes priority
    if (_remoteFlags.containsKey(key)) {
      return _remoteFlags[key] == true;
    }

    // Then local preferences
    return _prefs?.getBool(key) ?? defaultValue;
  }

  /// Override a flag locally (for debugging)
  Future<void> setLocalFlag(String key, bool value) async {
    await _prefs?.setBool(key, value);
    debugPrint('🔧 Feature flag "$key" set to $value locally');
  }

  /// Clear all local overrides
  Future<void> clearLocalOverrides() async {
    final keys = _prefs?.getKeys().where((k) =>
            k.startsWith('experiment_') || _remoteFlags.containsKey(k)) ??
        [];

    for (final key in keys) {
      await _prefs?.remove(key);
    }
    debugPrint('🔧 Cleared all local feature flag overrides');
  }

  /// Force refresh remote flags
  Future<void> refresh() async {
    await _loadRemoteFlags();
  }

  /// Get all flags as a map (for debugging)
  Map<String, dynamic> getAllFlags() {
    return {
      'ai_tutor_enabled': aiTutorEnabled,
      'live_voice_chat_enabled': liveVoiceChatEnabled,
      'podcast_generation_enabled': podcastGenerationEnabled,
      'battles_enabled': battlesEnabled,
      'marketplace_enabled': marketplaceEnabled,
      'groups_enabled': groupsEnabled,
      'gamification_enabled': gamificationEnabled,
      'haptics_enabled': hapticsEnabled,
      'sounds_enabled': soundsEnabled,
      'maintenance_mode': maintenanceMode,
      'ai_kill_switch': aiKillSwitch,
      ..._remoteFlags,
    };
  }
}

/// Convenience getter
FeatureFlags get featureFlags => FeatureFlags();
