import 'package:flutter/material.dart';
import 'dart:ui';
import '../../services/tts_service.dart';
import '../../theme/app_theme.dart';

/// Flashcard Audio Controls Widget
/// Shows speaker button, playback controls, and speed settings
/// Uses glass UI style for consistent app theme
class FlashcardAudioControls extends StatefulWidget {
  final String text;
  final bool isVisible;
  final Color? buttonColor;
  final double? iconSize;

  const FlashcardAudioControls({
    super.key,
    required this.text,
    this.isVisible = true,
    this.buttonColor,
    this.iconSize,
  });

  @override
  State<FlashcardAudioControls> createState() => _FlashcardAudioControlsState();
}

class _FlashcardAudioControlsState extends State<FlashcardAudioControls>
    with SingleTickerProviderStateMixin {
  final TTSService _tts = TTSService();
  bool _showControls = false;
  late AnimationController _controlsAnimationController;
  late Animation<Offset> _controlsSlideAnimation;

  @override
  void initState() {
    super.initState();

    // Initialize controls animation
    _controlsAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _controlsSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controlsAnimationController,
      curve: Curves.easeOutCubic,
    ));

    // Listen to TTS state changes
    _tts.setStateChangedCallback(_updateState);
  }

  void _updateState() {
    if (mounted) {
      setState(() {
        _showControls = _tts.isPlaying || _tts.isPaused;
        if (_showControls) {
          _controlsAnimationController.forward();
        } else {
          _controlsAnimationController.reverse();
        }
      });
    }
  }

  Future<void> _handleSpeakerTap() async {
    if (_tts.isPlaying || _tts.isPaused) {
      await _tts.stop();
    } else {
      await _tts.speak(widget.text);
    }
  }

  Future<void> _handlePlayPause() async {
    if (_tts.isPaused) {
      await _tts.resume();
    } else if (_tts.isPlaying) {
      await _tts.pause();
    } else {
      await _tts.speak(widget.text);
    }
  }

  Future<void> _handleStop() async {
    await _tts.stop();
  }

  Future<void> _handleRestart() async {
    await _tts.stop();
    await _tts.speak(widget.text);
  }

  void _showSpeedPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _SpeedPickerSheet(
        currentSpeed: _tts.speed,
        onSpeedChanged: (speed) async {
          await _tts.setSpeed(speed);
          setState(() {});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible) return const SizedBox.shrink();

    return Stack(
      children: [
        // Speaker Button (always visible)
        _buildSpeakerButton(),

        // Playback Controls (slide up when playing)
        if (_showControls) _buildControlsBar(),
      ],
    );
  }

  Widget _buildSpeakerButton() {
    final isActive = _tts.isPlaying || _tts.isPaused;

    return Positioned(
      top: 8,
      right: 8,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _handleSpeakerTap,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppTheme.primaryColor.withValues(alpha: 0.9)
                      : Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  isActive ? Icons.stop_rounded : Icons.volume_up_rounded,
                  color: isActive
                      ? Colors.white
                      : widget.buttonColor ?? AppTheme.primaryColor,
                  size: widget.iconSize ?? 24,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlsBar() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: SlideTransition(
        position: _controlsSlideAnimation,
        child: ClipRRect(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(AppTheme.radiusXL),
            topRight: Radius.circular(AppTheme.radiusXL),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingM,
                vertical: AppTheme.spacingM,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.15),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(AppTheme.radiusXL),
                  topRight: Radius.circular(AppTheme.radiusXL),
                ),
                border: Border(
                  top: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                  left: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                  right: BorderSide(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Play/Pause Button
                  _buildGlassIconButton(
                    icon: _tts.isPaused || !_tts.isPlaying
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    onPressed: _handlePlayPause,
                    tooltip:
                        _tts.isPaused || !_tts.isPlaying ? 'Play' : 'Pause',
                    color: AppTheme.primaryColor,
                    size: 28,
                  ),

                  // Stop Button
                  _buildGlassIconButton(
                    icon: Icons.stop_rounded,
                    onPressed: _handleStop,
                    tooltip: 'Stop',
                    color: AppTheme.errorColor,
                    size: 24,
                  ),

                  // Restart Button
                  _buildGlassIconButton(
                    icon: Icons.replay_rounded,
                    onPressed: _handleRestart,
                    tooltip: 'Restart',
                    color: AppTheme.primaryColor,
                    size: 24,
                  ),

                  // Speed Control
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _showSpeedPicker,
                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spacingM,
                          vertical: AppTheme.spacingS,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${_tts.speed.toStringAsFixed(1)}x',
                              style: AppTheme.labelMedium.copyWith(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_drop_down_rounded,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGlassIconButton({
    required IconData icon,
    required VoidCallback onPressed,
    required String tooltip,
    required Color color,
    double size = 24,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: color.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: Icon(
              icon,
              size: size,
              color: color,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controlsAnimationController.dispose();
    _tts.clearCallbacks();
    super.dispose();
  }
}

/// Speed Picker Bottom Sheet
class _SpeedPickerSheet extends StatelessWidget {
  final double currentSpeed;
  final void Function(double speed) onSpeedChanged;

  const _SpeedPickerSheet({
    required this.currentSpeed,
    required this.onSpeedChanged,
  });

  static const List<double> speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0];

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(AppTheme.radiusXXL),
        topRight: Radius.circular(AppTheme.radiusXXL),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppTheme.radiusXXL),
              topRight: Radius.circular(AppTheme.radiusXXL),
            ),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
              left: BorderSide(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
              right: BorderSide(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: AppTheme.spacingM),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Title
              Padding(
                padding: const EdgeInsets.all(AppTheme.spacingL),
                child: Text(
                  'Reading Speed',
                  style: AppTheme.headline6.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              // Speed Options
              ...speeds.map((speed) {
                final isSelected = speed == currentSpeed;
                return ListTile(
                  leading: Icon(
                    speed < 1.0
                        ? Icons.speed
                        : speed == 1.0
                            ? Icons.play_circle_outline
                            : Icons.fast_forward_rounded,
                    color: isSelected
                        ? AppTheme.primaryColor
                        : AppTheme.textSecondary,
                  ),
                  title: Text(
                    '${speed.toStringAsFixed(2)}x',
                    style: AppTheme.bodyLarge.copyWith(
                      color: isSelected
                          ? AppTheme.primaryColor
                          : AppTheme.textPrimary,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    _getSpeedDescription(speed),
                    style: AppTheme.bodySmall.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.primaryColor,
                        )
                      : null,
                  onTap: () {
                    onSpeedChanged(speed);
                    Navigator.pop(context);
                  },
                );
              }),

              SizedBox(
                  height: MediaQuery.of(context).padding.bottom +
                      AppTheme.spacingM),
            ],
          ),
        ),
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
}
