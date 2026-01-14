import 'package:flutter/material.dart';

/// Real-time frequency spectrum analyzer
class FrequencySpectrumAnalyzer extends StatelessWidget {
  final List<double> frequencyBands; // 0.0 to 1.0 for each frequency band
  final Color primaryColor;
  final Color accentColor;
  final bool showLabels;
  final double height;

  const FrequencySpectrumAnalyzer({
    super.key,
    required this.frequencyBands,
    this.primaryColor = Colors.blue,
    this.accentColor = Colors.cyan,
    this.showLabels = true,
    this.height = 120,
  });

  @override
  Widget build(BuildContext context) {
    // Ensure we have data
    final bands =
        frequencyBands.isEmpty ? List.filled(32, 0.0) : frequencyBands;

    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          if (showLabels)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Frequency Spectrum',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Row(
                    children: [
                      _buildLegendItem('Low', primaryColor),
                      const SizedBox(width: 12),
                      _buildLegendItem('High', accentColor),
                    ],
                  ),
                ],
              ),
            ),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: _SpectrumPainter(
                bands: bands,
                primaryColor: primaryColor,
                accentColor: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}

class _SpectrumPainter extends CustomPainter {
  final List<double> bands;
  final Color primaryColor;
  final Color accentColor;

  _SpectrumPainter({
    required this.bands,
    required this.primaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bands.isEmpty) return;

    final barCount = bands.length;
    final barWidth = (size.width / barCount) * 0.8;
    final spacing = (size.width / barCount) * 0.2;

    for (int i = 0; i < barCount; i++) {
      final x = i * (barWidth + spacing) + spacing / 2;
      final heightRatio = bands[i].clamp(0.0, 1.0);
      final barHeight = size.height * heightRatio;

      // Color gradient from primary to accent based on frequency
      final t = i / barCount;
      final color = Color.lerp(primaryColor, accentColor, t)!;

      // Draw bar with gradient
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - barHeight, barWidth, barHeight),
        const Radius.circular(2),
      );

      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            color,
            color.withValues(alpha: 0.5),
          ],
        ).createShader(rect.outerRect);

      canvas.drawRRect(rect, paint);

      // Glow effect for higher values
      if (heightRatio > 0.7) {
        final glowPaint = Paint()
          ..color = color.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
        canvas.drawRRect(rect, glowPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_SpectrumPainter oldDelegate) {
    return true; // Always repaint for real-time updates
  }
}

/// Audio buffer visualization showing incoming/outgoing data
class AudioBufferVisualization extends StatelessWidget {
  final int bufferSize;
  final int bufferUsed;
  final bool isInputBuffer;
  final Color color;

  const AudioBufferVisualization({
    super.key,
    required this.bufferSize,
    required this.bufferUsed,
    this.isInputBuffer = true,
    this.color = Colors.blue,
  });

  double get _fillRatio => bufferSize > 0 ? bufferUsed / bufferSize : 0.0;

  BufferStatus get _status {
    if (_fillRatio < 0.3) return BufferStatus.low;
    if (_fillRatio < 0.7) return BufferStatus.optimal;
    if (_fillRatio < 0.9) return BufferStatus.high;
    return BufferStatus.critical;
  }

  Color get _statusColor {
    switch (_status) {
      case BufferStatus.low:
        return Colors.orange;
      case BufferStatus.optimal:
        return Colors.green;
      case BufferStatus.high:
        return Colors.yellow;
      case BufferStatus.critical:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _statusColor.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isInputBuffer ? 'Input Buffer' : 'Output Buffer',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${(_fillRatio * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  color: _statusColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _fillRatio,
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              valueColor: AlwaysStoppedAnimation<Color>(_statusColor),
              minHeight: 6,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(bufferUsed / 1024).toStringAsFixed(1)} KB',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 9,
                ),
              ),
              Text(
                _status.toString().split('.').last.toUpperCase(),
                style: TextStyle(
                  color: _statusColor.withValues(alpha: 0.8),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum BufferStatus {
  low,
  optimal,
  high,
  critical,
}

/// Voice Activity Detection (VAD) indicator
class VoiceActivityIndicator extends StatelessWidget {
  final bool isActive;
  final double confidence; // 0.0 to 1.0
  final Color activeColor;
  final Color inactiveColor;

  const VoiceActivityIndicator({
    super.key,
    required this.isActive,
    required this.confidence,
    this.activeColor = Colors.green,
    this.inactiveColor = Colors.grey,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? activeColor : inactiveColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: color.withValues(alpha: 0.5),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Animated microphone icon
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              isActive ? Icons.mic : Icons.mic_off,
              color: color,
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          // VAD text
          Text(
            isActive ? 'Speaking' : 'Silent',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isActive) ...[
            const SizedBox(width: 8),
            // Confidence bars
            _buildConfidenceBars(color),
          ],
        ],
      ),
    );
  }

  Widget _buildConfidenceBars(Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final isActive = confidence > (index * 0.2);
        return Container(
          width: 2,
          height: 10 + (index * 1.5),
          margin: const EdgeInsets.only(left: 2),
          decoration: BoxDecoration(
            color: isActive ? color : color.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(1),
          ),
        );
      }),
    );
  }
}

/// Combined audio stats panel
class AudioStatsPanel extends StatelessWidget {
  final List<double> frequencyBands;
  final int inputBufferSize;
  final int inputBufferUsed;
  final int outputBufferSize;
  final int outputBufferUsed;
  final bool isVoiceActive;
  final double vadConfidence;

  const AudioStatsPanel({
    super.key,
    required this.frequencyBands,
    required this.inputBufferSize,
    required this.inputBufferUsed,
    required this.outputBufferSize,
    required this.outputBufferUsed,
    required this.isVoiceActive,
    required this.vadConfidence,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Frequency spectrum
        FrequencySpectrumAnalyzer(
          frequencyBands: frequencyBands,
          height: 100,
        ),
        const SizedBox(height: 12),

        // Buffer status
        Row(
          children: [
            Expanded(
              child: AudioBufferVisualization(
                bufferSize: inputBufferSize,
                bufferUsed: inputBufferUsed,
                isInputBuffer: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AudioBufferVisualization(
                bufferSize: outputBufferSize,
                bufferUsed: outputBufferUsed,
                isInputBuffer: false,
                color: Colors.purple,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // VAD indicator
        VoiceActivityIndicator(
          isActive: isVoiceActive,
          confidence: vadConfidence,
        ),
      ],
    );
  }
}
