import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Real-time audio waveform painter
///
/// Visualizes audio amplitude in real-time with beautiful wave animation
/// Supports both listening (input) and speaking (output) modes
class RealtimeWaveformPainter extends CustomPainter {
  final List<double> audioSamples;
  final bool isListening;
  final bool isSpeaking;
  final Color color;
  final double animationValue;
  final int maxSamples;

  RealtimeWaveformPainter({
    required this.audioSamples,
    required this.isListening,
    required this.isSpeaking,
    required this.color,
    required this.animationValue,
    this.maxSamples = 50,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (audioSamples.isEmpty) {
      _drawIdleState(canvas, size);
      return;
    }

    final centerY = size.height / 2;
    final barWidth = size.width / maxSamples;

    // Draw waveform bars
    for (int i = 0; i < min(audioSamples.length, maxSamples); i++) {
      final x = i * barWidth + barWidth / 2;
      final amplitude = audioSamples[i].clamp(0.0, 1.0);
      final barHeight = amplitude * size.height * 0.8;

      // Gradient effect based on position
      final gradient = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.3),
          color,
          color.withValues(alpha: 0.3),
        ],
      );

      final gradientPaint = Paint()
        ..shader = gradient.createShader(
          Rect.fromLTWH(x - 1, centerY - barHeight / 2, 2, barHeight),
        )
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      // Draw bar
      canvas.drawLine(
        Offset(x, centerY - barHeight / 2),
        Offset(x, centerY + barHeight / 2),
        gradientPaint,
      );

      // Add glow effect for active state
      if (isListening || isSpeaking) {
        final glowPaint = Paint()
          ..color = color.withValues(alpha: 0.2)
          ..strokeWidth = 6.0
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

        canvas.drawLine(
          Offset(x, centerY - barHeight / 2),
          Offset(x, centerY + barHeight / 2),
          glowPaint,
        );
      }
    }
  }

  void _drawIdleState(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.3)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final centerY = size.height / 2;

    // Draw flat line when idle
    canvas.drawLine(
      Offset(0, centerY),
      Offset(size.width, centerY),
      paint,
    );
  }

  @override
  bool shouldRepaint(RealtimeWaveformPainter oldDelegate) {
    return audioSamples != oldDelegate.audioSamples ||
        isListening != oldDelegate.isListening ||
        isSpeaking != oldDelegate.isSpeaking ||
        animationValue != oldDelegate.animationValue;
  }
}

/// Circular waveform widget for live voice chat
///
/// Displays a pulsing circular waveform with real-time audio visualization
/// Perfect for voice chat interfaces
class CircularWaveformWidget extends StatefulWidget {
  final List<double> audioSamples;
  final bool isListening;
  final bool isSpeaking;
  final bool isProcessing;
  final double size;
  final IconData? icon;

  const CircularWaveformWidget({
    super.key,
    required this.audioSamples,
    required this.isListening,
    required this.isSpeaking,
    required this.isProcessing,
    this.size = 200,
    this.icon,
  });

  @override
  State<CircularWaveformWidget> createState() => _CircularWaveformWidgetState();
}

class _CircularWaveformWidgetState extends State<CircularWaveformWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: CircularWaveformPainter(
            audioSamples: widget.audioSamples,
            isListening: widget.isListening,
            isSpeaking: widget.isSpeaking,
            isProcessing: widget.isProcessing,
            animationValue: _animation.value,
            color: widget.isListening
                ? AppTheme.primaryColor
                : widget.isSpeaking
                    ? AppTheme.accentColor
                    : Colors.white,
          ),
          child: Center(
            child: Icon(
              widget.icon ??
                  (widget.isListening
                      ? Icons.mic
                      : widget.isSpeaking
                          ? Icons.volume_up
                          : widget.isProcessing
                              ? Icons.psychology
                              : Icons.mic_none),
              size: widget.size * 0.4,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}

/// Circular waveform painter
///
/// Draws concentric circles with amplitude-based variations
class CircularWaveformPainter extends CustomPainter {
  final List<double> audioSamples;
  final bool isListening;
  final bool isSpeaking;
  final bool isProcessing;
  final double animationValue;
  final Color color;

  CircularWaveformPainter({
    required this.audioSamples,
    required this.isListening,
    required this.isSpeaking,
    required this.isProcessing,
    required this.animationValue,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width * 0.35;

    // Calculate average amplitude
    final avgAmplitude = audioSamples.isEmpty
        ? 0.0
        : audioSamples.reduce((a, b) => a + b) / audioSamples.length;

    // Draw multiple concentric rings
    for (int i = 3; i > 0; i--) {
      final ringRadius = baseRadius + (i * 20.0);
      final alpha = (0.1 + animationValue * 0.2) / i;
      final amplitudeMultiplier =
          (isListening || isSpeaking) ? (1.0 + avgAmplitude * 0.3) : 1.0;

      final paint = Paint()
        ..color = color.withValues(alpha: alpha)
        ..strokeWidth = 2.0 + (isListening || isSpeaking ? avgAmplitude * 2 : 0)
        ..style = PaintingStyle.stroke;

      // Add glow
      final glowPaint = Paint()
        ..color = color.withValues(alpha: alpha * 0.5)
        ..strokeWidth = 4.0
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

      canvas.drawCircle(
        center,
        ringRadius * amplitudeMultiplier,
        glowPaint,
      );
      canvas.drawCircle(
        center,
        ringRadius * amplitudeMultiplier,
        paint,
      );
    }

    // Draw center circle with gradient
    final gradient = RadialGradient(
      colors: [
        color.withValues(alpha: 0.6 + avgAmplitude * 0.4),
        Colors.transparent,
      ],
    );

    final centerPaint = Paint()
      ..shader = gradient.createShader(
        Rect.fromCircle(center: center, radius: baseRadius),
      );

    canvas.drawCircle(center, baseRadius, centerPaint);

    // Draw inner glow
    if (isListening || isSpeaking) {
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.3 + avgAmplitude * 0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);

      canvas.drawCircle(center, baseRadius * 0.8, glowPaint);
    }
  }

  @override
  bool shouldRepaint(CircularWaveformPainter oldDelegate) {
    return audioSamples != oldDelegate.audioSamples ||
        isListening != oldDelegate.isListening ||
        isSpeaking != oldDelegate.isSpeaking ||
        animationValue != oldDelegate.animationValue;
  }
}

/// Audio level meter widget
///
/// Simple linear audio level meter for monitoring input/output
class AudioLevelMeter extends StatelessWidget {
  final double level;
  final bool isActive;
  final Color color;
  final double height;

  const AudioLevelMeter({
    super.key,
    required this.level,
    required this.isActive,
    this.color = AppTheme.primaryColor,
    this.height = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Stack(
          children: [
            // Level bar
            AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.3),
                    color,
                  ],
                ),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: level.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color,
                        color.withValues(alpha: 0.6),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Labels
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        isActive ? Icons.mic : Icons.mic_off,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Level',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${(level * 100).toInt()}%',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
