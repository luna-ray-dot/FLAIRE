import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../utils/logger.dart';

/// Model representing a custom gesture action
class CustomGesture {
  final String id;
  final String name;
  final GestureType gestureType;
  final GestureAction action;
  final bool isEnabled;
  final String? customActionData;

  CustomGesture({
    required this.id,
    required this.name,
    required this.gestureType,
    required this.action,
    this.isEnabled = true,
    this.customActionData,
  });

  factory CustomGesture.fromMap(Map<String, dynamic> map) {
    return CustomGesture(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      gestureType: GestureType.values.firstWhere(
        (e) => e.name == map['gestureType'],
        orElse: () => GestureType.tap,
      ),
      action: GestureAction.values.firstWhere(
        (e) => e.name == map['action'],
        orElse: () => GestureAction.none,
      ),
      isEnabled: map['isEnabled'] ?? true,
      customActionData: map['customActionData'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gestureType': gestureType.name,
      'action': action.name,
      'isEnabled': isEnabled,
      'customActionData': customActionData,
    };
  }

  CustomGesture copyWith({
    String? id,
    String? name,
    GestureType? gestureType,
    GestureAction? action,
    bool? isEnabled,
    String? customActionData,
  }) {
    return CustomGesture(
      id: id ?? this.id,
      name: name ?? this.name,
      gestureType: gestureType ?? this.gestureType,
      action: action ?? this.action,
      isEnabled: isEnabled ?? this.isEnabled,
      customActionData: customActionData ?? this.customActionData,
    );
  }
}

/// Types of gestures that can be recognized
enum GestureType {
  tap,
  doubleTap,
  longPress,
  swipeLeft,
  swipeRight,
  swipeUp,
  swipeDown,
  pinchIn,
  pinchOut,
  twoFingerTap,
  threeFingerTap,
  shake,
}

/// Actions that can be triggered by gestures
enum GestureAction {
  none,
  nextCard,
  previousCard,
  flipCard,
  markCorrect,
  markIncorrect,
  playAudio,
  stopAudio,
  showHint,
  skipCard,
  goBack,
  toggleDarkMode,
  openMenu,
  startStudySession,
  endStudySession,
  takeBrake,
  showStats,
  customAction,
}

/// Gesture settings configuration
class GestureSettings {
  final bool gesturesEnabled;
  final bool hapticFeedback;
  final bool soundFeedback;
  final double swipeSensitivity;
  final int longPressDuration;
  final bool accessibilityMode;

  GestureSettings({
    this.gesturesEnabled = true,
    this.hapticFeedback = true,
    this.soundFeedback = false,
    this.swipeSensitivity = 0.5,
    this.longPressDuration = 500,
    this.accessibilityMode = false,
  });

  factory GestureSettings.fromMap(Map<String, dynamic> map) {
    return GestureSettings(
      gesturesEnabled: map['gesturesEnabled'] ?? true,
      hapticFeedback: map['hapticFeedback'] ?? true,
      soundFeedback: map['soundFeedback'] ?? false,
      swipeSensitivity: (map['swipeSensitivity'] ?? 0.5).toDouble(),
      longPressDuration: map['longPressDuration'] ?? 500,
      accessibilityMode: map['accessibilityMode'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'gesturesEnabled': gesturesEnabled,
      'hapticFeedback': hapticFeedback,
      'soundFeedback': soundFeedback,
      'swipeSensitivity': swipeSensitivity,
      'longPressDuration': longPressDuration,
      'accessibilityMode': accessibilityMode,
    };
  }

  GestureSettings copyWith({
    bool? gesturesEnabled,
    bool? hapticFeedback,
    bool? soundFeedback,
    double? swipeSensitivity,
    int? longPressDuration,
    bool? accessibilityMode,
  }) {
    return GestureSettings(
      gesturesEnabled: gesturesEnabled ?? this.gesturesEnabled,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      soundFeedback: soundFeedback ?? this.soundFeedback,
      swipeSensitivity: swipeSensitivity ?? this.swipeSensitivity,
      longPressDuration: longPressDuration ?? this.longPressDuration,
      accessibilityMode: accessibilityMode ?? this.accessibilityMode,
    );
  }
}

/// Service for managing custom gestures and gesture recognition
class GestureService extends ChangeNotifier {
  factory GestureService() => _instance;
  GestureService._internal();
  static final GestureService _instance = GestureService._internal();

  static const String _gesturesKey = 'custom_gestures';
  static const String _settingsKey = 'gesture_settings';

  List<CustomGesture> _customGestures = [];
  GestureSettings _settings = GestureSettings();
  bool _isInitialized = false;

  List<CustomGesture> get customGestures => List.unmodifiable(_customGestures);
  GestureSettings get settings => _settings;
  bool get isInitialized => _isInitialized;

  /// Default gesture mappings for flashcard study
  static final List<CustomGesture> defaultFlashcardGestures = [
    CustomGesture(
      id: 'swipe_right_correct',
      name: 'Swipe Right - Mark Correct',
      gestureType: GestureType.swipeRight,
      action: GestureAction.markCorrect,
    ),
    CustomGesture(
      id: 'swipe_left_incorrect',
      name: 'Swipe Left - Mark Incorrect',
      gestureType: GestureType.swipeLeft,
      action: GestureAction.markIncorrect,
    ),
    CustomGesture(
      id: 'tap_flip',
      name: 'Tap - Flip Card',
      gestureType: GestureType.tap,
      action: GestureAction.flipCard,
    ),
    CustomGesture(
      id: 'double_tap_audio',
      name: 'Double Tap - Play Audio',
      gestureType: GestureType.doubleTap,
      action: GestureAction.playAudio,
    ),
    CustomGesture(
      id: 'long_press_hint',
      name: 'Long Press - Show Hint',
      gestureType: GestureType.longPress,
      action: GestureAction.showHint,
    ),
    CustomGesture(
      id: 'swipe_up_skip',
      name: 'Swipe Up - Skip Card',
      gestureType: GestureType.swipeUp,
      action: GestureAction.skipCard,
    ),
    CustomGesture(
      id: 'swipe_down_stats',
      name: 'Swipe Down - Show Stats',
      gestureType: GestureType.swipeDown,
      action: GestureAction.showStats,
    ),
    CustomGesture(
      id: 'two_finger_tap_menu',
      name: 'Two Finger Tap - Open Menu',
      gestureType: GestureType.twoFingerTap,
      action: GestureAction.openMenu,
    ),
  ];

  /// Accessibility gesture mappings
  static final List<CustomGesture> accessibilityGestures = [
    CustomGesture(
      id: 'acc_tap_flip',
      name: 'Single Tap - Flip Card',
      gestureType: GestureType.tap,
      action: GestureAction.flipCard,
    ),
    CustomGesture(
      id: 'acc_double_tap_correct',
      name: 'Double Tap - Mark Correct',
      gestureType: GestureType.doubleTap,
      action: GestureAction.markCorrect,
    ),
    CustomGesture(
      id: 'acc_long_press_incorrect',
      name: 'Long Press - Mark Incorrect',
      gestureType: GestureType.longPress,
      action: GestureAction.markIncorrect,
    ),
    CustomGesture(
      id: 'acc_two_finger_hint',
      name: 'Two Finger Tap - Show Hint',
      gestureType: GestureType.twoFingerTap,
      action: GestureAction.showHint,
    ),
    CustomGesture(
      id: 'acc_three_finger_menu',
      name: 'Three Finger Tap - Open Menu',
      gestureType: GestureType.threeFingerTap,
      action: GestureAction.openMenu,
    ),
  ];

  /// Initialize the gesture service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final prefs = await SharedPreferences.getInstance();

      // Load settings
      final settingsJson = prefs.getString(_settingsKey);
      if (settingsJson != null) {
        _settings = GestureSettings.fromMap(json.decode(settingsJson));
      }

      // Load custom gestures
      final gesturesJson = prefs.getString(_gesturesKey);
      if (gesturesJson != null) {
        final List<dynamic> gesturesList = json.decode(gesturesJson);
        _customGestures =
            gesturesList.map((g) => CustomGesture.fromMap(g)).toList();
      } else {
        // Use defaults
        _customGestures = List.from(defaultFlashcardGestures);
      }

      _isInitialized = true;
      Logger.info(
          'GestureService initialized with ${_customGestures.length} gestures');
      notifyListeners();
    } catch (e) {
      Logger.error('Error initializing GestureService: $e');
      _customGestures = List.from(defaultFlashcardGestures);
      _isInitialized = true;
    }
  }

  /// Save settings to storage
  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_settingsKey, json.encode(_settings.toMap()));
    } catch (e) {
      Logger.error('Error saving gesture settings: $e');
    }
  }

  /// Save gestures to storage
  Future<void> _saveGestures() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final gesturesJson =
          json.encode(_customGestures.map((g) => g.toMap()).toList());
      await prefs.setString(_gesturesKey, gesturesJson);
    } catch (e) {
      Logger.error('Error saving custom gestures: $e');
    }
  }

  /// Update gesture settings
  Future<void> updateSettings(GestureSettings newSettings) async {
    _settings = newSettings;
    await _saveSettings();
    notifyListeners();
    Logger.info('Gesture settings updated');
  }

  /// Enable/disable all gestures
  Future<void> setGesturesEnabled(bool enabled) async {
    _settings = _settings.copyWith(gesturesEnabled: enabled);
    await _saveSettings();
    notifyListeners();
  }

  /// Toggle accessibility mode
  Future<void> setAccessibilityMode(bool enabled) async {
    _settings = _settings.copyWith(accessibilityMode: enabled);

    // Switch to accessibility gestures if enabled
    if (enabled) {
      _customGestures = List.from(accessibilityGestures);
    } else {
      _customGestures = List.from(defaultFlashcardGestures);
    }

    await _saveSettings();
    await _saveGestures();
    notifyListeners();
    Logger.info('Accessibility mode ${enabled ? "enabled" : "disabled"}');
  }

  /// Add or update a custom gesture
  Future<void> setGesture(CustomGesture gesture) async {
    final index = _customGestures.indexWhere((g) => g.id == gesture.id);
    if (index >= 0) {
      _customGestures[index] = gesture;
    } else {
      _customGestures.add(gesture);
    }
    await _saveGestures();
    notifyListeners();
  }

  /// Remove a custom gesture
  Future<void> removeGesture(String gestureId) async {
    _customGestures.removeWhere((g) => g.id == gestureId);
    await _saveGestures();
    notifyListeners();
  }

  /// Enable/disable a specific gesture
  Future<void> toggleGesture(String gestureId, bool enabled) async {
    final index = _customGestures.indexWhere((g) => g.id == gestureId);
    if (index >= 0) {
      _customGestures[index] =
          _customGestures[index].copyWith(isEnabled: enabled);
      await _saveGestures();
      notifyListeners();
    }
  }

  /// Update action for a gesture
  Future<void> updateGestureAction(
      String gestureId, GestureAction action) async {
    final index = _customGestures.indexWhere((g) => g.id == gestureId);
    if (index >= 0) {
      _customGestures[index] = _customGestures[index].copyWith(action: action);
      await _saveGestures();
      notifyListeners();
    }
  }

  /// Get action for a gesture type
  GestureAction? getActionForGesture(GestureType gestureType) {
    if (!_settings.gesturesEnabled) return null;

    final gesture = _customGestures.firstWhere(
      (g) => g.gestureType == gestureType && g.isEnabled,
      orElse: () => CustomGesture(
        id: '',
        name: '',
        gestureType: gestureType,
        action: GestureAction.none,
      ),
    );

    return gesture.action == GestureAction.none ? null : gesture.action;
  }

  /// Reset all gestures to defaults
  Future<void> resetToDefaults() async {
    _settings = GestureSettings();
    _customGestures = List.from(defaultFlashcardGestures);
    await _saveSettings();
    await _saveGestures();
    notifyListeners();
    Logger.info('Gesture settings reset to defaults');
  }

  /// Get gesture display info
  static Map<String, dynamic> getGestureInfo(GestureType type) {
    switch (type) {
      case GestureType.tap:
        return {'name': 'Tap', 'icon': Icons.touch_app};
      case GestureType.doubleTap:
        return {'name': 'Double Tap', 'icon': Icons.touch_app_outlined};
      case GestureType.longPress:
        return {'name': 'Long Press', 'icon': Icons.fingerprint};
      case GestureType.swipeLeft:
        return {'name': 'Swipe Left', 'icon': Icons.swipe_left};
      case GestureType.swipeRight:
        return {'name': 'Swipe Right', 'icon': Icons.swipe_right};
      case GestureType.swipeUp:
        return {'name': 'Swipe Up', 'icon': Icons.swipe_up};
      case GestureType.swipeDown:
        return {'name': 'Swipe Down', 'icon': Icons.swipe_down};
      case GestureType.pinchIn:
        return {'name': 'Pinch In', 'icon': Icons.zoom_out};
      case GestureType.pinchOut:
        return {'name': 'Pinch Out', 'icon': Icons.zoom_in};
      case GestureType.twoFingerTap:
        return {'name': 'Two Finger Tap', 'icon': Icons.pan_tool};
      case GestureType.threeFingerTap:
        return {'name': 'Three Finger Tap', 'icon': Icons.pan_tool_alt};
      case GestureType.shake:
        return {'name': 'Shake', 'icon': Icons.vibration};
    }
  }

  /// Get action display info
  static Map<String, dynamic> getActionInfo(GestureAction action) {
    switch (action) {
      case GestureAction.none:
        return {'name': 'None', 'icon': Icons.block};
      case GestureAction.nextCard:
        return {'name': 'Next Card', 'icon': Icons.arrow_forward};
      case GestureAction.previousCard:
        return {'name': 'Previous Card', 'icon': Icons.arrow_back};
      case GestureAction.flipCard:
        return {'name': 'Flip Card', 'icon': Icons.flip};
      case GestureAction.markCorrect:
        return {'name': 'Mark Correct', 'icon': Icons.check_circle};
      case GestureAction.markIncorrect:
        return {'name': 'Mark Incorrect', 'icon': Icons.cancel};
      case GestureAction.playAudio:
        return {'name': 'Play Audio', 'icon': Icons.volume_up};
      case GestureAction.stopAudio:
        return {'name': 'Stop Audio', 'icon': Icons.volume_off};
      case GestureAction.showHint:
        return {'name': 'Show Hint', 'icon': Icons.lightbulb};
      case GestureAction.skipCard:
        return {'name': 'Skip Card', 'icon': Icons.skip_next};
      case GestureAction.goBack:
        return {'name': 'Go Back', 'icon': Icons.arrow_back};
      case GestureAction.toggleDarkMode:
        return {'name': 'Toggle Dark Mode', 'icon': Icons.dark_mode};
      case GestureAction.openMenu:
        return {'name': 'Open Menu', 'icon': Icons.menu};
      case GestureAction.startStudySession:
        return {'name': 'Start Study Session', 'icon': Icons.play_arrow};
      case GestureAction.endStudySession:
        return {'name': 'End Study Session', 'icon': Icons.stop};
      case GestureAction.takeBrake:
        return {'name': 'Take a Break', 'icon': Icons.free_breakfast};
      case GestureAction.showStats:
        return {'name': 'Show Stats', 'icon': Icons.bar_chart};
      case GestureAction.customAction:
        return {'name': 'Custom Action', 'icon': Icons.settings};
    }
  }
}
