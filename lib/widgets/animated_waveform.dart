import 'package:flutter/material.dart';
import 'dart:math' as math;

/// Animated waveform visualizer for voice input/output
class AnimatedWaveform extends StatefulWidget {
  final Stream<List<double>> waveformStream;
  final Color color;
  final double height;
  final bool isActive;

  const AnimatedWaveform({
    super.key,
    required this.waveformStream,
    this.color = Colors.blue,
    this.height = 100,
    this.isActive = true,
  });

  @override
  State<AnimatedWaveform> createState() => _AnimatedWaveformState();
}

class _AnimatedWaveformState extends State<AnimatedWaveform>
    with SingleTickerProviderStateMixin {
  List<double> _waveformData = List.filled(50, 0.0);
  late AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<double>>(
      stream: widget.waveformStream,
      initialData: _waveformData,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          _waveformData = snapshot.data!;
        }

        return AnimatedBuilder(
          animation: _glowController,
          builder: (context, child) {
            return Container(
              height: widget.height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    widget.color.withValues(alpha: 0.1),
                    widget.color.withValues(alpha: 0.05),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: widget.isActive
                    ? [
                        BoxShadow(
                          color: widget.color.withValues(
                            alpha: 0.3 + _glowController.value * 0.2,
                          ),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ]
                    : [],
              ),
              child: CustomPaint(
                painter: WaveformPainter(
                  waveformData: _waveformData,
                  color: widget.color,
                  isActive: widget.isActive,
                  glowIntensity: _glowController.value,
                ),
                size: Size.infinite,
              ),
            );
          },
        );
      },
    );
  }
}

class WaveformPainter extends CustomPainter {
  final List<double> waveformData;
  final Color color;
  final bool isActive;
  final double glowIntensity;

  WaveformPainter({
    required this.waveformData,
    required this.color,
    required this.isActive,
    required this.glowIntensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.3 + glowIntensity * 0.3)
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    final path = Path();
    final glowPath = Path();

    final barWidth = size.width / waveformData.length;
    final centerY = size.height / 2;

    for (int i = 0; i < waveformData.length; i++) {
      final x = i * barWidth + barWidth / 2;
      final normalizedValue = waveformData[i];

      // Create wave effect
      final amplitude = normalizedValue * (size.height / 2) * 0.8;
      final y1 = centerY - amplitude;

      // Add shimmer effect
      final shimmer =
          isActive ? math.sin(i * 0.5 + glowIntensity * math.pi * 2) * 5 : 0;

      if (i == 0) {
        path.moveTo(x, y1 + shimmer);
        glowPath.moveTo(x, y1 + shimmer);
      } else {
        // Smooth curves
        final prevX = (i - 1) * barWidth + barWidth / 2;
        final controlX = (prevX + x) / 2;

        path.quadraticBezierTo(
          controlX,
          y1 + shimmer,
          x,
          y1 + shimmer,
        );

        glowPath.quadraticBezierTo(
          controlX,
          y1 + shimmer,
          x,
          y1 + shimmer,
        );
      }
    }

    // Mirror for symmetry
    for (int i = waveformData.length - 1; i >= 0; i--) {
      final x = i * barWidth + barWidth / 2;
      final normalizedValue = waveformData[i];
      final amplitude = normalizedValue * (size.height / 2) * 0.8;
      final y2 = centerY + amplitude;
      final shimmer =
          isActive ? math.sin(i * 0.5 + glowIntensity * math.pi * 2) * 5 : 0;

      path.quadraticBezierTo(
        x,
        y2 - shimmer,
        x,
        y2 - shimmer,
      );

      glowPath.quadraticBezierTo(
        x,
        y2 - shimmer,
        x,
        y2 - shimmer,
      );
    }

    path.close();
    glowPath.close();

    // Draw glow first
    if (isActive) {
      canvas.drawPath(glowPath, glowPaint);
    }

    // Draw main wave
    canvas.drawPath(path, paint);

    // Draw individual bars for more detail
    final barPaint = Paint()
      ..color = color
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < waveformData.length; i++) {
      final x = i * barWidth + barWidth / 2;
      final normalizedValue = waveformData[i];
      final barHeight = normalizedValue * (size.height / 2) * 0.6;

      // Pulsing effect
      final pulse = isActive ? (1.0 + glowIntensity * 0.2) : 1.0;

      canvas.drawLine(
        Offset(x, centerY - barHeight * pulse),
        Offset(x, centerY + barHeight * pulse),
        barPaint,
      );
    }
  }

  @override
  bool shouldRepaint(WaveformPainter oldDelegate) {
    return oldDelegate.waveformData != waveformData ||
        oldDelegate.isActive != isActive ||
        oldDelegate.glowIntensity != glowIntensity;
  }
}

/// Simple circular waveform indicator
class CircularWaveformIndicator extends StatefulWidget {
  final Stream<double> levelStream;
  final Color color;
  final double size;

  const CircularWaveformIndicator({
    super.key,
    required this.levelStream,
    this.color = Colors.blue,
    this.size = 80,
  });

  @override
  State<CircularWaveformIndicator> createState() =>
      _CircularWaveformIndicatorState();
}

class _CircularWaveformIndicatorState extends State<CircularWaveformIndicator>
    with SingleTickerProviderStateMixin {
  double _currentLevel = 0.0;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<double>(
      stream: widget.levelStream,
      initialData: 0.0,
      builder: (context, snapshot) {
        _currentLevel = snapshot.data ?? 0.0;

        return AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // Outer pulse ring
                Container(
                  width: widget.size * (1.0 + _pulseController.value * 0.5),
                  height: widget.size * (1.0 + _pulseController.value * 0.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.color.withValues(
                        alpha: 0.3 * (1.0 - _pulseController.value),
                      ),
                      width: 2,
                    ),
                  ),
                ),
                // Inner circle
                Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        widget.color.withValues(alpha: 0.8),
                        widget.color.withValues(alpha: 0.3),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            widget.color.withValues(alpha: _currentLevel * 0.6),
                        blurRadius: 20 * _currentLevel,
                        spreadRadius: 5 * _currentLevel,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      Icons.mic,
                      color: Colors.white,
                      size: widget.size * 0.4,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
