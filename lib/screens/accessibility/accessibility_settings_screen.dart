// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/accessibility_service.dart';
import '../../models/accessibility.dart';
import '../../widgets/animations/animated_card.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class AccessibilitySettingsScreen extends StatefulWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  State<AccessibilitySettingsScreen> createState() =>
      _AccessibilitySettingsScreenState();
}

class _AccessibilitySettingsScreenState
    extends State<AccessibilitySettingsScreen> {
  late AccessibilityService _accessibilityService;
  AccessibilitySettings _settings = AccessibilitySettings.defaultSettings();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _accessibilityService = context.read<AccessibilityService>();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final settings = _accessibilityService.settings;
      setState(() {
        _settings = settings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Failed to load accessibility settings');
    }
  }

  Future<void> _updateSettings() async {
    try {
      await _accessibilityService.updateSettings(_settings);
      _showSuccessSnackBar('Accessibility settings updated');
    } catch (e) {
      _showErrorSnackBar('Failed to update settings');
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    if (_isLoading) {
      return Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          decoration: BoxDecoration(
            gradient: gradientProvider.currentGradient,
          ),
          child: const Center(
              child: CircularProgressIndicator(color: Colors.white)),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Accessibility Settings',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSettings,
            tooltip: 'Refresh Settings',
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Frosted info banner to utilize dart:ui ImageFilter.blur meaningfully
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.24),
                      ),
                    ),
                    child: Text(
                      'Tune accessibility to your needs. Changes are saved locally.',
                      style: glassTextStyle(
                        ResponsiveTypography.body1(context),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _buildVisualAccessibilityCard(),
              const SizedBox(height: 16),
              _buildMotorAccessibilityCard(),
              const SizedBox(height: 16),
              _buildCognitiveAccessibilityCard(),
              const SizedBox(height: 16),
              _buildAudioAccessibilityCard(),
              const SizedBox(height: 16),
              _buildAdvancedSettingsCard(),
              const SizedBox(height: 16),
              _buildTestAccessibilityCard(),
              const SizedBox(height: 32),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVisualAccessibilityCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Visual Accessibility',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              title: 'Screen Reader',
              subtitle: 'Enable screen reader support',
              value: _settings.screenReaderEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: value,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
            _buildSwitchTile(
              title: 'High Contrast',
              subtitle: 'Increase contrast for better visibility',
              value: _settings.highContrastEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: value,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
            _buildSwitchTile(
              title: 'Dyslexia Support',
              subtitle: 'Use dyslexia-friendly fonts and spacing',
              value: _settings.dyslexiaSupportEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: value,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
            _buildSwitchTile(
              title: 'Large Text',
              subtitle: 'Increase text size for better readability',
              value: _settings.largeTextEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: value,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMotorAccessibilityCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Motor Accessibility',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              title: 'Motor Impairment Support',
              subtitle: 'Larger touch targets and easier navigation',
              value: _settings.motorImpairmentSupport,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: value,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
            _buildSwitchTile(
              title: 'Voice Control',
              subtitle: 'Control the app using voice commands',
              value: _settings.voiceControlEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: value,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCognitiveAccessibilityCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cognitive Accessibility',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              title: 'Reduced Motion',
              subtitle: 'Minimize animations and transitions',
              value: _settings.reducedMotionEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: value,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioAccessibilityCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Audio Accessibility',
              style: glassTextStyle(
                ResponsiveTypography.headline2(context),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildSwitchTile(
              title: 'Text-to-Speech',
              subtitle: 'Read content aloud',
              value: _settings.textToSpeechEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: value,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
            _buildSwitchTile(
              title: 'Sound Feedback',
              subtitle: 'Audio feedback for interactions',
              value: _settings.soundFeedbackEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: value,
                    hapticFeedbackEnabled: _settings.hapticFeedbackEnabled,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
            _buildSwitchTile(
              title: 'Haptic Feedback',
              subtitle: 'Vibration feedback for interactions',
              value: _settings.hapticFeedbackEnabled,
              onChanged: (value) {
                setState(() {
                  _settings = AccessibilitySettings(
                    screenReaderEnabled: _settings.screenReaderEnabled,
                    highContrastEnabled: _settings.highContrastEnabled,
                    dyslexiaSupportEnabled: _settings.dyslexiaSupportEnabled,
                    motorImpairmentSupport: _settings.motorImpairmentSupport,
                    voiceControlEnabled: _settings.voiceControlEnabled,
                    textToSpeechEnabled: _settings.textToSpeechEnabled,
                    largeTextEnabled: _settings.largeTextEnabled,
                    textScaleFactor: _settings.textScaleFactor,
                    colorBlindSupport: _settings.colorBlindSupport,
                    colorBlindType: _settings.colorBlindType,
                    reducedMotionEnabled: _settings.reducedMotionEnabled,
                    keyboardNavigationEnabled:
                        _settings.keyboardNavigationEnabled,
                    focusIndicatorsEnabled: _settings.focusIndicatorsEnabled,
                    soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                    hapticFeedbackEnabled: value,
                    customColorScheme: _settings.customColorScheme,
                    fontSize: _settings.fontSize,
                    lineHeight: _settings.lineHeight,
                    letterSpacing: _settings.letterSpacing,
                    wordSpacing: _settings.wordSpacing,
                    contrastRatio: _settings.contrastRatio,
                    speechRate: _settings.speechRate,
                    speechVolume: _settings.speechVolume,
                    speechPitch: _settings.speechPitch,
                    voiceCommands: _settings.voiceCommands,
                    customShortcuts: _settings.customShortcuts,
                    lastUpdated: DateTime.now(),
                  );
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvancedSettingsCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Advanced Settings',
              style: glassTextStyle(
                const TextStyle(fontSize: 18),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Font Size: ${_settings.fontSize.round()}',
                  style: glassTextStyle(
                    const TextStyle(fontSize: 16),
                    color: Colors.white,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: Colors.white.withValues(alpha: 0.6),
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                    thumbColor: Colors.white,
                    overlayColor: Colors.white.withValues(alpha: 0.2),
                    valueIndicatorColor: Colors.white.withValues(alpha: 0.8),
                  ),
                  child: Slider(
                    value: _settings.fontSize,
                    min: 12.0,
                    max: 24.0,
                    divisions: 12,
                    label: '${_settings.fontSize.round()}',
                    onChanged: (value) {
                      setState(() {
                        _settings = AccessibilitySettings(
                          screenReaderEnabled: _settings.screenReaderEnabled,
                          highContrastEnabled: _settings.highContrastEnabled,
                          dyslexiaSupportEnabled:
                              _settings.dyslexiaSupportEnabled,
                          motorImpairmentSupport:
                              _settings.motorImpairmentSupport,
                          voiceControlEnabled: _settings.voiceControlEnabled,
                          textToSpeechEnabled: _settings.textToSpeechEnabled,
                          largeTextEnabled: _settings.largeTextEnabled,
                          textScaleFactor: _settings.textScaleFactor,
                          colorBlindSupport: _settings.colorBlindSupport,
                          colorBlindType: _settings.colorBlindType,
                          reducedMotionEnabled: _settings.reducedMotionEnabled,
                          keyboardNavigationEnabled:
                              _settings.keyboardNavigationEnabled,
                          focusIndicatorsEnabled:
                              _settings.focusIndicatorsEnabled,
                          soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                          hapticFeedbackEnabled:
                              _settings.hapticFeedbackEnabled,
                          customColorScheme: _settings.customColorScheme,
                          fontSize: value,
                          lineHeight: _settings.lineHeight,
                          letterSpacing: _settings.letterSpacing,
                          wordSpacing: _settings.wordSpacing,
                          contrastRatio: _settings.contrastRatio,
                          speechRate: _settings.speechRate,
                          speechVolume: _settings.speechVolume,
                          speechPitch: _settings.speechPitch,
                          voiceCommands: _settings.voiceCommands,
                          customShortcuts: _settings.customShortcuts,
                          lastUpdated: DateTime.now(),
                        );
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Speech Rate: ${(_settings.speechRate * 10).round()}/10',
                  style: glassTextStyle(
                    const TextStyle(fontSize: 16),
                    color: Colors.white,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: Colors.white.withValues(alpha: 0.6),
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                    thumbColor: Colors.white,
                    overlayColor: Colors.white.withValues(alpha: 0.2),
                    valueIndicatorColor: Colors.white.withValues(alpha: 0.8),
                  ),
                  child: Slider(
                    value: _settings.speechRate,
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    label: '${(_settings.speechRate * 10).round()}/10',
                    onChanged: (value) {
                      setState(() {
                        _settings = AccessibilitySettings(
                          screenReaderEnabled: _settings.screenReaderEnabled,
                          highContrastEnabled: _settings.highContrastEnabled,
                          dyslexiaSupportEnabled:
                              _settings.dyslexiaSupportEnabled,
                          motorImpairmentSupport:
                              _settings.motorImpairmentSupport,
                          voiceControlEnabled: _settings.voiceControlEnabled,
                          textToSpeechEnabled: _settings.textToSpeechEnabled,
                          largeTextEnabled: _settings.largeTextEnabled,
                          textScaleFactor: _settings.textScaleFactor,
                          colorBlindSupport: _settings.colorBlindSupport,
                          colorBlindType: _settings.colorBlindType,
                          reducedMotionEnabled: _settings.reducedMotionEnabled,
                          keyboardNavigationEnabled:
                              _settings.keyboardNavigationEnabled,
                          focusIndicatorsEnabled:
                              _settings.focusIndicatorsEnabled,
                          soundFeedbackEnabled: _settings.soundFeedbackEnabled,
                          hapticFeedbackEnabled:
                              _settings.hapticFeedbackEnabled,
                          customColorScheme: _settings.customColorScheme,
                          fontSize: _settings.fontSize,
                          lineHeight: _settings.lineHeight,
                          letterSpacing: _settings.letterSpacing,
                          wordSpacing: _settings.wordSpacing,
                          contrastRatio: _settings.contrastRatio,
                          speechRate: value,
                          speechVolume: _settings.speechVolume,
                          speechPitch: _settings.speechPitch,
                          voiceCommands: _settings.voiceCommands,
                          customShortcuts: _settings.customShortcuts,
                          lastUpdated: DateTime.now(),
                        );
                      });
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestAccessibilityCard() {
    return AnimatedCard(
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Test Accessibility',
              style: glassTextStyle(
                const TextStyle(fontSize: 18),
                color: Colors.white,
              ).copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                final result =
                    await _accessibilityService.testAccessibilityFeatures();
                _showTestResults(result);
              },
              icon: const Icon(Icons.accessibility_new),
              label: const Text('Test All Features'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () async {
                await _accessibilityService
                    .speakText('This is a test of the text-to-speech feature.');
              },
              icon: const Icon(Icons.volume_up),
              label: const Text('Test Text-to-Speech'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTestResults(AccessibilityTestResult result) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Accessibility Test Results'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Overall Score: ${(result.overallScore * 100).round()}%'),
            const SizedBox(height: 16),
            const Text('Test Results:',
                style: TextStyle(fontWeight: FontWeight.bold)),
            ...result.results.entries.map(
              (entry) => ListTile(
                title: Text(entry.key.replaceAll('_', ' ').toUpperCase()),
                trailing: Icon(
                  entry.value ? Icons.check_circle : Icons.error,
                  color: entry.value ? Colors.green : Colors.red,
                ),
              ),
            ),
            if (result.issues.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Issues Found:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              ...result.issues.map((issue) => Text('• $issue')),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _updateSettings,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: Colors.white.withValues(alpha: 0.25),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
        ),
        child: Text(
          'Save Settings',
          style: glassTextStyle(
            const TextStyle(fontSize: 16),
            color: Colors.white,
          ).copyWith(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // Helper to modernize Switch styling and remove deprecated activeColor usage
  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(color: Colors.white)),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStatePropertyAll(
          Colors.white.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}
