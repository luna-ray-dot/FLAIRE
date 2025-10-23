import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/accessibility.dart';
import '../utils/logger.dart';

/// Accessibility service for inclusive design features
class AccessibilityService {
  factory AccessibilityService() => _instance;
  AccessibilityService._internal();
  static final AccessibilityService _instance =
      AccessibilityService._internal();

  late SharedPreferences _prefs;
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();

  bool _isInitialized = false;
  AccessibilitySettings _settings = AccessibilitySettings.defaultSettings();

  /// Initialize accessibility service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Prepare preferences
      _prefs = await SharedPreferences.getInstance();

      // Load accessibility settings
      await _loadSettings();

      // Initialize speech services
      await _initializeSpeechServices();

      // Initialize system accessibility
      await _initializeSystemAccessibility();

      _isInitialized = true;
      Logger.info('Accessibility service initialized successfully');
    } catch (e) {
      Logger.error('Error initializing accessibility service: $e');
      rethrow;
    }
  }

  /// Load accessibility settings from storage
  Future<void> _loadSettings() async {
    try {
      final prefs = _prefs;

      _settings = AccessibilitySettings(
        screenReaderEnabled: prefs.getBool('screen_reader_enabled') ?? false,
        highContrastEnabled: prefs.getBool('high_contrast_enabled') ?? false,
        dyslexiaSupportEnabled:
            prefs.getBool('dyslexia_support_enabled') ?? false,
        motorImpairmentSupport:
            prefs.getBool('motor_impairment_support') ?? false,
        voiceControlEnabled: prefs.getBool('voice_control_enabled') ?? false,
        textToSpeechEnabled: prefs.getBool('text_to_speech_enabled') ?? false,
        largeTextEnabled: prefs.getBool('large_text_enabled') ?? false,
        textScaleFactor: prefs.getDouble('text_scale_factor') ?? 1.0,
        colorBlindSupport: prefs.getBool('color_blind_support') ?? false,
        colorBlindType: prefs.getString('color_blind_type') ?? 'none',
        reducedMotionEnabled: prefs.getBool('reduced_motion_enabled') ?? false,
        keyboardNavigationEnabled:
            prefs.getBool('keyboard_navigation_enabled') ?? false,
        focusIndicatorsEnabled:
            prefs.getBool('focus_indicators_enabled') ?? true,
        soundFeedbackEnabled: prefs.getBool('sound_feedback_enabled') ?? true,
        hapticFeedbackEnabled: prefs.getBool('haptic_feedback_enabled') ?? true,
        customColorScheme: prefs.getString('custom_color_scheme'),
        fontSize: prefs.getDouble('font_size') ?? 16.0,
        lineHeight: prefs.getDouble('line_height') ?? 1.5,
        letterSpacing: prefs.getDouble('letter_spacing') ?? 0.0,
        wordSpacing: prefs.getDouble('word_spacing') ?? 0.0,
        contrastRatio: prefs.getDouble('contrast_ratio') ?? 4.5,
        speechRate: prefs.getDouble('speech_rate') ?? 0.5,
        speechVolume: prefs.getDouble('speech_volume') ?? 1.0,
        speechPitch: prefs.getDouble('speech_pitch') ?? 1.0,
        voiceCommands:
            List<String>.from(prefs.getStringList('voice_commands') ?? []),
        customShortcuts: Map<String, String>.from(prefs
                .getStringList('custom_shortcuts')
                ?.map((s) => s.split(':'))
                .fold<Map<String, String>>(
                    {}, (map, list) => map..[list[0]] = list[1]) ??
            {}),
        lastUpdated: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error loading accessibility settings: $e');
    }
  }

  /// Save accessibility settings to storage
  Future<void> _saveSettings() async {
    try {
      final prefs = _prefs;

      await prefs.setBool(
          'screen_reader_enabled', _settings.screenReaderEnabled);
      await prefs.setBool(
          'high_contrast_enabled', _settings.highContrastEnabled);
      await prefs.setBool(
          'dyslexia_support_enabled', _settings.dyslexiaSupportEnabled);
      await prefs.setBool(
          'motor_impairment_support', _settings.motorImpairmentSupport);
      await prefs.setBool(
          'voice_control_enabled', _settings.voiceControlEnabled);
      await prefs.setBool(
          'text_to_speech_enabled', _settings.textToSpeechEnabled);
      await prefs.setBool('large_text_enabled', _settings.largeTextEnabled);
      await prefs.setDouble('text_scale_factor', _settings.textScaleFactor);
      await prefs.setBool('color_blind_support', _settings.colorBlindSupport);
      await prefs.setString('color_blind_type', _settings.colorBlindType);
      await prefs.setBool(
          'reduced_motion_enabled', _settings.reducedMotionEnabled);
      await prefs.setBool(
          'keyboard_navigation_enabled', _settings.keyboardNavigationEnabled);
      await prefs.setBool(
          'focus_indicators_enabled', _settings.focusIndicatorsEnabled);
      await prefs.setBool(
          'sound_feedback_enabled', _settings.soundFeedbackEnabled);
      await prefs.setBool(
          'haptic_feedback_enabled', _settings.hapticFeedbackEnabled);
      await prefs.setString(
          'custom_color_scheme', _settings.customColorScheme ?? '');
      await prefs.setDouble('font_size', _settings.fontSize);
      await prefs.setDouble('line_height', _settings.lineHeight);
      await prefs.setDouble('letter_spacing', _settings.letterSpacing);
      await prefs.setDouble('word_spacing', _settings.wordSpacing);
      await prefs.setDouble('contrast_ratio', _settings.contrastRatio);
      await prefs.setDouble('speech_rate', _settings.speechRate);
      await prefs.setDouble('speech_volume', _settings.speechVolume);
      await prefs.setDouble('speech_pitch', _settings.speechPitch);
      await prefs.setStringList('voice_commands', _settings.voiceCommands);
      await prefs.setStringList(
          'custom_shortcuts',
          _settings.customShortcuts.entries
              .map((e) => '${e.key}:${e.value}')
              .toList());
    } catch (e) {
      Logger.error('Error saving accessibility settings: $e');
    }
  }

  /// Initialize speech services
  Future<void> _initializeSpeechServices() async {
    try {
      // Initialize speech to text
      await _speechToText.initialize();

      // Initialize text to speech
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(_settings.speechRate);
      await _flutterTts.setVolume(_settings.speechVolume);
      await _flutterTts.setPitch(_settings.speechPitch);
    } catch (e) {
      Logger.error('Error initializing speech services: $e');
    }
  }

  /// Initialize system accessibility
  Future<void> _initializeSystemAccessibility() async {
    try {
      // Set system accessibility settings
      if (_settings.screenReaderEnabled) {
        await _enableScreenReader();
      }

      if (_settings.highContrastEnabled) {
        await _enableHighContrast();
      }

      if (_settings.reducedMotionEnabled) {
        await _enableReducedMotion();
      }
    } catch (e) {
      Logger.error('Error initializing system accessibility: $e');
    }
  }

  /// Enable screen reader support
  Future<void> _enableScreenReader() async {
    try {
      // Configure semantic labels and hints
      // Announce using SemanticsService (lets screen readers speak a message)
      await SemanticsService.announce(
          'Screen reader enabled', TextDirection.ltr);
    } catch (e) {
      Logger.error('Error enabling screen reader: $e');
    }
  }

  /// Enable high contrast mode
  Future<void> _enableHighContrast() async {
    try {
      // No platform toggle available; high contrast is applied via theming in getAccessibleTheme
      Logger.info('High contrast preference enabled (applied via theme)');
    } catch (e) {
      Logger.error('Error enabling high contrast: $e');
    }
  }

  /// Enable reduced motion
  Future<void> _enableReducedMotion() async {
    try {
      // No platform toggle available; respect preference by reducing animations in app
      Logger.info('Reduced motion preference enabled (app-level)');
    } catch (e) {
      Logger.error('Error enabling reduced motion: $e');
    }
  }

  /// Update accessibility settings
  Future<void> updateSettings(AccessibilitySettings newSettings) async {
    try {
      _settings = newSettings;
      await _saveSettings();
      await _applySettings();
    } catch (e) {
      Logger.error('Error updating accessibility settings: $e');
      rethrow;
    }
  }

  /// Apply current accessibility settings
  Future<void> _applySettings() async {
    try {
      // Apply text to speech settings
      if (_settings.textToSpeechEnabled) {
        await _flutterTts.setSpeechRate(_settings.speechRate);
        await _flutterTts.setVolume(_settings.speechVolume);
        await _flutterTts.setPitch(_settings.speechPitch);
      }

      // Apply system accessibility settings
      if (_settings.screenReaderEnabled) {
        await _enableScreenReader();
      }

      if (_settings.highContrastEnabled) {
        await _enableHighContrast();
      }

      if (_settings.reducedMotionEnabled) {
        await _enableReducedMotion();
      }
    } catch (e) {
      Logger.error('Error applying accessibility settings: $e');
    }
  }

  /// Speak text using text-to-speech
  Future<void> speakText(String text) async {
    try {
      if (!_settings.textToSpeechEnabled) return;

      await _flutterTts.speak(text);
    } catch (e) {
      Logger.error('Error speaking text: $e');
    }
  }

  /// Stop speech
  Future<void> stopSpeech() async {
    try {
      await _flutterTts.stop();
    } catch (e) {
      Logger.error('Error stopping speech: $e');
    }
  }

  /// Process voice command
  Future<String> processVoiceCommand() async {
    try {
      if (!_settings.voiceControlEnabled) return 'Voice control not enabled';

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

    // Check custom voice commands
    for (final entry in _settings.customShortcuts.entries) {
      if (lowerCommand.contains(entry.key.toLowerCase())) {
        return entry.value;
      }
    }

    // Default voice commands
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

  /// Get accessible theme based on settings
  ThemeData getAccessibleTheme(ThemeData baseTheme) {
    if (!_settings.highContrastEnabled && !_settings.colorBlindSupport) {
      return baseTheme;
    }

    return baseTheme.copyWith(
      colorScheme: _getAccessibleColorScheme(baseTheme.colorScheme),
      textTheme: _getAccessibleTextTheme(baseTheme.textTheme),
      visualDensity: _settings.motorImpairmentSupport
          ? VisualDensity.comfortable
          : VisualDensity.standard,
    );
  }

  /// Get accessible color scheme
  ColorScheme _getAccessibleColorScheme(ColorScheme baseScheme) {
    if (_settings.highContrastEnabled) {
      return baseScheme.copyWith(
        primary: Colors.black,
        secondary: Colors.white,
        surface: Colors.white,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: Colors.black,
      );
    }

    if (_settings.colorBlindSupport) {
      return _getColorBlindColorScheme(baseScheme);
    }

    return baseScheme;
  }

  /// Get color blind friendly color scheme
  ColorScheme _getColorBlindColorScheme(ColorScheme baseScheme) {
    switch (_settings.colorBlindType) {
      case 'protanopia':
        return baseScheme.copyWith(
          primary: const Color(0xFF0066CC),
          secondary: const Color(0xFFCC6600),
        );
      case 'deuteranopia':
        return baseScheme.copyWith(
          primary: const Color(0xFF0066CC),
          secondary: const Color(0xFFCC6600),
        );
      case 'tritanopia':
        return baseScheme.copyWith(
          primary: const Color(0xFFCC0066),
          secondary: const Color(0xFF00CC66),
        );
      default:
        return baseScheme;
    }
  }

  /// Get accessible text theme
  TextTheme _getAccessibleTextTheme(TextTheme baseTheme) {
    return baseTheme.copyWith(
      bodyLarge: baseTheme.bodyLarge?.copyWith(
        fontSize: _settings.fontSize,
        height: _settings.lineHeight,
        letterSpacing: _settings.letterSpacing,
        wordSpacing: _settings.wordSpacing,
        fontFamily: _settings.dyslexiaSupportEnabled ? 'OpenDyslexic' : null,
      ),
      bodyMedium: baseTheme.bodyMedium?.copyWith(
        fontSize: _settings.fontSize * 0.9,
        height: _settings.lineHeight,
        letterSpacing: _settings.letterSpacing,
        wordSpacing: _settings.wordSpacing,
        fontFamily: _settings.dyslexiaSupportEnabled ? 'OpenDyslexic' : null,
      ),
      bodySmall: baseTheme.bodySmall?.copyWith(
        fontSize: _settings.fontSize * 0.8,
        height: _settings.lineHeight,
        letterSpacing: _settings.letterSpacing,
        wordSpacing: _settings.wordSpacing,
        fontFamily: _settings.dyslexiaSupportEnabled ? 'OpenDyslexic' : null,
      ),
    );
  }

  /// Get accessible button style
  ButtonStyle getAccessibleButtonStyle(ButtonStyle baseStyle) {
    if (!_settings.motorImpairmentSupport) {
      return baseStyle;
    }

    return baseStyle.copyWith(
      minimumSize: WidgetStateProperty.all(const Size(48, 48)),
      padding: WidgetStateProperty.all(const EdgeInsets.all(16)),
      visualDensity: VisualDensity.comfortable,
    );
  }

  /// Get accessible input decoration
  InputDecoration getAccessibleInputDecoration(InputDecoration baseDecoration) {
    return baseDecoration.copyWith(
      contentPadding: _settings.motorImpairmentSupport
          ? const EdgeInsets.all(16)
          : const EdgeInsets.all(12),
      border: _settings.focusIndicatorsEnabled
          ? baseDecoration.border?.copyWith(
              borderSide: BorderSide(
                color: baseDecoration.border?.borderSide.color ?? Colors.grey,
                width: 2,
              ),
            )
          : baseDecoration.border,
    );
  }

  /// Provide haptic feedback
  Future<void> provideHapticFeedback(HapticFeedbackType type) async {
    try {
      if (!_settings.hapticFeedbackEnabled) return;

      switch (type) {
        case HapticFeedbackType.light:
          await HapticFeedback.lightImpact();
          break;
        case HapticFeedbackType.medium:
          await HapticFeedback.mediumImpact();
          break;
        case HapticFeedbackType.heavy:
          await HapticFeedback.heavyImpact();
          break;
        case HapticFeedbackType.selection:
          await HapticFeedback.selectionClick();
          break;
        case HapticFeedbackType.rigid:
          // Fallback: rigid not universally available; use heavy
          await HapticFeedback.heavyImpact();
          break;
        case HapticFeedbackType.soft:
          // Fallback: soft not universally available; use light
          await HapticFeedback.lightImpact();
          break;
      }
    } catch (e) {
      Logger.error('Error providing haptic feedback: $e');
    }
  }

  /// Provide sound feedback
  Future<void> provideSoundFeedback(SoundFeedbackType type) async {
    try {
      if (!_settings.soundFeedbackEnabled) return;

      switch (type) {
        case SoundFeedbackType.success:
          await SystemSound.play(SystemSoundType.click);
          break;
        case SoundFeedbackType.error:
          await SystemSound.play(SystemSoundType.alert);
          break;
        case SoundFeedbackType.warning:
          await SystemSound.play(SystemSoundType.alert);
          break;
        case SoundFeedbackType.info:
          await SystemSound.play(SystemSoundType.click);
          break;
      }
    } catch (e) {
      Logger.error('Error providing sound feedback: $e');
    }
  }

  /// Check if accessibility feature is enabled
  bool isFeatureEnabled(AccessibilityFeature feature) {
    switch (feature) {
      case AccessibilityFeature.screenReader:
        return _settings.screenReaderEnabled;
      case AccessibilityFeature.highContrast:
        return _settings.highContrastEnabled;
      case AccessibilityFeature.dyslexiaSupport:
        return _settings.dyslexiaSupportEnabled;
      case AccessibilityFeature.motorImpairmentSupport:
        return _settings.motorImpairmentSupport;
      case AccessibilityFeature.voiceControl:
        return _settings.voiceControlEnabled;
      case AccessibilityFeature.textToSpeech:
        return _settings.textToSpeechEnabled;
      case AccessibilityFeature.largeText:
        return _settings.largeTextEnabled;
      case AccessibilityFeature.colorBlindSupport:
        return _settings.colorBlindSupport;
      case AccessibilityFeature.reducedMotion:
        return _settings.reducedMotionEnabled;
      case AccessibilityFeature.keyboardNavigation:
        return _settings.keyboardNavigationEnabled;
      case AccessibilityFeature.focusIndicators:
        return _settings.focusIndicatorsEnabled;
      case AccessibilityFeature.soundFeedback:
        return _settings.soundFeedbackEnabled;
      case AccessibilityFeature.hapticFeedback:
        return _settings.hapticFeedbackEnabled;
    }
  }

  /// Get current accessibility settings
  AccessibilitySettings get settings => _settings;

  /// Get accessibility recommendations based on user needs
  List<AccessibilityRecommendation> getAccessibilityRecommendations() {
    final recommendations = <AccessibilityRecommendation>[];

    if (!_settings.screenReaderEnabled) {
      recommendations.add(AccessibilityRecommendation(
        id: 'screen_reader',
        title: 'Enable Screen Reader',
        description: 'Improve navigation for users with visual impairments',
        priority: 'high',
        category: 'visual',
        benefits: [
          'Better navigation',
          'Audio feedback',
          'Improved accessibility'
        ],
      ));
    }

    if (!_settings.highContrastEnabled) {
      recommendations.add(AccessibilityRecommendation(
        id: 'high_contrast',
        title: 'Enable High Contrast',
        description: 'Improve visibility for users with low vision',
        priority: 'medium',
        category: 'visual',
        benefits: [
          'Better visibility',
          'Reduced eye strain',
          'Improved readability'
        ],
      ));
    }

    if (!_settings.dyslexiaSupportEnabled) {
      recommendations.add(AccessibilityRecommendation(
        id: 'dyslexia_support',
        title: 'Enable Dyslexia Support',
        description: 'Use dyslexia-friendly fonts and spacing',
        priority: 'medium',
        category: 'cognitive',
        benefits: [
          'Easier reading',
          'Reduced confusion',
          'Better comprehension'
        ],
      ));
    }

    if (!_settings.motorImpairmentSupport) {
      recommendations.add(AccessibilityRecommendation(
        id: 'motor_support',
        title: 'Enable Motor Impairment Support',
        description: 'Larger touch targets and easier navigation',
        priority: 'medium',
        category: 'motor',
        benefits: ['Easier interaction', 'Larger targets', 'Better control'],
      ));
    }

    if (!_settings.voiceControlEnabled) {
      recommendations.add(AccessibilityRecommendation(
        id: 'voice_control',
        title: 'Enable Voice Control',
        description: 'Control the app using voice commands',
        priority: 'low',
        category: 'motor',
        benefits: [
          'Hands-free control',
          'Easier navigation',
          'Improved accessibility'
        ],
      ));
    }

    return recommendations;
  }

  /// Test accessibility features
  Future<AccessibilityTestResult> testAccessibilityFeatures() async {
    final results = <String, bool>{};
    final issues = <String>[];

    try {
      // Test screen reader
      results['screen_reader'] = _settings.screenReaderEnabled;
      if (!_settings.screenReaderEnabled) {
        issues.add('Screen reader not enabled');
      }

      // Test text to speech
      results['text_to_speech'] = _settings.textToSpeechEnabled;
      if (_settings.textToSpeechEnabled) {
        try {
          await _flutterTts.speak('Accessibility test');
          await Future.delayed(const Duration(seconds: 1));
          await _flutterTts.stop();
        } catch (e) {
          results['text_to_speech'] = false;
          issues.add('Text to speech not working properly');
        }
      }

      // Test voice control
      results['voice_control'] = _settings.voiceControlEnabled;
      if (_settings.voiceControlEnabled) {
        try {
          final isAvailable = await _speechToText.initialize();
          results['voice_control'] = isAvailable;
          if (!isAvailable) {
            issues.add('Voice control not available');
          }
        } catch (e) {
          results['voice_control'] = false;
          issues.add('Voice control not working properly');
        }
      }

      // Test haptic feedback
      results['haptic_feedback'] = _settings.hapticFeedbackEnabled;
      if (_settings.hapticFeedbackEnabled) {
        try {
          await HapticFeedback.lightImpact();
        } catch (e) {
          results['haptic_feedback'] = false;
          issues.add('Haptic feedback not working properly');
        }
      }

      // Test sound feedback
      results['sound_feedback'] = _settings.soundFeedbackEnabled;
      if (_settings.soundFeedbackEnabled) {
        try {
          await SystemSound.play(SystemSoundType.click);
        } catch (e) {
          results['sound_feedback'] = false;
          issues.add('Sound feedback not working properly');
        }
      }

      return AccessibilityTestResult(
        results: results,
        issues: issues,
        overallScore:
            results.values.where((result) => result).length / results.length,
        testedAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Error testing accessibility features: $e');
      return AccessibilityTestResult(
        results: results,
        issues: ['Error testing accessibility features: $e'],
        overallScore: 0.0,
        testedAt: DateTime.now(),
      );
    }
  }

  /// Dispose resources
  void dispose() {
    _flutterTts.stop();
  }
}

/// Haptic feedback types
enum HapticFeedbackType {
  light,
  medium,
  heavy,
  selection,
  rigid,
  soft,
}

/// Sound feedback types
enum SoundFeedbackType {
  success,
  error,
  warning,
  info,
}

/// Accessibility features
enum AccessibilityFeature {
  screenReader,
  highContrast,
  dyslexiaSupport,
  motorImpairmentSupport,
  voiceControl,
  textToSpeech,
  largeText,
  colorBlindSupport,
  reducedMotion,
  keyboardNavigation,
  focusIndicators,
  soundFeedback,
  hapticFeedback,
}
