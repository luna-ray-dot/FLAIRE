import 'package:flutter/material.dart';
import '../../models/enhanced_battle.dart';

/// A widget that shows the connection status of a battle participant
/// Displays colored dot with icon indicating online/offline/slow/reconnecting state
class ConnectionIndicator extends StatelessWidget {
  const ConnectionIndicator({
    super.key,
    required this.status,
    this.size = 12.0,
    this.showIcon = false,
  });

  final ConnectionStatus status;
  final double size;
  final bool showIcon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: status.color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: status.color.withValues(alpha: 0.4),
            spreadRadius: 1,
            blurRadius: 3,
          ),
        ],
      ),
      child: showIcon
          ? Icon(
              status.icon,
              size: size * 0.6,
              color: Colors.white,
            )
          : null,
    );
  }
}

/// A more detailed connection indicator with status text
class DetailedConnectionIndicator extends StatelessWidget {
  const DetailedConnectionIndicator({
    super.key,
    required this.status,
    required this.username,
    this.lastSeen,
    this.compact = false,
  });

  final ConnectionStatus status;
  final String username;
  final DateTime? lastSeen;
  final bool compact;

  String _getStatusText() {
    if (status == ConnectionStatus.offline && lastSeen != null) {
      final diff = DateTime.now().difference(lastSeen!);
      if (diff.inSeconds < 60) {
        return 'Last seen ${diff.inSeconds}s ago';
      } else if (diff.inMinutes < 60) {
        return 'Last seen ${diff.inMinutes}m ago';
      }
    }
    return status.displayName;
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConnectionIndicator(status: status),
          const SizedBox(width: 4),
          Text(
            username,
            style: TextStyle(
              fontSize: 12,
              color: status == ConnectionStatus.offline
                  ? Colors.grey
                  : Colors.black87,
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: status.color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status.icon,
            size: 16,
            color: status.color,
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                username,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                _getStatusText(),
                style: TextStyle(
                  fontSize: 12,
                  color: status.color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pulsing connection indicator for reconnecting status
class PulsingConnectionIndicator extends StatefulWidget {
  const PulsingConnectionIndicator({
    super.key,
    required this.status,
    this.size = 12.0,
  });

  final ConnectionStatus status;
  final double size;

  @override
  State<PulsingConnectionIndicator> createState() =>
      _PulsingConnectionIndicatorState();
}

class _PulsingConnectionIndicatorState extends State<PulsingConnectionIndicator>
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

    _animation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (widget.status == ConnectionStatus.reconnecting) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(PulsingConnectionIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status == ConnectionStatus.reconnecting) {
      _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.value = 1.0;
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
        return Opacity(
          opacity: _animation.value,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: widget.status.color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color:
                      widget.status.color.withValues(alpha: 0.6 * _animation.value),
                  spreadRadius: 2 * _animation.value,
                  blurRadius: 4 * _animation.value,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
