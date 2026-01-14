import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;

/// WhatsApp/Telegram-style audio recording overlay
/// Shows live waveform visualization while recording
class AudioRecordingOverlay extends StatefulWidget {
  final Duration duration;
  final bool isLocked;
  final VoidCallback onCancel;
  final VoidCallback onSend;
  final VoidCallback onLock;
  final Stream<double>? amplitudeStream;
  final bool isPaused;
  final VoidCallback? onPauseResume;

  const AudioRecordingOverlay({
    super.key,
    required this.duration,
    required this.isLocked,
    required this.onCancel,
    required this.onSend,
    required this.onLock,
    this.amplitudeStream,
    this.isPaused = false,
    this.onPauseResume,
  });

  @override
  State<AudioRecordingOverlay> createState() => _AudioRecordingOverlayState();
}

class _AudioRecordingOverlayState extends State<AudioRecordingOverlay>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _slideAnimation;
  final List<double> _amplitudes = [];
  final int _maxAmplitudes = 50;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _slideController.forward();

    // Listen to amplitude stream
    widget.amplitudeStream?.listen((amplitude) {
      if (mounted && !widget.isPaused) {
        setState(() {
          _amplitudes.add(amplitude);
          if (_amplitudes.length > _maxAmplitudes) {
            _amplitudes.removeAt(0);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 100 * _slideAnimation.value),
          child: Opacity(
            opacity: 1 - _slideAnimation.value,
            child: child,
          ),
        );
      },
      child: widget.isLocked ? _buildLockedMode() : _buildSlideMode(),
    );
  }

  Widget _buildSlideMode() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.shade900.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Slide to cancel indicator
          Row(
            children: [
              Icon(
                Icons.chevron_left,
                color: Colors.white.withValues(alpha: 0.5),
                size: 20,
              ),
              Text(
                'Slide to cancel',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
          const Spacer(),
          // Waveform visualization
          SizedBox(
            width: 80,
            height: 24,
            child: _buildMiniWaveform(),
          ),
          const SizedBox(width: 8),
          // Duration
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: _pulseAnimation.value),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _formatDuration(widget.duration),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 12),
          // Lock button
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              widget.onLock();
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_outline,
                size: 18,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockedMode() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade900.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Waveform
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _buildFullWaveform(),
          ),
          const SizedBox(height: 12),
          // Controls row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Cancel button
              GestureDetector(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  widget.onCancel();
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.delete_outline,
                    color: Colors.red.shade300,
                    size: 24,
                  ),
                ),
              ),
              // Duration with recording indicator
              Column(
                children: [
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: widget.isPaused
                                  ? Colors.orange
                                  : Colors.red
                                      .withValues(alpha: _pulseAnimation.value),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatDuration(widget.duration),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.isPaused ? 'Paused' : 'Recording',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
              // Pause/Resume button (if supported)
              if (widget.onPauseResume != null)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    widget.onPauseResume!();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      widget.isPaused ? Icons.mic : Icons.pause,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                )
              else
                const SizedBox(width: 48),
              // Send button
              GestureDetector(
                onTap: () {
                  HapticFeedback.heavyImpact();
                  widget.onSend();
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.blue.shade400, Colors.blue.shade600],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withValues(alpha: 0.4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.send,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniWaveform() {
    return CustomPaint(
      painter: _MiniWaveformPainter(
        amplitudes: _amplitudes,
        color: Colors.red.shade400,
        isPaused: widget.isPaused,
      ),
    );
  }

  Widget _buildFullWaveform() {
    return CustomPaint(
      painter: _FullWaveformPainter(
        amplitudes: _amplitudes,
        color: Colors.red.shade400,
        backgroundColor: Colors.white.withValues(alpha: 0.1),
        isPaused: widget.isPaused,
      ),
    );
  }
}

class _MiniWaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  final Color color;
  final bool isPaused;

  _MiniWaveformPainter({
    required this.amplitudes,
    required this.color,
    required this.isPaused,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (amplitudes.isEmpty) return;

    final paint = Paint()
      ..color = isPaused ? color.withValues(alpha: 0.5) : color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final barWidth = size.width / 20;
    final spacing = barWidth * 1.5;
    final maxHeight = size.height;

    for (var i = 0; i < math.min(amplitudes.length, 15); i++) {
      final amplitude = amplitudes[amplitudes.length - 1 - i];
      final height = maxHeight * amplitude.clamp(0.1, 1.0);
      final x = size.width - (i * spacing);
      final y = (size.height - height) / 2;

      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniWaveformPainter oldDelegate) {
    return oldDelegate.amplitudes.length != amplitudes.length ||
        oldDelegate.isPaused != isPaused;
  }
}

class _FullWaveformPainter extends CustomPainter {
  final List<double> amplitudes;
  final Color color;
  final Color backgroundColor;
  final bool isPaused;

  _FullWaveformPainter({
    required this.amplitudes,
    required this.color,
    required this.backgroundColor,
    required this.isPaused,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw background
    final bgPaint = Paint()
      ..color = backgroundColor
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final barWidth = 3.0;
    final spacing = 5.0;
    final maxBars = (size.width / spacing).floor();

    // Draw background bars
    for (var i = 0; i < maxBars; i++) {
      final x = i * spacing;
      canvas.drawLine(
        Offset(x, size.height * 0.4),
        Offset(x, size.height * 0.6),
        bgPaint,
      );
    }

    if (amplitudes.isEmpty) return;

    // Draw amplitude bars
    final paint = Paint()
      ..color = isPaused ? color.withValues(alpha: 0.5) : color
      ..strokeWidth = barWidth
      ..strokeCap = StrokeCap.round;

    final maxHeight = size.height;
    final numBars = math.min(amplitudes.length, maxBars);

    for (var i = 0; i < numBars; i++) {
      final amplitude = amplitudes[i];
      final height = maxHeight * amplitude.clamp(0.1, 1.0);
      final x = i * spacing;
      final y = (size.height - height) / 2;

      canvas.drawLine(
        Offset(x, y),
        Offset(x, y + height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FullWaveformPainter oldDelegate) {
    return oldDelegate.amplitudes.length != amplitudes.length ||
        oldDelegate.isPaused != isPaused;
  }
}

/// Animated mic button for starting voice recording
class VoiceRecordButton extends StatefulWidget {
  final VoidCallback onStartRecording;
  final VoidCallback? onLongPressStart;
  final VoidCallback? onLongPressEnd;
  final bool isRecording;
  final double size;

  const VoiceRecordButton({
    super.key,
    required this.onStartRecording,
    this.onLongPressStart,
    this.onLongPressEnd,
    this.isRecording = false,
    this.size = 48,
  });

  @override
  State<VoiceRecordButton> createState() => _VoiceRecordButtonState();
}

class _VoiceRecordButtonState extends State<VoiceRecordButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (widget.isRecording) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(VoiceRecordButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRecording != oldWidget.isRecording) {
      if (widget.isRecording) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.reset();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        HapticFeedback.lightImpact();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        if (!widget.isRecording) {
          widget.onStartRecording();
        }
      },
      onTapCancel: () => setState(() => _isPressed = false),
      onLongPressStart: (_) {
        HapticFeedback.mediumImpact();
        widget.onLongPressStart?.call();
      },
      onLongPressEnd: (_) {
        HapticFeedback.lightImpact();
        widget.onLongPressEnd?.call();
      },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final scale = widget.isRecording ? _scaleAnimation.value : 1.0;
          final glow = widget.isRecording ? _glowAnimation.value : 0.0;

          return AnimatedScale(
            scale: _isPressed ? 0.9 : scale,
            duration: const Duration(milliseconds: 100),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: widget.isRecording
                    ? Colors.red.shade600
                    : Colors.blue.shade600,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.isRecording
                        ? Colors.red.withValues(alpha: 0.5 * glow)
                        : Colors.blue.withValues(alpha: 0.3),
                    blurRadius: widget.isRecording ? 20 * glow : 8,
                    spreadRadius: widget.isRecording ? 5 * glow : 0,
                  ),
                ],
              ),
              child: Icon(
                widget.isRecording ? Icons.stop : Icons.mic,
                color: Colors.white,
                size: widget.size * 0.5,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Recording slide-to-cancel gesture handler
class RecordingSlideHandler extends StatefulWidget {
  final Widget child;
  final VoidCallback onCancel;
  final double cancelThreshold;

  const RecordingSlideHandler({
    super.key,
    required this.child,
    required this.onCancel,
    this.cancelThreshold = 100,
  });

  @override
  State<RecordingSlideHandler> createState() => _RecordingSlideHandlerState();
}

class _RecordingSlideHandlerState extends State<RecordingSlideHandler> {
  double _slideOffset = 0;
  bool _isCancelled = false;

  @override
  Widget build(BuildContext context) {
    final cancelProgress =
        (_slideOffset.abs() / widget.cancelThreshold).clamp(0.0, 1.0);

    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (_isCancelled) return;
        setState(() {
          _slideOffset = (_slideOffset + details.delta.dx)
              .clamp(-widget.cancelThreshold * 1.5, 0.0);
        });

        if (_slideOffset.abs() >= widget.cancelThreshold) {
          _isCancelled = true;
          HapticFeedback.heavyImpact();
          widget.onCancel();
        }
      },
      onHorizontalDragEnd: (_) {
        if (!_isCancelled) {
          setState(() {
            _slideOffset = 0;
          });
        }
      },
      child: Transform.translate(
        offset: Offset(_slideOffset, 0),
        child: Opacity(
          opacity: 1 - (cancelProgress * 0.5),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Recording timer widget with animated dots
class RecordingTimer extends StatefulWidget {
  final Duration duration;
  final bool isPaused;

  const RecordingTimer({
    super.key,
    required this.duration,
    this.isPaused = false,
  });

  @override
  State<RecordingTimer> createState() => _RecordingTimerState();
}

class _RecordingTimerState extends State<RecordingTimer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    if (!widget.isPaused) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(RecordingTimer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPaused != oldWidget.isPaused) {
      if (widget.isPaused) {
        _controller.stop();
      } else {
        _controller.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDuration() {
    final minutes =
        widget.duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds =
        widget.duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: widget.isPaused
                    ? Colors.orange
                    : Colors.red.withValues(alpha: 0.5 + (_controller.value * 0.5)),
                shape: BoxShape.circle,
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        Text(
          _formatDuration(),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
