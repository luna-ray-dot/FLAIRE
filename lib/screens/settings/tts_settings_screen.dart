import 'package:flutter/material.dart';
import '../../services/tts_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/ui/glass_card.dart';

/// TTS Settings Screen
/// Allows users to configure Text-to-Speech preferences
class TTSSettingsScreen extends StatefulWidget {
  const TTSSettingsScreen({super.key});

  @override
  State<TTSSettingsScreen> createState() => _TTSSettingsScreenState();
}

class _TTSSettingsScreenState extends State<TTSSettingsScreen> {
  final TTSService _tts = TTSService();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTTSData();
  }

  Future<void> _loadTTSData() async {
    try {
      await _tts.initialize();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading TTS data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _testTTS() async {
    await _tts.speak(
        'This is a test of the text to speech system at the current speed and pitch settings.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Audio Settings'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              children: [
                // Header
                Text(
                  'Text-to-Speech Settings',
                  style: AppTheme.headline5.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  'Customize how flashcards and content are read aloud',
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXL),

                // Auto-Play Toggle
                GlassCard(
                  child: SwitchListTile(
                    title: const Text('Auto-play on flip'),
                    subtitle:
                        const Text('Automatically read card when flipped'),
                    value: _tts.autoPlayOnFlip,
                    onChanged: (value) async {
                      await _tts.setAutoPlayOnFlip(value);
                      setState(() {});
                    },
                    activeTrackColor: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),

                // Word Highlighting Toggle
                GlassCard(
                  child: SwitchListTile(
                    title: const Text('Highlight words'),
                    subtitle: const Text('Show which word is being read'),
                    value: _tts.highlightWords,
                    onChanged: (value) async {
                      await _tts.setHighlightWords(value);
                      setState(() {});
                    },
                    activeTrackColor: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXL),

                // Speed Control
                Text(
                  'Reading Speed',
                  style: AppTheme.headline6.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                GlassCard(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.speed,
                            color: AppTheme.primaryColor),
                        title: Text('${_tts.speed.toStringAsFixed(2)}x'),
                        subtitle: Text(_getSpeedDescription(_tts.speed)),
                      ),
                      Slider(
                        value: _tts.speed,
                        min: 0.5,
                        max: 2.0,
                        divisions: 15,
                        label: '${_tts.speed.toStringAsFixed(2)}x',
                        onChanged: (value) async {
                          await _tts.setSpeed(value);
                          setState(() {});
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingL,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '0.5x',
                              style: AppTheme.bodySmall.copyWith(
                                color: AppTheme.textTertiary,
                              ),
                            ),
                            Text(
                              '2.0x',
                              style: AppTheme.bodySmall.copyWith(
                                color: AppTheme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingM),
                    ],
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXL),

                // Pitch Control
                Text(
                  'Voice Pitch',
                  style: AppTheme.headline6.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                GlassCard(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.graphic_eq,
                            color: AppTheme.primaryColor),
                        title: Text('${_tts.pitch.toStringAsFixed(2)}'),
                        subtitle: Text(_getPitchDescription(_tts.pitch)),
                      ),
                      Slider(
                        value: _tts.pitch,
                        min: 0.5,
                        max: 2.0,
                        divisions: 15,
                        label: '${_tts.pitch.toStringAsFixed(2)}',
                        onChanged: (value) async {
                          await _tts.setPitch(value);
                          setState(() {});
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingL,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Lower',
                              style: AppTheme.bodySmall.copyWith(
                                color: AppTheme.textTertiary,
                              ),
                            ),
                            Text(
                              'Higher',
                              style: AppTheme.bodySmall.copyWith(
                                color: AppTheme.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingM),
                    ],
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXL),

                // Volume Control
                Text(
                  'Volume',
                  style: AppTheme.headline6.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                GlassCard(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          _tts.volume > 0.5
                              ? Icons.volume_up
                              : _tts.volume > 0
                                  ? Icons.volume_down
                                  : Icons.volume_off,
                          color: AppTheme.primaryColor,
                        ),
                        title: Text('${(_tts.volume * 100).toInt()}%'),
                      ),
                      Slider(
                        value: _tts.volume,
                        min: 0.0,
                        max: 1.0,
                        divisions: 10,
                        label: '${(_tts.volume * 100).toInt()}%',
                        onChanged: (value) async {
                          await _tts.setVolume(value);
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: AppTheme.spacingM),
                    ],
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXL),

                // Test Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _testTTS,
                    icon: const Icon(Icons.play_circle_outline),
                    label: const Text('Test Voice Settings'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: context.onPrimaryColor,
                      padding: const EdgeInsets.symmetric(
                        vertical: AppTheme.spacingL,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusL),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXL),

                // Info Card
                GlassCard(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTheme.spacingL),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: AppTheme.spacingS),
                            Text(
                              'How to Use',
                              style: AppTheme.labelLarge.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.spacingM),
                        _buildInfoRow(
                          Icons.volume_up,
                          'Tap speaker button to read entire card',
                        ),
                        _buildInfoRow(
                          Icons.touch_app,
                          'Tap any word to start reading from there',
                        ),
                        _buildInfoRow(
                          Icons.pause,
                          'Use controls to pause, stop, or restart',
                        ),
                        _buildInfoRow(
                          Icons.speed,
                          'Change speed during playback',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXL),
              ],
            ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 16,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(width: AppTheme.spacingS),
          Expanded(
            child: Text(
              text,
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getSpeedDescription(double speed) {
    if (speed <= 0.5) return 'Very slow - Best for pronunciation';
    if (speed <= 0.75) return 'Slow - Good for learning';
    if (speed == 1.0) return 'Normal - Comfortable pace';
    if (speed <= 1.25) return 'Slightly faster - Efficient';
    if (speed <= 1.5) return 'Fast - Quick review';
    if (speed <= 1.75) return 'Very fast - Speed reading';
    return 'Maximum - Challenge mode';
  }

  String _getPitchDescription(double pitch) {
    if (pitch < 0.8) return 'Deep voice';
    if (pitch < 1.0) return 'Slightly lower';
    if (pitch == 1.0) return 'Normal voice';
    if (pitch <= 1.2) return 'Slightly higher';
    return 'High voice';
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }
}
