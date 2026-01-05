// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../services/sound_service.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ai_tutor/voice_selector_widget.dart'; // 🎙️ AI Tutor voice selection

class SoundSettingsScreen extends StatefulWidget {
  const SoundSettingsScreen({super.key});

  @override
  State<SoundSettingsScreen> createState() => _SoundSettingsScreenState();
}

class _SoundSettingsScreenState extends State<SoundSettingsScreen> {
  late bool _soundsEnabled;
  late bool _hapticsEnabled;
  late double _volume;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final soundService = SoundService();
    setState(() {
      _soundsEnabled = soundService.soundsEnabled;
      _hapticsEnabled = soundService.hapticsEnabled;
      _volume = soundService.volume;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Sound & Haptic Settings',
          style: ResponsiveTypography.headline1(context),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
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
              // Frosted banner to justify dart:ui
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Text(
                      'Tune sounds, haptics, and volume. Test interactions below.',
                      style: glassTextStyle(
                        ResponsiveTypography.body1(context),
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),
              _buildSectionHeader('Sound Effects'),
              _buildSoundToggle(),
              const SizedBox(height: 16),
              _buildVolumeSlider(),
              const SizedBox(height: 24),
              _buildSectionHeader('Haptic Feedback'),
              _buildHapticToggle(),
              const SizedBox(height: 24),
              _buildSectionHeader('Test Sounds'),
              _buildTestButtons(),
              const SizedBox(height: 24),
              _buildSectionHeader('Test Haptics'),
              _buildHapticTestButtons(),

              // 🎙️ AI Tutor Voice Selection
              const SizedBox(height: 32),
              const Divider(color: Colors.white24, thickness: 1),
              const SizedBox(height: 24),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: const AITutorVoiceSelector(),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: glassTextStyle(
          ResponsiveTypography.headline2(context)
              .copyWith(fontWeight: FontWeight.bold),
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSoundToggle() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(
            Icons.volume_up,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sound Effects',
                  style: glassTextStyle(
                    ResponsiveTypography.title2(context)
                        .copyWith(fontWeight: FontWeight.w600),
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Play sound effects for interactions',
                  style: glassTextStyle(
                    ResponsiveTypography.body2(context),
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _soundsEnabled,
            onChanged: (value) async {
              setState(() {
                _soundsEnabled = value;
              });
              await SoundService().setSoundsEnabled(value);
              if (value) {
                await SoundService().playButtonConfirm();
              }
            },
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildVolumeSlider() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.volume_down,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Volume',
                  style: glassTextStyle(
                    AppTheme.headline6.copyWith(fontWeight: FontWeight.w600),
                    color: Colors.white,
                  ),
                ),
              ),
              Text(
                '${(_volume * 100).round()}%',
                style: glassTextStyle(
                  AppTheme.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: Colors.white.withValues(alpha: 0.6),
              inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
              thumbColor: Colors.white,
              disabledThumbColor: Colors.white.withValues(alpha: 0.3),
              overlayColor: Colors.white.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: _volume,
              onChanged: _soundsEnabled
                  ? (value) async {
                      setState(() {
                        _volume = value;
                      });
                      await SoundService().setVolume(value);
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHapticToggle() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(
            Icons.vibration,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Haptic Feedback',
                  style: glassTextStyle(
                    ResponsiveTypography.title2(context)
                        .copyWith(fontWeight: FontWeight.w600),
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Vibrate device for interactions',
                  style: glassTextStyle(
                    ResponsiveTypography.body2(context),
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _hapticsEnabled,
            onChanged: (value) async {
              setState(() {
                _hapticsEnabled = value;
              });
              await SoundService().setHapticsEnabled(value);
              if (value) {
                await SoundService().playHaptic(HapticType.medium);
              }
            },
            thumbColor: const WidgetStatePropertyAll(Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildTestButtons() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _soundsEnabled
                      ? () async {
                          await SoundService().playButtonTap();
                        }
                      : null,
                  icon: const Icon(Icons.touch_app),
                  label: const Text('Button Tap'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _soundsEnabled
                      ? () async {
                          await SoundService().playButtonConfirm();
                        }
                      : null,
                  icon: const Icon(Icons.check),
                  label: const Text('Confirm'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _soundsEnabled
                      ? () async {
                          await SoundService().playCorrectAnswer();
                        }
                      : null,
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Correct'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _soundsEnabled
                      ? () async {
                          await SoundService().playIncorrectAnswer();
                        }
                      : null,
                  icon: const Icon(Icons.cancel),
                  label: const Text('Incorrect'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _soundsEnabled
                      ? () async {
                          await SoundService().playCardFlip();
                        }
                      : null,
                  icon: const Icon(Icons.flip),
                  label: const Text('Card Flip'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.secondaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _soundsEnabled
                      ? () async {
                          await SoundService().playAchievementUnlock();
                        }
                      : null,
                  icon: const Icon(Icons.emoji_events),
                  label: const Text('Achievement'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHapticTestButtons() {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _hapticsEnabled
                      ? () async {
                          await SoundService().playHaptic(HapticType.light);
                        }
                      : null,
                  icon: const Icon(Icons.touch_app),
                  label: const Text('Light'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _hapticsEnabled
                      ? () async {
                          await SoundService().playHaptic(HapticType.medium);
                        }
                      : null,
                  icon: const Icon(Icons.touch_app),
                  label: const Text('Medium'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _hapticsEnabled
                      ? () async {
                          await SoundService().playHaptic(HapticType.heavy);
                        }
                      : null,
                  icon: const Icon(Icons.touch_app),
                  label: const Text('Heavy'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _hapticsEnabled
                      ? () async {
                          await SoundService().playHaptic(HapticType.selection);
                        }
                      : null,
                  icon: const Icon(Icons.touch_app),
                  label: const Text('Selection'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
