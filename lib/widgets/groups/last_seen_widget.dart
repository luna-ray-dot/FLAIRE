import 'package:flutter/material.dart';
import '../../models/message_status.dart';
import '../../config/responsive_typography.dart';

/// Widget displaying user's last seen status
///
/// Shows:
/// - "Online" with green dot if user is currently online
/// - "Typing..." with green text if user is typing
/// - "Last seen: 5m ago" if user is offline
class LastSeenWidget extends StatelessWidget {
  final UserPresence? presence;
  final bool showOnlineIndicator;
  final TextStyle? textStyle;

  const LastSeenWidget({
    super.key,
    required this.presence,
    this.showOnlineIndicator = true,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    if (presence == null) {
      return const SizedBox.shrink();
    }

    // Typing state takes priority
    if (presence!.isTyping) {
      return _buildTypingIndicator(context);
    }

    // Online state
    if (presence!.isOnline) {
      return _buildOnlineIndicator(context);
    }

    // Last seen (offline)
    return _buildLastSeen(context);
  }

  Widget _buildTypingIndicator(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: _TypingAnimation(),
        ),
        const SizedBox(width: 6),
        Text(
          'Typing...',
          style: textStyle ??
              ResponsiveTypography.caption1(context).copyWith(
                color: Colors.green.shade600,
                fontStyle: FontStyle.italic,
              ),
        ),
      ],
    );
  }

  Widget _buildOnlineIndicator(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showOnlineIndicator) ...[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.green.shade500,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.green.shade500.withValues(alpha: 0.5),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
        ],
        Text(
          'Online',
          style: textStyle ??
              ResponsiveTypography.caption1(context).copyWith(
                color: Colors.green.shade600,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }

  Widget _buildLastSeen(BuildContext context) {
    return Text(
      'Last seen: ${presence!.lastSeenFormatted}',
      style: textStyle ??
          ResponsiveTypography.caption1(context).copyWith(
            color: Colors.grey.shade600,
          ),
    );
  }
}

/// Animated typing indicator (three dots)
class _TypingAnimation extends StatefulWidget {
  @override
  State<_TypingAnimation> createState() => _TypingAnimationState();
}

class _TypingAnimationState extends State<_TypingAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final delay = index * 0.2;
            final opacity = _calculateOpacity(_controller.value, delay);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Container(
                width: 4,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.green.shade600.withValues(alpha: opacity),
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }

  double _calculateOpacity(double value, double delay) {
    final adjustedValue = (value - delay) % 1.0;
    if (adjustedValue < 0.5) {
      return 0.3 + (adjustedValue * 1.4);
    } else {
      return 1.0 - ((adjustedValue - 0.5) * 1.4);
    }
  }
}

/// Compact last seen widget for group headers
class CompactLastSeenWidget extends StatelessWidget {
  final UserPresence? presence;

  const CompactLastSeenWidget({
    super.key,
    required this.presence,
  });

  @override
  Widget build(BuildContext context) {
    if (presence == null) return const SizedBox.shrink();

    if (presence!.isTyping) {
      return Text(
        'typing...',
        style: ResponsiveTypography.caption2(context).copyWith(
          color: Colors.green,
          fontStyle: FontStyle.italic,
        ),
      );
    }

    if (presence!.isOnline) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'online',
            style: ResponsiveTypography.caption2(context).copyWith(
              color: Colors.green,
            ),
          ),
        ],
      );
    }

    return Text(
      presence!.lastSeenFormatted.toLowerCase(),
      style: ResponsiveTypography.caption2(context).copyWith(
        color: Colors.grey,
      ),
    );
  }
}

/// Group members presence summary
class GroupPresenceSummary extends StatelessWidget {
  final Map<String, UserPresence> presenceMap;
  final int totalMembers;

  const GroupPresenceSummary({
    super.key,
    required this.presenceMap,
    required this.totalMembers,
  });

  @override
  Widget build(BuildContext context) {
    final onlineCount = presenceMap.values.where((p) => p.isOnline).length;

    if (onlineCount == 0) {
      return const SizedBox.shrink();
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '$onlineCount/$totalMembers online',
          style: ResponsiveTypography.caption2(context).copyWith(
            color: Colors.green.shade600,
          ),
        ),
      ],
    );
  }
}
