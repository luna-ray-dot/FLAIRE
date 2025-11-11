import 'package:flutter/material.dart';
import '../../models/message_status.dart';

/// Widget displaying message delivery and read status
///
/// Shows:
/// - ✓ Sent (single check)
/// - ✓✓ Delivered (double check, gray)
/// - ✓✓ Read (double check, blue)
/// - 🕐 Pending (clock icon)
/// - ❌ Failed (error icon)
///
/// For group messages, shows read count: "✓✓ 5"
class MessageStatusIndicator extends StatelessWidget {
  final MessageStatus status;
  final int? readCount;
  final int? totalRecipients;
  final bool isGroupMessage;
  final VoidCallback? onTap;
  final double iconSize;
  final Color? color;

  const MessageStatusIndicator({
    super.key,
    required this.status,
    this.readCount,
    this.totalRecipients,
    this.isGroupMessage = false,
    this.onTap,
    this.iconSize = 14,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildStatusIcon(context),
          if (isGroupMessage && readCount != null && readCount! > 0) ...[
            const SizedBox(width: 2),
            Text(
              '$readCount',
              style: TextStyle(
                fontSize: 10,
                color: color ?? _getIconColor(context),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusIcon(BuildContext context) {
    switch (status) {
      case MessageStatus.pending:
        return Icon(
          Icons.schedule,
          size: iconSize,
          color: color ?? Colors.grey.shade600,
        );

      case MessageStatus.sent:
        return Icon(
          Icons.check,
          size: iconSize,
          color: color ?? Colors.grey.shade600,
        );

      case MessageStatus.delivered:
        return Icon(
          Icons.done_all,
          size: iconSize,
          color: color ?? Colors.grey.shade600,
        );

      case MessageStatus.read:
        return Icon(
          Icons.done_all,
          size: iconSize,
          color: color ?? Colors.blue.shade600,
        );

      case MessageStatus.failed:
        return Icon(
          Icons.error_outline,
          size: iconSize,
          color: color ?? Colors.red.shade600,
        );
    }
  }

  Color _getIconColor(BuildContext context) {
    switch (status) {
      case MessageStatus.pending:
      case MessageStatus.sent:
      case MessageStatus.delivered:
        return Colors.grey.shade600;
      case MessageStatus.read:
        return Colors.blue.shade600;
      case MessageStatus.failed:
        return Colors.red.shade600;
    }
  }

  /// Get tooltip text for status
  String getTooltip() {
    switch (status) {
      case MessageStatus.pending:
        return 'Sending...';
      case MessageStatus.sent:
        return 'Sent';
      case MessageStatus.delivered:
        if (isGroupMessage && readCount != null) {
          return 'Delivered to $readCount member${readCount! > 1 ? 's' : ''}';
        }
        return 'Delivered';
      case MessageStatus.read:
        if (isGroupMessage && readCount != null) {
          return 'Read by $readCount member${readCount! > 1 ? 's' : ''}';
        }
        return 'Read';
      case MessageStatus.failed:
        return 'Failed to send';
    }
  }
}

/// Compact status indicator showing just the icon
class CompactStatusIndicator extends StatelessWidget {
  final MessageStatus status;
  final double size;
  final Color? color;

  const CompactStatusIndicator({
    super.key,
    required this.status,
    this.size = 12,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return MessageStatusIndicator(
      status: status,
      iconSize: size,
      color: color,
    );
  }
}

/// Status indicator with tooltip
class TooltipStatusIndicator extends StatelessWidget {
  final MessageStatus status;
  final int? readCount;
  final int? totalRecipients;
  final bool isGroupMessage;
  final VoidCallback? onTap;

  const TooltipStatusIndicator({
    super.key,
    required this.status,
    this.readCount,
    this.totalRecipients,
    this.isGroupMessage = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final indicator = MessageStatusIndicator(
      status: status,
      readCount: readCount,
      totalRecipients: totalRecipients,
      isGroupMessage: isGroupMessage,
      onTap: onTap,
    );

    return Tooltip(
      message: indicator.getTooltip(),
      child: indicator,
    );
  }
}

/// Animated status indicator with pulse effect for pending status
class AnimatedStatusIndicator extends StatefulWidget {
  final MessageStatus status;
  final int? readCount;
  final int? totalRecipients;
  final bool isGroupMessage;
  final VoidCallback? onTap;

  const AnimatedStatusIndicator({
    super.key,
    required this.status,
    this.readCount,
    this.totalRecipients,
    this.isGroupMessage = false,
    this.onTap,
  });

  @override
  State<AnimatedStatusIndicator> createState() =>
      _AnimatedStatusIndicatorState();
}

class _AnimatedStatusIndicatorState extends State<AnimatedStatusIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    if (widget.status == MessageStatus.pending) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(AnimatedStatusIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status == MessageStatus.pending &&
        oldWidget.status != MessageStatus.pending) {
      _controller.repeat(reverse: true);
    } else if (widget.status != MessageStatus.pending &&
        oldWidget.status == MessageStatus.pending) {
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
    if (widget.status == MessageStatus.pending) {
      return FadeTransition(
        opacity: _animation,
        child: MessageStatusIndicator(
          status: widget.status,
          readCount: widget.readCount,
          totalRecipients: widget.totalRecipients,
          isGroupMessage: widget.isGroupMessage,
          onTap: widget.onTap,
        ),
      );
    }

    return MessageStatusIndicator(
      status: widget.status,
      readCount: widget.readCount,
      totalRecipients: widget.totalRecipients,
      isGroupMessage: widget.isGroupMessage,
      onTap: widget.onTap,
    );
  }
}
