import 'package:flutter/material.dart';

/// Connection quality indicator showing latency and signal strength
class ConnectionQualityIndicator extends StatelessWidget {
  final int latencyMs;
  final double signalStrength; // 0.0 to 1.0
  final bool isConnected;
  final VoidCallback? onTap;

  const ConnectionQualityIndicator({
    super.key,
    required this.latencyMs,
    required this.signalStrength,
    required this.isConnected,
    this.onTap,
  });

  ConnectionQuality get _quality {
    if (!isConnected) return ConnectionQuality.disconnected;
    if (latencyMs < 100 && signalStrength > 0.8) {
      return ConnectionQuality.excellent;
    }
    if (latencyMs < 250 && signalStrength > 0.6) return ConnectionQuality.good;
    if (latencyMs < 500 && signalStrength > 0.4) return ConnectionQuality.fair;
    return ConnectionQuality.poor;
  }

  Color get _color {
    switch (_quality) {
      case ConnectionQuality.excellent:
        return Colors.green;
      case ConnectionQuality.good:
        return Colors.lightGreen;
      case ConnectionQuality.fair:
        return Colors.orange;
      case ConnectionQuality.poor:
        return Colors.red;
      case ConnectionQuality.disconnected:
        return Colors.grey;
    }
  }

  IconData get _icon {
    if (!isConnected) return Icons.wifi_off;
    if (signalStrength > 0.8) return Icons.wifi;
    if (signalStrength > 0.6) return Icons.wifi_2_bar;
    if (signalStrength > 0.4) return Icons.wifi_1_bar;
    return Icons.wifi_off;
  }

  String get _label {
    if (!isConnected) return 'Offline';
    return '${latencyMs}ms';
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _color.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, color: _color, size: 16),
            const SizedBox(width: 6),
            Text(
              _label,
              style: TextStyle(
                color: _color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isConnected) ...[
              const SizedBox(width: 6),
              _buildSignalBars(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSignalBars() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(4, (index) {
        final isActive = signalStrength > (index * 0.25);
        return Container(
          width: 3,
          height: 8 + (index * 2.0),
          margin: const EdgeInsets.only(left: 2),
          decoration: BoxDecoration(
            color: isActive ? _color : _color.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(1),
          ),
        );
      }),
    );
  }
}

/// Detailed connection stats overlay
class ConnectionStatsOverlay extends StatelessWidget {
  final int latencyMs;
  final double jitterMs;
  final double packetLoss;
  final int bitrate;
  final String serverRegion;
  final Duration uptime;

  const ConnectionStatsOverlay({
    super.key,
    required this.latencyMs,
    required this.jitterMs,
    required this.packetLoss,
    required this.bitrate,
    required this.serverRegion,
    required this.uptime,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Connection Statistics',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          _buildStatRow(
              'Latency', '${latencyMs}ms', _getLatencyColor(latencyMs)),
          _buildStatRow('Jitter', '${jitterMs.toStringAsFixed(1)}ms',
              _getJitterColor(jitterMs)),
          _buildStatRow(
              'Packet Loss',
              '${(packetLoss * 100).toStringAsFixed(1)}%',
              _getPacketLossColor(packetLoss)),
          _buildStatRow('Bitrate',
              '${(bitrate / 1000).toStringAsFixed(0)} kbps', Colors.blue),
          _buildStatRow('Server', serverRegion, Colors.purple),
          _buildStatRow('Uptime', _formatUptime(uptime), Colors.green),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Color _getLatencyColor(int ms) {
    if (ms < 100) return Colors.green;
    if (ms < 250) return Colors.lightGreen;
    if (ms < 500) return Colors.orange;
    return Colors.red;
  }

  Color _getJitterColor(double ms) {
    if (ms < 10) return Colors.green;
    if (ms < 30) return Colors.lightGreen;
    if (ms < 50) return Colors.orange;
    return Colors.red;
  }

  Color _getPacketLossColor(double loss) {
    if (loss < 0.01) return Colors.green;
    if (loss < 0.05) return Colors.orange;
    return Colors.red;
  }

  String _formatUptime(Duration duration) {
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds % 60;
    if (hours > 0) return '${hours}h ${minutes}m';
    if (minutes > 0) return '${minutes}m ${seconds}s';
    return '${seconds}s';
  }
}

enum ConnectionQuality {
  excellent,
  good,
  fair,
  poor,
  disconnected,
}

/// Animated connection pulse indicator
class ConnectionPulseIndicator extends StatefulWidget {
  final bool isActive;
  final Color color;
  final double size;

  const ConnectionPulseIndicator({
    super.key,
    required this.isActive,
    this.color = Colors.green,
    this.size = 12,
  });

  @override
  State<ConnectionPulseIndicator> createState() =>
      _ConnectionPulseIndicatorState();
}

class _ConnectionPulseIndicatorState extends State<ConnectionPulseIndicator>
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

    if (widget.isActive) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(ConnectionPulseIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isActive && _controller.isAnimating) {
      _controller.stop();
    }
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
          size: Size(widget.size * 3, widget.size * 3),
          painter: _PulsePainter(
            progress: _animation.value,
            color: widget.color,
            isActive: widget.isActive,
          ),
        );
      },
    );
  }
}

class _PulsePainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool isActive;

  _PulsePainter({
    required this.progress,
    required this.color,
    required this.isActive,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 6;

    if (isActive) {
      // Outer pulse ring
      final pulseRadius = baseRadius + (baseRadius * 2 * progress);
      final pulseOpacity = 1.0 - progress;
      final pulsePaint = Paint()
        ..color = color.withValues(alpha: pulseOpacity * 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawCircle(center, pulseRadius, pulsePaint);
    }

    // Center dot
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, baseRadius, dotPaint);
  }

  @override
  bool shouldRepaint(_PulsePainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isActive != isActive;
  }
}
