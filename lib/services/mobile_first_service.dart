import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter/material.dart';
import '../models/offline_data.dart';
import '../utils/logger.dart';

/// Mobile-first service for offline capabilities, voice commands, and mobile optimizations
class MobileFirstService extends ChangeNotifier {
  factory MobileFirstService() => _instance;
  MobileFirstService._internal();
  static final MobileFirstService _instance = MobileFirstService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late SharedPreferences _prefs;
  final Connectivity _connectivity = Connectivity();
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  bool _isOnline = true;
  bool _isInitialized = false;

  // UI state used by Consumers
  bool isLoading = false;
  bool hasError = false;
  String? errorMessage;

  // Gesture settings
  bool gesturesEnabled = true;
  double gestureSensitivity = 0.5;

  // Voice settings and history
  bool voiceCommandsEnabled = true;
  String selectedLanguage = 'en-US';
  final List<VoiceCommand> voiceCommandHistory = [];

  // Widgets management
  final List<AppWidget> availableWidgets = [];

  /// Initialize mobile-first service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize preferences
      _prefs = await SharedPreferences.getInstance();

      // Initialize connectivity monitoring
      await _initializeConnectivity();

      // Initialize speech services
      await _initializeSpeechServices();

      // Initialize offline storage
      await _initializeOfflineStorage();

      // Start sync process
      _startSyncProcess();

      _isInitialized = true;
      Logger.info('Mobile-first service initialized successfully');
    } catch (e) {
      Logger.error('Error initializing mobile-first service: $e');
      rethrow;
    }
  }

  // ============================================================================
  // Gesture controls API
  // ============================================================================

  Future<void> loadGestureSettings() async {
    try {
      final prefs = _prefs;
      gesturesEnabled = prefs.getBool('gestures_enabled') ?? true;
      gestureSensitivity = prefs.getDouble('gesture_sensitivity') ?? 0.5;
      notifyListeners();
    } catch (e) {
      Logger.error('Failed to load gesture settings: $e');
    }
  }

  Future<void> saveGestureSettings({
    required bool enabled,
    required double sensitivity,
  }) async {
    try {
      gesturesEnabled = enabled;
      gestureSensitivity = sensitivity.clamp(0.0, 1.0);
      await _prefs.setBool('gestures_enabled', gesturesEnabled);
      await _prefs.setDouble('gesture_sensitivity', gestureSensitivity);
      notifyListeners();
    } catch (e) {
      Logger.error('Failed to save gesture settings: $e');
    }
  }

  Future<void> toggleGestures(bool enabled) async {
    await saveGestureSettings(
        enabled: enabled, sensitivity: gestureSensitivity);
  }

  // ============================================================================
  // Voice commands API
  // ============================================================================

  Future<void> loadVoiceSettings() async {
    try {
      final prefs = _prefs;
      voiceCommandsEnabled = prefs.getBool('voice_enabled') ?? true;
      selectedLanguage = prefs.getString('voice_lang') ?? 'en-US';
      notifyListeners();
    } catch (e) {
      Logger.error('Failed to load voice settings: $e');
    }
  }

  Future<void> saveVoiceSettings({
    required String language,
    required bool wakeWordEnabled,
    required bool voiceFeedbackEnabled,
  }) async {
    try {
      selectedLanguage = language;
      await _flutterTts.setLanguage(language);
      await _prefs.setString('voice_lang', language);
      await _prefs.setBool('voice_wake_word', wakeWordEnabled);
      await _prefs.setBool('voice_feedback', voiceFeedbackEnabled);
      notifyListeners();
    } catch (e) {
      Logger.error('Failed to save voice settings: $e');
    }
  }

  Future<void> toggleVoiceCommands(bool enabled) async {
    voiceCommandsEnabled = enabled;
    await _prefs.setBool('voice_enabled', enabled);
    notifyListeners();
  }

  Future<String> startVoiceRecognition() async {
    try {
      if (!await _speechToText.initialize()) {
        return 'Speech recognition not available';
      }
      String recognizedText = '';
      await _speechToText.listen(
          onResult: (r) => recognizedText = r.recognizedWords);
      await Future.delayed(const Duration(seconds: 3));
      await _speechToText.stop();
      if (recognizedText.isEmpty) {
        return 'No speech detected';
      }
      // store to history
      voiceCommandHistory.insert(
        0,
        VoiceCommand(
          phrase: recognizedText,
          action: _classifyCommand(recognizedText),
          timestamp: DateTime.now(),
          wasSuccessful: true,
        ),
      );
      if (voiceCommandHistory.length > 20) {
        voiceCommandHistory.removeLast();
      }
      notifyListeners();
      return recognizedText;
    } catch (e) {
      Logger.error('startVoiceRecognition failed: $e');
      return 'Error starting voice recognition';
    }
  }

  Future<void> stopVoiceRecognition() async {
    try {
      await _speechToText.stop();
    } catch (e) {
      Logger.error('stopVoiceRecognition failed: $e');
    }
  }

  /// Initialize connectivity monitoring
  Future<void> _initializeConnectivity() async {
    try {
      // Check initial connectivity
      final result = await _connectivity.checkConnectivity();
      _isOnline =
          result.isNotEmpty && !result.contains(ConnectivityResult.none);

      // Listen for connectivity changes
      _connectivitySubscription =
          _connectivity.onConnectivityChanged.listen((results) {
        final result =
            results.isNotEmpty ? results.first : ConnectivityResult.none;
        final wasOnline = _isOnline;
        _isOnline = result != ConnectivityResult.none;

        if (!wasOnline && _isOnline) {
          // Came back online - trigger sync
          _triggerSync();
        } else if (wasOnline && !_isOnline) {
          // Went offline - prepare for offline mode
          _prepareOfflineMode();
        }
      });
    } catch (e) {
      Logger.error('Error initializing connectivity: $e');
    }
  }

  /// Initialize speech services
  Future<void> _initializeSpeechServices() async {
    try {
      // Initialize speech to text
      await _speechToText.initialize();

      // Initialize text to speech
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
    } catch (e) {
      Logger.error('Error initializing speech services: $e');
    }
  }

  /// Initialize offline storage
  Future<void> _initializeOfflineStorage() async {
    try {
      final prefs = _prefs;

      // Check if offline data exists
      final offlineDataExists = prefs.containsKey('offline_data');
      if (!offlineDataExists) {
        // Initialize empty offline data
        await _saveOfflineData(OfflineData.empty());
      }
    } catch (e) {
      Logger.error('Error initializing offline storage: $e');
    }
  }

  /// Start automatic sync process
  void _startSyncProcess() {
    // Sync every 5 minutes when online
    Timer.periodic(const Duration(minutes: 5), (timer) {
      if (_isOnline) {
        _triggerSync();
      }
    });
  }

  /// Trigger data synchronization
  Future<void> _triggerSync() async {
    try {
      if (!_isOnline) return;

      final offlineData = await _getOfflineData();
      if (offlineData.pendingChanges.isEmpty) return;

      Logger.info(
          'Starting sync process with ${offlineData.pendingChanges.length} pending changes');

      // Sync pending changes
      for (final change in offlineData.pendingChanges) {
        await _syncChange(change);
      }

      // Clear pending changes after successful sync
      offlineData.pendingChanges.clear();
      await _saveOfflineData(offlineData);

      Logger.info('Sync process completed successfully');
    } catch (e) {
      Logger.error('Error during sync: $e');
    }
  }

  /// Prepare for offline mode
  Future<void> _prepareOfflineMode() async {
    try {
      Logger.info('Preparing for offline mode');

      // Download essential data for offline use
      await _downloadEssentialData();

      // Cache frequently accessed data
      await _cacheFrequentData();
    } catch (e) {
      Logger.error('Error preparing offline mode: $e');
    }
  }

  /// Download essential data for offline use
  Future<void> _downloadEssentialData() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Download user profile
      await _downloadUserProfile(userId);

      // Download study materials
      await _downloadStudyMaterials(userId);

      // Download flashcards
      await _downloadFlashcards(userId);

      // Download recent study sessions
      await _downloadRecentSessions(userId);
    } catch (e) {
      Logger.error('Error downloading essential data: $e');
    }
  }

  /// Cache frequently accessed data
  Future<void> _cacheFrequentData() async {
    try {
      // Cache app settings
      await _cacheAppSettings();

      // Cache user preferences
      await _cacheUserPreferences();

      // Cache study goals
      await _cacheStudyGoals();
    } catch (e) {
      Logger.error('Error caching frequent data: $e');
    }
  }

  /// Sync individual change
  Future<void> _syncChange(PendingChange change) async {
    try {
      switch (change.type) {
        case 'study_session':
          await _syncStudySession(change.data);
          break;
        case 'flashcard_review':
          await _syncFlashcardReview(change.data);
          break;
        case 'user_progress':
          await _syncUserProgress(change.data);
          break;
        case 'achievement':
          await _syncAchievement(change.data);
          break;
        default:
          Logger.warning('Unknown change type: ${change.type}');
      }
    } catch (e) {
      Logger.error('Error syncing change: $e');
      // Mark change as failed for retry without mutating final fields
      final offlineData = await _getOfflineData();
      final idx =
          offlineData.pendingChanges.indexWhere((c) => c.id == change.id);
      if (idx != -1) {
        final updated = PendingChange(
          id: change.id,
          type: change.type,
          data: change.data,
          timestamp: change.timestamp,
          retryCount: change.retryCount + 1,
        );
        offlineData.pendingChanges[idx] = updated;

        // Remove change after 3 failed attempts
        if (updated.retryCount >= 3) {
          offlineData.pendingChanges.removeAt(idx);
        }
        await _saveOfflineData(offlineData);
      }
    }
  }

  /// Add pending change for offline sync
  Future<void> addPendingChange({
    required String type,
    required Map<String, dynamic> data,
  }) async {
    try {
      final offlineData = await _getOfflineData();

      final change = PendingChange(
        id: 'change_${DateTime.now().millisecondsSinceEpoch}',
        type: type,
        data: data,
        timestamp: DateTime.now(),
        retryCount: 0,
      );

      offlineData.pendingChanges.add(change);
      await _saveOfflineData(offlineData);

      // If online, try to sync immediately
      if (_isOnline) {
        await _syncChange(change);
      }
    } catch (e) {
      Logger.error('Error adding pending change: $e');
    }
  }

  /// Voice command processing (no-arg: capture from mic)
  Future<String> processVoiceCommand() async {
    try {
      if (!await _speechToText.initialize()) {
        return 'Speech recognition not available';
      }

      String recognizedText = '';

      await _speechToText.listen(
        onResult: (result) {
          recognizedText = result.recognizedWords;
        },
      );

      // Wait for speech recognition to complete
      await Future.delayed(const Duration(seconds: 3));

      return _executeVoiceCommand(recognizedText);
    } catch (e) {
      Logger.error('Error processing voice command: $e');
      return 'Error processing voice command';
    }
  }

  /// Execute voice command
  String _executeVoiceCommand(String command) {
    final lowerCommand = command.toLowerCase();

    if (lowerCommand.contains('start study')) {
      return 'Starting study session';
    } else if (lowerCommand.contains('show flashcards')) {
      return 'Opening flashcards';
    } else if (lowerCommand.contains('show progress')) {
      return 'Showing progress';
    } else if (lowerCommand.contains('show achievements')) {
      return 'Showing achievements';
    } else if (lowerCommand.contains('start battle')) {
      return 'Starting battle';
    } else if (lowerCommand.contains('help')) {
      return 'Available commands: start study, show flashcards, show progress, show achievements, start battle';
    } else {
      return 'Command not recognized. Say "help" for available commands.';
    }
  }

  /// Process a provided command string (UI-supplied)
  Future<void> processVoiceCommandFromText(String command) async {
    try {
      final result = _executeVoiceCommand(command);
      voiceCommandHistory.insert(
        0,
        VoiceCommand(
          phrase: command,
          action: _classifyCommand(command),
          timestamp: DateTime.now(),
          wasSuccessful: true,
        ),
      );
      // Optional spoken feedback
      final feedbackEnabled = _prefs.getBool('voice_feedback') ?? true;
      if (feedbackEnabled) {
        await speak(result);
      }
      notifyListeners();
    } catch (e) {
      Logger.error('Error processing voice command text: $e');
    }
  }

  String _classifyCommand(String command) {
    final lower = command.toLowerCase();
    if (lower.contains('study')) return 'study';
    if (lower.contains('navigate') || lower.contains('open')) {
      return 'navigation';
    }
    if (lower.contains('battle')) return 'battle';
    return 'general';
  }

  /// Text to speech
  Future<void> speak(String text) async {
    try {
      await _flutterTts.speak(text);
    } catch (e) {
      Logger.error('Error with text to speech: $e');
    }
  }

  /// Stop speech
  Future<void> stopSpeaking() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      Logger.error('Error stopping speech: $e');
    }
  }

  // =============================================================================
  // Widgets management operations (for WidgetManagementScreen)
  // =============================================================================
  Future<void> getAvailableWidgets() async {
    try {
      isLoading = true;
      hasError = false;
      errorMessage = null;
      notifyListeners();

      await Future.delayed(const Duration(milliseconds: 200));
      availableWidgets
        ..clear()
        ..addAll([
          AppWidget(
            id: 'w1',
            name: 'Study Timer',
            description: 'Pomodoro-style study timer',
            category: 'study',
            type: 'study_timer',
            isEnabled: true,
          ),
          AppWidget(
            id: 'w2',
            name: 'Quick Flashcards',
            description: 'Review your next deck quickly',
            category: 'study',
            type: 'flashcard_quick',
          ),
          AppWidget(
            id: 'w3',
            name: 'Battle Status',
            description: 'Shows your active battles',
            category: 'battle',
            type: 'battle_status',
          ),
          AppWidget(
            id: 'w4',
            name: 'Progress Chart',
            description: 'Weekly progress summary',
            category: 'progress',
            type: 'progress_chart',
          ),
          AppWidget(
            id: 'w5',
            name: 'Quick Actions',
            description: 'One-tap to start studying',
            category: 'actions',
            type: 'quick_actions',
          ),
        ]);
    } catch (e) {
      hasError = true;
      errorMessage = 'Failed to load widgets';
      Logger.error('getAvailableWidgets error: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> toggleWidget(String id, bool enabled) async {
    try {
      final idx = availableWidgets.indexWhere((w) => w.id == id);
      if (idx != -1) {
        availableWidgets[idx].isEnabled = enabled;
        notifyListeners();
      }
    } catch (e) {
      Logger.error('toggleWidget failed: $e');
    }
  }

  /// Get offline data
  Future<OfflineData> _getOfflineData() async {
    try {
      final prefs = _prefs;
      final dataString = prefs.getString('offline_data');

      if (dataString != null) {
        final dataMap = jsonDecode(dataString) as Map<String, dynamic>;
        return OfflineData.fromMap(dataMap);
      }

      return OfflineData.empty();
    } catch (e) {
      Logger.error('Error getting offline data: $e');
      return OfflineData.empty();
    }
  }

  /// Save offline data
  Future<void> _saveOfflineData(OfflineData data) async {
    try {
      final prefs = _prefs;
      final dataString = jsonEncode(data.toMap());
      await prefs.setString('offline_data', dataString);
    } catch (e) {
      Logger.error('Error saving offline data: $e');
    }
  }

  /// Download user profile
  Future<void> _downloadUserProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (doc.exists) {
        final prefs = _prefs;
        await prefs.setString('offline_user_profile', jsonEncode(doc.data()));
      }
    } catch (e) {
      Logger.error('Error downloading user profile: $e');
    }
  }

  /// Download study materials
  Future<void> _downloadStudyMaterials(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('study_materials')
          .where('userId', isEqualTo: userId)
          .limit(50)
          .get();

      final materials = snapshot.docs.map((doc) => doc.data()).toList();

      final prefs = _prefs;
      await prefs.setString('offline_study_materials', jsonEncode(materials));
    } catch (e) {
      Logger.error('Error downloading study materials: $e');
    }
  }

  /// Download flashcards
  Future<void> _downloadFlashcards(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('flashcards')
          .where('userId', isEqualTo: userId)
          .limit(100)
          .get();

      final flashcards = snapshot.docs.map((doc) => doc.data()).toList();

      final prefs = _prefs;
      await prefs.setString('offline_flashcards', jsonEncode(flashcards));
    } catch (e) {
      Logger.error('Error downloading flashcards: $e');
    }
  }

  /// Download recent study sessions
  Future<void> _downloadRecentSessions(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .orderBy('startTime', descending: true)
          .limit(20)
          .get();

      final sessions = snapshot.docs.map((doc) => doc.data()).toList();

      final prefs = _prefs;
      await prefs.setString('offline_study_sessions', jsonEncode(sessions));
    } catch (e) {
      Logger.error('Error downloading study sessions: $e');
    }
  }

  /// Cache app settings
  Future<void> _cacheAppSettings() async {
    try {
      final prefs = _prefs;

      // Cache theme settings
      final themeSettings = {
        'isDarkMode': prefs.getBool('isDarkMode') ?? false,
        'primaryColor': prefs.getString('primaryColor') ?? '#2196F3',
        'accentColor': prefs.getString('accentColor') ?? '#FF4081',
      };

      await prefs.setString('cached_theme_settings', jsonEncode(themeSettings));
    } catch (e) {
      Logger.error('Error caching app settings: $e');
    }
  }

  /// Cache user preferences
  Future<void> _cacheUserPreferences() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final doc =
          await _firestore.collection('user_preferences').doc(userId).get();
      if (doc.exists) {
        final prefs = _prefs;
        await prefs.setString(
            'cached_user_preferences', jsonEncode(doc.data()));
      }
    } catch (e) {
      Logger.error('Error caching user preferences: $e');
    }
  }

  /// Cache study goals
  Future<void> _cacheStudyGoals() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      final snapshot = await _firestore
          .collection('study_goals')
          .where('userId', isEqualTo: userId)
          .get();

      final goals = snapshot.docs.map((doc) => doc.data()).toList();

      final prefs = _prefs;
      await prefs.setString('cached_study_goals', jsonEncode(goals));
    } catch (e) {
      Logger.error('Error caching study goals: $e');
    }
  }

  /// Sync study session
  Future<void> _syncStudySession(Map<String, dynamic> data) async {
    try {
      await _firestore.collection('study_sessions').add(data);
    } catch (e) {
      Logger.error('Error syncing study session: $e');
      rethrow;
    }
  }

  /// Sync flashcard review
  Future<void> _syncFlashcardReview(Map<String, dynamic> data) async {
    try {
      await _firestore.collection('flashcard_reviews').add(data);
    } catch (e) {
      Logger.error('Error syncing flashcard review: $e');
      rethrow;
    }
  }

  /// Sync user progress
  Future<void> _syncUserProgress(Map<String, dynamic> data) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      await _firestore.collection('user_progress').doc(userId).update(data);
    } catch (e) {
      Logger.error('Error syncing user progress: $e');
      rethrow;
    }
  }

  /// Sync achievement
  Future<void> _syncAchievement(Map<String, dynamic> data) async {
    try {
      await _firestore.collection('achievements').add(data);
    } catch (e) {
      Logger.error('Error syncing achievement: $e');
      rethrow;
    }
  }

  /// Check if device is online
  bool get isOnline => _isOnline;

  /// Get offline data for UI
  Future<Map<String, dynamic>> getOfflineDataForUI() async {
    try {
      final prefs = _prefs;

      return {
        'userProfile': prefs.getString('offline_user_profile'),
        'studyMaterials': prefs.getString('offline_study_materials'),
        'flashcards': prefs.getString('offline_flashcards'),
        'studySessions': prefs.getString('offline_study_sessions'),
        'themeSettings': prefs.getString('cached_theme_settings'),
        'userPreferences': prefs.getString('cached_user_preferences'),
        'studyGoals': prefs.getString('cached_study_goals'),
      };
    } catch (e) {
      Logger.error('Error getting offline data for UI: $e');
      return {};
    }
  }

  /// Clear offline data
  Future<void> clearOfflineData() async {
    try {
      final prefs = _prefs;
      await prefs.remove('offline_data');
      await prefs.remove('offline_user_profile');
      await prefs.remove('offline_study_materials');
      await prefs.remove('offline_flashcards');
      await prefs.remove('offline_study_sessions');
      await prefs.remove('cached_theme_settings');
      await prefs.remove('cached_user_preferences');
      await prefs.remove('cached_study_goals');
    } catch (e) {
      Logger.error('Error clearing offline data: $e');
    }
  }

  /// Dispose resources
  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _flutterTts.stop();
    super.dispose();
  }
}

/// Voice command history entry
class VoiceCommand {
  VoiceCommand({
    required this.phrase,
    required this.action,
    required this.timestamp,
    this.wasSuccessful = true,
  });
  final String phrase;
  final String action; // study, navigation, battle, general
  final DateTime timestamp;
  final bool wasSuccessful;
}

/// App widget model used by widget management screen
class AppWidget {
  AppWidget({
    required this.id,
    required this.name,
    required this.description,
    required this.category, // study, battle, progress, actions
    required this.type, // study_timer, flashcard_quick, etc.
    this.isEnabled = false,
    this.showOnHome = false,
    this.autoRefresh = true,
  });
  final String id;
  final String name;
  final String description;
  final String category;
  final String type;
  bool isEnabled;
  bool showOnHome;
  bool autoRefresh;
}
