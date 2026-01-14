import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../models/ceat/cognitive_metrics.dart';

/// Circular gauge to display cognitive load with visual indicators
class CognitiveLoadGauge extends StatelessWidget {
  final CognitiveMetrics cognitiveMetrics;

  const CognitiveLoadGauge({
    super.key,
    required this.cognitiveMetrics,
  });

  @override
  Widget build(BuildContext context) {
    final fatiguePercent = (cognitiveMetrics.fatigueScore * 100).toInt();

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cognitive Load',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Circular Gauge
            Center(
              child: SizedBox(
                width: 160,
                height: 160,
                child: CustomPaint(
                  painter: _GaugePainter(
                    value: cognitiveMetrics.fatigueScore,
                    color: _getFatigueColor(cognitiveMetrics.fatigueScore),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$fatiguePercent%',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color:
                                _getFatigueColor(cognitiveMetrics.fatigueScore),
                          ),
                        ),
                        Text(
                          _getFatigueLabel(cognitiveMetrics.fatigueScore),
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Metrics Grid
            _buildMetricRow(
              icon: Icons.speed,
              label: 'Cognitive Load',
              value: cognitiveMetrics.load.name.toUpperCase(),
              color: _getFatigueColor(cognitiveMetrics.fatigueScore),
            ),
            const SizedBox(height: 8),
            _buildMetricRow(
              icon: Icons.visibility,
              label: 'Attention Remaining',
              value: '${cognitiveMetrics.attentionSpanRemaining.inMinutes} min',
              color: Colors.green,
            ),
            const SizedBox(height: 8),
            _buildMetricRow(
              icon: Icons.error_outline,
              label: 'Interaction Gaps',
              value: '${cognitiveMetrics.interactionGaps}',
              color: Colors.red,
            ),
            const SizedBox(height: 8),
            _buildMetricRow(
              icon: Icons.schedule,
              label: 'Session Duration',
              value: '${cognitiveMetrics.sessionDuration.inMinutes} min',
              color: Colors.orange,
            ),

            // Break Recommendation
            if (cognitiveMetrics.fatigueScore > 0.7) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info, color: Colors.amber, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _getBreakRecommendation(cognitiveMetrics.fatigueScore),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Color _getFatigueColor(double fatigue) {
    if (fatigue < 0.4) return Colors.green;
    if (fatigue < 0.7) return Colors.orange;
    return Colors.red;
  }

  String _getFatigueLabel(double fatigue) {
    if (fatigue < 0.4) return 'Low';
    if (fatigue < 0.7) return 'Medium';
    return 'High';
  }

  String _getBreakRecommendation(double fatigue) {
    if (fatigue > 0.85) {
      return 'High fatigue detected. Take a 10-15 minute break.';
    } else {
      return 'Consider taking a 5-minute break to refresh.';
    }
  }
}

/// Custom painter for circular gauge
class _GaugePainter extends CustomPainter {
  final double value;
  final Color color;

  _GaugePainter({required this.value, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    // Background arc
    final backgroundPaint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 6),
      -math.pi,
      2 * math.pi,
      false,
      backgroundPaint,
    );

    // Foreground arc (progress)
    final foregroundPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: 0.5),
          color,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..strokeWidth = 12
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 6),
      -math.pi,
      2 * math.pi * value,
      false,
      foregroundPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
