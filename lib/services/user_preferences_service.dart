import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../utils/logger.dart';

/// User preferences for app settings and personalization
/// Syncs between local Hive storage and Firestore
class UserPreferencesService {
  static final UserPreferencesService _instance =
      UserPreferencesService._internal();
  factory UserPreferencesService() => _instance;
  UserPreferencesService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _boxName = 'user_preferences';
  static const String _collectionName = 'user_preferences';

  Box<dynamic>? _prefsBox;
  String? _userId;

  /// Initialize the service
  Future<void> initialize(String userId) async {
    _userId = userId;

    // Initialize Hive box
    if (!Hive.isBoxOpen(_boxName)) {
      _prefsBox = await Hive.openBox(_boxName);
    } else {
      _prefsBox = Hive.box(_boxName);
    }

    // Load preferences from Firestore
    await _syncFromFirestore();

    Logger.info('UserPreferencesService initialized for user: $userId');
  }

  /// Sync preferences from Firestore to local storage
  Future<void> _syncFromFirestore() async {
    if (_userId == null) return;

    try {
      final doc =
          await _firestore.collection(_collectionName).doc(_userId).get();

      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          // Update local preferences
          for (final entry in data.entries) {
            await _prefsBox?.put(entry.key, entry.value);
          }
          Logger.info('Preferences synced from Firestore');
        }
      }
    } catch (e) {
      Logger.error('Failed to sync preferences from Firestore: $e');
    }
  }

  /// Sync preferences from local storage to Firestore
  Future<void> _syncToFirestore() async {
    if (_userId == null || _prefsBox == null) return;

    try {
      final Map<String, dynamic> prefs = {};
      for (final key in _prefsBox!.keys) {
        prefs[key.toString()] = _prefsBox!.get(key);
      }

      await _firestore
          .collection(_collectionName)
          .doc(_userId)
          .set(prefs, SetOptions(merge: true));

      Logger.info('Preferences synced to Firestore');
    } catch (e) {
      Logger.error('Failed to sync preferences to Firestore: $e');
    }
  }

  // ========================================
  // STREAMING PREFERENCES
  // ========================================

  /// Get streaming enabled preference
  bool get streamingEnabled =>
      _prefsBox?.get('streaming_enabled', defaultValue: true) ?? true;

  /// Set streaming enabled preference
  Future<void> setStreamingEnabled(bool enabled) async {
    await _prefsBox?.put('streaming_enabled', enabled);
    await _syncToFirestore();
    Logger.info('Streaming preference set to: $enabled');
  }

  /// Get streaming speed preference (tokens per second)
  int get streamingSpeed =>
      _prefsBox?.get('streaming_speed', defaultValue: 50) ?? 50;

  /// Set streaming speed preference
  Future<void> setStreamingSpeed(int speed) async {
    await _prefsBox?.put('streaming_speed', speed);
    await _syncToFirestore();
  }

  /// Get show streaming stats preference
  bool get showStreamingStats =>
      _prefsBox?.get('show_streaming_stats', defaultValue: false) ?? false;

  /// Set show streaming stats preference
  Future<void> setShowStreamingStats(bool show) async {
    await _prefsBox?.put('show_streaming_stats', show);
    await _syncToFirestore();
  }

  // ========================================
  // AI TUTOR PREFERENCES
  // ========================================

  /// Get AI tutor personality
  String get aiTutorPersonality =>
      _prefsBox?.get('ai_tutor_personality', defaultValue: 'friendly') ??
      'friendly';

  /// Set AI tutor personality (friendly, professional, motivational, casual)
  Future<void> setAiTutorPersonality(String personality) async {
    await _prefsBox?.put('ai_tutor_personality', personality);
    await _syncToFirestore();
  }

  /// Get AI tutor verbosity level (1-5)
  int get aiTutorVerbosity =>
      _prefsBox?.get('ai_tutor_verbosity', defaultValue: 3) ?? 3;

  /// Set AI tutor verbosity level
  Future<void> setAiTutorVerbosity(int level) async {
    await _prefsBox?.put('ai_tutor_verbosity', level);
    await _syncToFirestore();
  }

  /// Get AI tutor explanation style
  String get aiTutorExplanationStyle =>
      _prefsBox?.get('ai_tutor_explanation_style', defaultValue: 'detailed') ??
      'detailed';

  /// Set AI tutor explanation style (brief, detailed, stepByStep, visual)
  Future<void> setAiTutorExplanationStyle(String style) async {
    await _prefsBox?.put('ai_tutor_explanation_style', style);
    await _syncToFirestore();
  }

  /// Get preferred AI model
  String get preferredAIModel =>
      _prefsBox?.get('preferred_ai_model', defaultValue: 'gpt-4') ?? 'gpt-4';

  /// Set preferred AI model (gpt-4, gpt-3.5-turbo, gemini, claude)
  Future<void> setPreferredAIModel(String model) async {
    await _prefsBox?.put('preferred_ai_model', model);
    await _syncToFirestore();
  }

  // ========================================
  // THEME & APPEARANCE
  // ========================================

  /// Get theme mode
  String get themeMode =>
      _prefsBox?.get('theme_mode', defaultValue: 'dark') ?? 'dark';

  /// Set theme mode (light, dark, system)
  Future<void> setThemeMode(String mode) async {
    await _prefsBox?.put('theme_mode', mode);
    await _syncToFirestore();
  }

  /// Get text size scale
  double get textSizeScale =>
      _prefsBox?.get('text_size_scale', defaultValue: 1.0) ?? 1.0;

  /// Set text size scale (0.8 - 1.5)
  Future<void> setTextSizeScale(double scale) async {
    await _prefsBox?.put('text_size_scale', scale);
    await _syncToFirestore();
  }

  /// Get animations enabled
  bool get animationsEnabled =>
      _prefsBox?.get('animations_enabled', defaultValue: true) ?? true;

  /// Set animations enabled
  Future<void> setAnimationsEnabled(bool enabled) async {
    await _prefsBox?.put('animations_enabled', enabled);
    await _syncToFirestore();
  }

  // ========================================
  // NOTIFICATIONS
  // ========================================

  /// Get push notifications enabled
  bool get pushNotificationsEnabled =>
      _prefsBox?.get('push_notifications', defaultValue: true) ?? true;

  /// Set push notifications enabled
  Future<void> setPushNotificationsEnabled(bool enabled) async {
    await _prefsBox?.put('push_notifications', enabled);
    await _syncToFirestore();
  }

  /// Get email notifications enabled
  bool get emailNotificationsEnabled =>
      _prefsBox?.get('email_notifications', defaultValue: true) ?? true;

  /// Set email notifications enabled
  Future<void> setEmailNotificationsEnabled(bool enabled) async {
    await _prefsBox?.put('email_notifications', enabled);
    await _syncToFirestore();
  }

  /// Get study reminders enabled
  bool get studyRemindersEnabled =>
      _prefsBox?.get('study_reminders', defaultValue: true) ?? true;

  /// Set study reminders enabled
  Future<void> setStudyRemindersEnabled(bool enabled) async {
    await _prefsBox?.put('study_reminders', enabled);
    await _syncToFirestore();
  }

  // ========================================
  // STUDY PREFERENCES
  // ========================================

  /// Get default study session duration (minutes)
  int get defaultStudyDuration =>
      _prefsBox?.get('default_study_duration', defaultValue: 25) ?? 25;

  /// Set default study session duration
  Future<void> setDefaultStudyDuration(int minutes) async {
    await _prefsBox?.put('default_study_duration', minutes);
    await _syncToFirestore();
  }

  /// Get auto-start next session
  bool get autoStartNextSession =>
      _prefsBox?.get('auto_start_next', defaultValue: false) ?? false;

  /// Set auto-start next session
  Future<void> setAutoStartNextSession(bool autoStart) async {
    await _prefsBox?.put('auto_start_next', autoStart);
    await _syncToFirestore();
  }

  /// Get focus mode enabled
  bool get focusModeEnabled =>
      _prefsBox?.get('focus_mode', defaultValue: false) ?? false;

  /// Set focus mode enabled
  Future<void> setFocusModeEnabled(bool enabled) async {
    await _prefsBox?.put('focus_mode', enabled);
    await _syncToFirestore();
  }

  // ========================================
  // GAMIFICATION PREFERENCES
  // ========================================

  /// Get show XP animations
  bool get showXPAnimations =>
      _prefsBox?.get('show_xp_animations', defaultValue: true) ?? true;

  /// Set show XP animations
  Future<void> setShowXPAnimations(bool show) async {
    await _prefsBox?.put('show_xp_animations', show);
    await _syncToFirestore();
  }

  /// Get show leaderboards
  bool get showLeaderboards =>
      _prefsBox?.get('show_leaderboards', defaultValue: true) ?? true;

  /// Set show leaderboards
  Future<void> setShowLeaderboards(bool show) async {
    await _prefsBox?.put('show_leaderboards', show);
    await _syncToFirestore();
  }

  /// Get competitive mode enabled
  bool get competitiveModeEnabled =>
      _prefsBox?.get('competitive_mode', defaultValue: true) ?? true;

  /// Set competitive mode enabled
  Future<void> setCompetitiveModeEnabled(bool enabled) async {
    await _prefsBox?.put('competitive_mode', enabled);
    await _syncToFirestore();
  }

  // ========================================
  // PRIVACY & SECURITY
  // ========================================

  /// Get analytics enabled
  bool get analyticsEnabled =>
      _prefsBox?.get('analytics_enabled', defaultValue: true) ?? true;

  /// Set analytics enabled
  Future<void> setAnalyticsEnabled(bool enabled) async {
    await _prefsBox?.put('analytics_enabled', enabled);
    await _syncToFirestore();
  }

  /// Get data sharing enabled
  bool get dataSharingEnabled =>
      _prefsBox?.get('data_sharing', defaultValue: false) ?? false;

  /// Set data sharing enabled
  Future<void> setDataSharingEnabled(bool enabled) async {
    await _prefsBox?.put('data_sharing', enabled);
    await _syncToFirestore();
  }

  /// Get crash reporting enabled
  bool get crashReportingEnabled =>
      _prefsBox?.get('crash_reporting', defaultValue: true) ?? true;

  /// Set crash reporting enabled
  Future<void> setCrashReportingEnabled(bool enabled) async {
    await _prefsBox?.put('crash_reporting', enabled);
    await _syncToFirestore();
  }

  // ========================================
  // VISUAL CONTENT & DIAGRAM PREFERENCES
  // ========================================

  /// Get diagram style preference
  /// Options: 'colorful', 'minimal', 'detailed', 'academic'
  String get diagramStyle =>
      _prefsBox?.get('diagram_style', defaultValue: 'colorful') ?? 'colorful';

  /// Set diagram style preference
  Future<void> setDiagramStyle(String style) async {
    await _prefsBox?.put('diagram_style', style);
    await _syncToFirestore();
    Logger.info('Diagram style set to: $style');
  }

  /// Get diagram complexity level
  /// Options: 'simple', 'moderate', 'advanced'
  String get diagramComplexity =>
      _prefsBox?.get('diagram_complexity', defaultValue: 'moderate') ??
      'moderate';

  /// Set diagram complexity level
  Future<void> setDiagramComplexity(String complexity) async {
    await _prefsBox?.put('diagram_complexity', complexity);
    await _syncToFirestore();
    Logger.info('Diagram complexity set to: $complexity');
  }

  /// Get diagram color scheme
  /// Options: 'standard', 'dark', 'light', 'colorblind'
  String get diagramColorScheme =>
      _prefsBox?.get('diagram_color_scheme', defaultValue: 'standard') ??
      'standard';

  /// Set diagram color scheme
  Future<void> setDiagramColorScheme(String scheme) async {
    await _prefsBox?.put('diagram_color_scheme', scheme);
    await _syncToFirestore();
    Logger.info('Diagram color scheme set to: $scheme');
  }

  /// Get diagram annotation density
  /// Options: 'minimal', 'standard', 'comprehensive'
  String get diagramAnnotationDensity =>
      _prefsBox?.get('diagram_annotation_density', defaultValue: 'standard') ??
      'standard';

  /// Set diagram annotation density
  Future<void> setDiagramAnnotationDensity(String density) async {
    await _prefsBox?.put('diagram_annotation_density', density);
    await _syncToFirestore();
    Logger.info('Diagram annotation density set to: $density');
  }

  /// Get auto-generate diagrams preference
  bool get autoGenerateDiagrams =>
      _prefsBox?.get('auto_generate_diagrams', defaultValue: true) ?? true;

  /// Set auto-generate diagrams preference
  Future<void> setAutoGenerateDiagrams(bool enabled) async {
    await _prefsBox?.put('auto_generate_diagrams', enabled);
    await _syncToFirestore();
    Logger.info('Auto-generate diagrams set to: $enabled');
  }

  /// Get diagram cache enabled
  bool get diagramCacheEnabled =>
      _prefsBox?.get('diagram_cache_enabled', defaultValue: true) ?? true;

  /// Set diagram cache enabled
  Future<void> setDiagramCacheEnabled(bool enabled) async {
    await _prefsBox?.put('diagram_cache_enabled', enabled);
    await _syncToFirestore();
    Logger.info('Diagram cache set to: $enabled');
  }

  /// Get show diagram analytics
  bool get showDiagramAnalytics =>
      _prefsBox?.get('show_diagram_analytics', defaultValue: false) ?? false;

  /// Set show diagram analytics
  Future<void> setShowDiagramAnalytics(bool show) async {
    await _prefsBox?.put('show_diagram_analytics', show);
    await _syncToFirestore();
  }

  // ========================================
  // ACCESSIBILITY
  // ========================================

  /// Get high contrast mode
  bool get highContrastMode =>
      _prefsBox?.get('high_contrast', defaultValue: false) ?? false;

  /// Set high contrast mode
  Future<void> setHighContrastMode(bool enabled) async {
    await _prefsBox?.put('high_contrast', enabled);
    await _syncToFirestore();
  }

  /// Get screen reader support
  bool get screenReaderSupport =>
      _prefsBox?.get('screen_reader', defaultValue: false) ?? false;

  /// Set screen reader support
  Future<void> setScreenReaderSupport(bool enabled) async {
    await _prefsBox?.put('screen_reader', enabled);
    await _syncToFirestore();
  }

  /// Get reduce motion
  bool get reduceMotion =>
      _prefsBox?.get('reduce_motion', defaultValue: false) ?? false;

  /// Set reduce motion
  Future<void> setReduceMotion(bool enabled) async {
    await _prefsBox?.put('reduce_motion', enabled);
    await _syncToFirestore();
  }

  // ========================================
  // ADVANCED SETTINGS
  // ========================================

  /// Get offline mode enabled
  bool get offlineModeEnabled =>
      _prefsBox?.get('offline_mode', defaultValue: false) ?? false;

  /// Set offline mode enabled
  Future<void> setOfflineModeEnabled(bool enabled) async {
    await _prefsBox?.put('offline_mode', enabled);
    await _syncToFirestore();
  }

  /// Get auto-sync enabled
  bool get autoSyncEnabled =>
      _prefsBox?.get('auto_sync', defaultValue: true) ?? true;

  /// Set auto-sync enabled
  Future<void> setAutoSyncEnabled(bool enabled) async {
    await _prefsBox?.put('auto_sync', enabled);
    await _syncToFirestore();
  }

  /// Get data saver mode
  bool get dataSaverMode =>
      _prefsBox?.get('data_saver', defaultValue: false) ?? false;

  /// Set data saver mode
  Future<void> setDataSaverMode(bool enabled) async {
    await _prefsBox?.put('data_saver', enabled);
    await _syncToFirestore();
  }

  // ========================================
  // UTILITY METHODS
  // ========================================

  /// Get all preferences as a map
  Map<String, dynamic> getAllPreferences() {
    if (_prefsBox == null) return {};

    final Map<String, dynamic> prefs = {};
    for (final key in _prefsBox!.keys) {
      prefs[key.toString()] = _prefsBox!.get(key);
    }
    return prefs;
  }

  /// Reset all preferences to defaults
  Future<void> resetToDefaults() async {
    await _prefsBox?.clear();
    await _syncToFirestore();
    Logger.info('Preferences reset to defaults');
  }

  /// Export preferences as JSON-compatible map
  Map<String, dynamic> exportPreferences() {
    return getAllPreferences();
  }

  /// Import preferences from JSON-compatible map
  Future<void> importPreferences(Map<String, dynamic> prefs) async {
    for (final entry in prefs.entries) {
      await _prefsBox?.put(entry.key, entry.value);
    }
    await _syncToFirestore();
    Logger.info('Preferences imported');
  }

  /// Listen to preference changes
  Stream<Map<String, dynamic>> watchPreferences() {
    if (_userId == null) return Stream.empty();

    return _firestore
        .collection(_collectionName)
        .doc(_userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.data() ?? {};
    });
  }

  /// Dispose resources
  Future<void> dispose() async {
    await _prefsBox?.close();
    _userId = null;
    Logger.info('UserPreferencesService disposed');
  }
}
