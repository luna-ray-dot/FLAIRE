import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../../providers/gradient_theme_provider.dart';

/// Voice Message Player Widget - WhatsApp Parity Feature
///
/// Features:
/// - Animated waveform visualization
/// - Play/Pause with animated state transitions
/// - Seek by tapping on waveform
/// - Duration display (current / total)
/// - Playback speed control (1x, 1.5x, 2x)
/// - Glassmorphic design
class VoiceMessagePlayer extends StatefulWidget {
  final String audioUrl;
  final int? durationInSeconds;
  final bool isCurrentUser;
  final VoidCallback? onPlayStateChanged;

  const VoiceMessagePlayer({
    super.key,
    required this.audioUrl,
    this.durationInSeconds,
    this.isCurrentUser = false,
    this.onPlayStateChanged,
  });

  @override
  State<VoiceMessagePlayer> createState() => _VoiceMessagePlayerState();
}

class _VoiceMessagePlayerState extends State<VoiceMessagePlayer>
    with TickerProviderStateMixin {
  late AudioPlayer _audioPlayer;
  late AnimationController _playPauseController;
  late AnimationController _waveAnimationController;

  bool _isPlaying = false;
  bool _isLoading = true;
  bool _hasError = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  double _playbackSpeed = 1.0;

  // Waveform data - can be pre-computed and stored in message metadata,
  // or generated deterministically from audio URL hash for consistent display
  late List<double> _waveformData;

  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _initializeAnimations();
    _generateWaveformData();
    _initializePlayer();
  }

  void _initializeAnimations() {
    _playPauseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _waveAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  void _generateWaveformData() {
    // Generate deterministic waveform based on audio URL hash
    // This ensures consistent waveform display for the same audio file
    // For real audio analysis, use packages like:
    // - flutter_audio_waveforms (for pre-rendering)
    // - just_waveform (for extraction)
    // - Or compute server-side during upload and store in message metadata
    final random = Random(widget.audioUrl.hashCode);
    _waveformData = List.generate(
      40,
      (_) => 0.2 + random.nextDouble() * 0.8,
    );
  }

  Future<void> _initializePlayer() async {
    try {
      // Set up listeners
      _positionSubscription = _audioPlayer.positionStream.listen((position) {
        if (mounted) {
          setState(() => _position = position);
        }
      });

      _durationSubscription = _audioPlayer.durationStream.listen((duration) {
        if (mounted && duration != null) {
          setState(() => _duration = duration);
        }
      });

      _playerStateSubscription = _audioPlayer.playerStateStream.listen((state) {
        if (mounted) {
          setState(() {
            _isPlaying = state.playing;
            if (state.playing) {
              _playPauseController.forward();
            } else {
              _playPauseController.reverse();
            }
          });

          // Handle completion
          if (state.processingState == ProcessingState.completed) {
            _audioPlayer.seek(Duration.zero);
            _audioPlayer.pause();
          }

          widget.onPlayStateChanged?.call();
        }
      });

      // Load audio
      await _audioPlayer.setUrl(widget.audioUrl);

      // Set initial duration if provided
      if (widget.durationInSeconds != null) {
        _duration = Duration(seconds: widget.durationInSeconds!);
      }

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint('Error initializing audio player: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _playerStateSubscription?.cancel();
    _playPauseController.dispose();
    _waveAnimationController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _togglePlayPause() async {
    if (_isPlaying) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.play();
    }
  }

  Future<void> _seekToPosition(double percentage) async {
    final position = Duration(
      milliseconds: (_duration.inMilliseconds * percentage).round(),
    );
    await _audioPlayer.seek(position);
  }

  void _cyclePlaybackSpeed() {
    setState(() {
      if (_playbackSpeed == 1.0) {
        _playbackSpeed = 1.5;
      } else if (_playbackSpeed == 1.5) {
        _playbackSpeed = 2.0;
      } else {
        _playbackSpeed = 1.0;
      }
    });
    _audioPlayer.setSpeed(_playbackSpeed);
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();
    final progressPercentage = _duration.inMilliseconds > 0
        ? _position.inMilliseconds / _duration.inMilliseconds
        : 0.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.isCurrentUser
                ? theme.currentGradient.colors.first.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Play/Pause button
              _buildPlayButton(theme),

              const SizedBox(width: 12),

              // Waveform and duration
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Waveform
                    _buildWaveform(progressPercentage, theme),

                    const SizedBox(height: 4),

                    // Duration and speed
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_formatDuration(_position)} / ${_formatDuration(_duration)}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 11,
                          ),
                        ),
                        GestureDetector(
                          onTap: _cyclePlaybackSpeed,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${_playbackSpeed}x',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayButton(GradientThemeProvider theme) {
    if (_isLoading) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.2),
        ),
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        ),
      );
    }

    if (_hasError) {
      return Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.red.withValues(alpha: 0.3),
        ),
        child: const Icon(
          Icons.error_outline,
          color: Colors.white,
          size: 24,
        ),
      );
    }

    return GestureDetector(
      onTap: _togglePlayPause,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              theme.currentGradient.colors.first,
              theme.currentGradient.colors.last,
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: theme.currentGradient.colors.first.withValues(alpha: 0.4),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: AnimatedIcon(
          icon: AnimatedIcons.play_pause,
          progress: _playPauseController,
          color: Colors.white,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildWaveform(double progress, GradientThemeProvider theme) {
    return GestureDetector(
      onTapDown: (details) {
        final RenderBox box = context.findRenderObject() as RenderBox;
        final localPosition = box.globalToLocal(details.globalPosition);
        // Calculate percentage based on tap position
        // Adjust for padding and play button width
        final waveformWidth =
            box.size.width - 44 - 24; // Subtract play button and padding
        final tapX =
            localPosition.dx - 44 - 12; // Offset for play button and padding
        if (tapX > 0 && tapX < waveformWidth) {
          final percentage = tapX / waveformWidth;
          _seekToPosition(percentage.clamp(0.0, 1.0));
        }
      },
      child: SizedBox(
        height: 32,
        child: AnimatedBuilder(
          animation: _waveAnimationController,
          builder: (context, child) {
            return CustomPaint(
              painter: WaveformPainter(
                waveformData: _waveformData,
                progress: progress,
                isPlaying: _isPlaying,
                animationValue: _waveAnimationController.value,
                playedColor: theme.currentGradient.colors.first,
                unplayedColor: Colors.white.withValues(alpha: 0.3),
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

/// Custom painter for waveform visualization
class WaveformPainter extends CustomPainter {
  final List<double> waveformData;
  final double progress;
  final bool isPlaying;
  final double animationValue;
  final Color playedColor;
  final Color unplayedColor;

  WaveformPainter({
    required this.waveformData,
    required this.progress,
    required this.isPlaying,
    required this.animationValue,
    required this.playedColor,
    required this.unplayedColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width / waveformData.length;
    final spacing = barWidth * 0.3;
    final actualBarWidth = barWidth - spacing;
    final maxHeight = size.height * 0.9;

    final playedPaint = Paint()
      ..color = playedColor
      ..style = PaintingStyle.fill;

    final unplayedPaint = Paint()
      ..color = unplayedColor
      ..style = PaintingStyle.fill;

    for (int i = 0; i < waveformData.length; i++) {
      final x = i * barWidth + spacing / 2;
      final barProgress = i / waveformData.length;

      // Add animation when playing
      double heightMultiplier = waveformData[i];
      if (isPlaying &&
          barProgress >= progress - 0.05 &&
          barProgress <= progress + 0.05) {
        // Animate bars near the playhead
        heightMultiplier *= 0.8 + 0.4 * sin(animationValue * 2 * pi + i * 0.5);
      }

      final barHeight = maxHeight * heightMultiplier;
      final y = (size.height - barHeight) / 2;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, actualBarWidth, barHeight),
        const Radius.circular(2),
      );

      // Use played color for bars before progress
      canvas.drawRRect(
        rect,
        barProgress <= progress ? playedPaint : unplayedPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return progress != oldDelegate.progress ||
        isPlaying != oldDelegate.isPlaying ||
        animationValue != oldDelegate.animationValue;
  }
}

/// Enhanced Voice Recording Widget with Waveform
class VoiceRecordingIndicator extends StatefulWidget {
  final Duration recordingDuration;
  final bool isRecording;
  final VoidCallback onStop;
  final VoidCallback onCancel;

  const VoiceRecordingIndicator({
    super.key,
    required this.recordingDuration,
    required this.isRecording,
    required this.onStop,
    required this.onCancel,
  });

  @override
  State<VoiceRecordingIndicator> createState() =>
      _VoiceRecordingIndicatorState();
}

class _VoiceRecordingIndicatorState extends State<VoiceRecordingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final List<double> _amplitudeHistory = [];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Simulate amplitude changes for waveform
    _startAmplitudeSimulation();
  }

  void _startAmplitudeSimulation() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted && widget.isRecording) {
        setState(() {
          _amplitudeHistory.add(0.3 + Random().nextDouble() * 0.7);
          if (_amplitudeHistory.length > 30) {
            _amplitudeHistory.removeAt(0);
          }
        });
        _startAmplitudeSimulation();
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<GradientThemeProvider>();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          // Cancel button
          GestureDetector(
            onTap: widget.onCancel,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_outline,
                color: Colors.red,
                size: 20,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Recording indicator with pulse
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),

          const SizedBox(width: 12),

          // Live waveform
          Expanded(
            child: SizedBox(
              height: 24,
              child: CustomPaint(
                painter: LiveWaveformPainter(
                  amplitudes: _amplitudeHistory,
                  color: Colors.red,
                ),
                size: Size.infinite,
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Duration
          Text(
            _formatDuration(widget.recordingDuration),
            style: const TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),

          const SizedBox(width: 12),

          // Stop/Send button
          GestureDetector(
            onTap: widget.onStop,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.currentGradient.colors.first,
                    theme.currentGradient.colors.last,
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.send,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Painter for live recording waveform
class LiveWaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  final Color color;

  LiveWaveformPainter({
    required this.amplitudes,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (amplitudes.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final barWidth = size.width / 30;
    final spacing = barWidth * 0.3;
    final actualBarWidth = barWidth - spacing;

    for (int i = 0; i < amplitudes.length && i < 30; i++) {
      final x = i * barWidth + spacing / 2;
      final barHeight = size.height * amplitudes[i];
      final y = (size.height - barHeight) / 2;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, actualBarWidth, barHeight),
        const Radius.circular(2),
      );

      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant LiveWaveformPainter oldDelegate) {
    return amplitudes.length != oldDelegate.amplitudes.length;
  }
}
