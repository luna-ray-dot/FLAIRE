import 'package:flutter/material.dart';
import '../../models/groups/group_message.dart';

/// Read Receipt Indicator Widget - WhatsApp Parity Feature
///
/// Displays message delivery status with animated check marks:
/// - Single gray check: Sent to server
/// - Double gray check: Delivered to recipient
/// - Double blue check: Read by recipient
///
/// Features:
/// - Smooth color transitions
/// - Animated appearance
/// - Tap to see who read (for groups)
class ReadReceiptIndicator extends StatefulWidget {
  final MessageDeliveryStatus status;
  final int readCount;
  final int deliveredCount;
  final int totalRecipients;
  final VoidCallback? onTap;
  final double size;
  final bool showReadCount;

  const ReadReceiptIndicator({
    super.key,
    required this.status,
    this.readCount = 0,
    this.deliveredCount = 0,
    this.totalRecipients = 1,
    this.onTap,
    this.size = 14,
    this.showReadCount = false,
  });

  @override
  State<ReadReceiptIndicator> createState() => _ReadReceiptIndicatorState();
}

class _ReadReceiptIndicatorState extends State<ReadReceiptIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _controller.forward();
  }

  @override
  void didUpdateWidget(ReadReceiptIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _controller.reset();
      _controller.forward();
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
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _opacityAnimation.value,
              child: _buildIndicator(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildIndicator() {
    switch (widget.status) {
      case MessageDeliveryStatus.sending:
        return _buildSendingIndicator();
      case MessageDeliveryStatus.sent:
        return _buildSentIndicator();
      case MessageDeliveryStatus.delivered:
        return _buildDeliveredIndicator();
      case MessageDeliveryStatus.read:
        return _buildReadIndicator();
      case MessageDeliveryStatus.failed:
        return _buildFailedIndicator();
    }
  }

  /// Sending: Clock/spinner icon
  Widget _buildSendingIndicator() {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: CircularProgressIndicator(
        strokeWidth: 1.5,
        valueColor: AlwaysStoppedAnimation<Color>(
          Colors.white.withValues(alpha: 0.5),
        ),
      ),
    );
  }

  /// Sent: Single gray check
  Widget _buildSentIndicator() {
    return Icon(
      Icons.check,
      size: widget.size,
      color: Colors.white.withValues(alpha: 0.6),
    );
  }

  /// Delivered: Double gray check
  Widget _buildDeliveredIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showReadCount && widget.totalRecipients > 1)
          _buildCountBadge(widget.deliveredCount),
        SizedBox(
          width: widget.size * 1.3,
          height: widget.size,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                child: Icon(
                  Icons.check,
                  size: widget.size,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),
              Positioned(
                left: widget.size * 0.4,
                child: Icon(
                  Icons.check,
                  size: widget.size,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Read: Double blue check (WhatsApp's signature feature)
  Widget _buildReadIndicator() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showReadCount && widget.totalRecipients > 1)
          _buildCountBadge(widget.readCount),
        SizedBox(
          width: widget.size * 1.3,
          height: widget.size,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                child: Icon(
                  Icons.check,
                  size: widget.size,
                  color: const Color(0xFF34B7F1), // WhatsApp blue
                ),
              ),
              Positioned(
                left: widget.size * 0.4,
                child: Icon(
                  Icons.check,
                  size: widget.size,
                  color: const Color(0xFF34B7F1), // WhatsApp blue
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Failed: Red error icon
  Widget _buildFailedIndicator() {
    return Icon(
      Icons.error_outline,
      size: widget.size,
      color: Colors.red.shade400,
    );
  }

  /// Badge showing read/delivered count for group chats
  Widget _buildCountBadge(int count) {
    return Container(
      margin: EdgeInsets.only(right: widget.size * 0.2),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$count/${widget.totalRecipients}',
        style: TextStyle(
          fontSize: widget.size * 0.6,
          color: Colors.white.withValues(alpha: 0.7),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Alternative Custom Painter implementation for precise checkmarks
class ReadReceiptPainter extends CustomPainter {
  final MessageDeliveryStatus status;
  final Color sentColor;
  final Color deliveredColor;
  final Color readColor;
  final Color failedColor;
  final double strokeWidth;

  ReadReceiptPainter({
    required this.status,
    this.sentColor = const Color(0x99FFFFFF),
    this.deliveredColor = const Color(0x99FFFFFF),
    this.readColor = const Color(0xFF34B7F1),
    this.failedColor = const Color(0xFFFF5252),
    this.strokeWidth = 2.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    switch (status) {
      case MessageDeliveryStatus.sending:
        // Draw clock icon or nothing (handled by parent widget)
        break;
      case MessageDeliveryStatus.sent:
        paint.color = sentColor;
        _drawSingleCheck(canvas, size, paint);
        break;
      case MessageDeliveryStatus.delivered:
        paint.color = deliveredColor;
        _drawDoubleCheck(canvas, size, paint);
        break;
      case MessageDeliveryStatus.read:
        paint.color = readColor;
        _drawDoubleCheck(canvas, size, paint);
        break;
      case MessageDeliveryStatus.failed:
        paint.color = failedColor;
        _drawErrorIcon(canvas, size, paint);
        break;
    }
  }

  void _drawSingleCheck(Canvas canvas, Size size, Paint paint) {
    final path = Path();
    // Check mark path (✓)
    path.moveTo(size.width * 0.1, size.height * 0.5);
    path.lineTo(size.width * 0.35, size.height * 0.75);
    path.lineTo(size.width * 0.9, size.height * 0.2);
    canvas.drawPath(path, paint);
  }

  void _drawDoubleCheck(Canvas canvas, Size size, Paint paint) {
    // First check
    final path1 = Path();
    path1.moveTo(size.width * 0.05, size.height * 0.5);
    path1.lineTo(size.width * 0.25, size.height * 0.75);
    path1.lineTo(size.width * 0.65, size.height * 0.2);
    canvas.drawPath(path1, paint);

    // Second check (offset to the right)
    final path2 = Path();
    path2.moveTo(size.width * 0.35, size.height * 0.5);
    path2.lineTo(size.width * 0.55, size.height * 0.75);
    path2.lineTo(size.width * 0.95, size.height * 0.2);
    canvas.drawPath(path2, paint);
  }

  void _drawErrorIcon(Canvas canvas, Size size, Paint paint) {
    // Circle
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.4;
    canvas.drawCircle(center, radius, paint);

    // Exclamation mark
    paint.style = PaintingStyle.fill;

    // Vertical line of !
    final linePath = Path();
    linePath.addRRect(RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - radius * 0.2),
        width: strokeWidth * 1.5,
        height: radius,
      ),
      Radius.circular(strokeWidth),
    ));
    canvas.drawPath(linePath, paint);

    // Dot of !
    canvas.drawCircle(
      Offset(center.dx, center.dy + radius * 0.5),
      strokeWidth,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant ReadReceiptPainter oldDelegate) {
    return oldDelegate.status != status || oldDelegate.readColor != readColor;
  }
}

/// Custom widget using the painter for more precise rendering
class CustomReadReceiptIndicator extends StatelessWidget {
  final MessageDeliveryStatus status;
  final double size;

  const CustomReadReceiptIndicator({
    super.key,
    required this.status,
    this.size = 18,
  });

  @override
  Widget build(BuildContext context) {
    if (status == MessageDeliveryStatus.sending) {
      return SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(
          strokeWidth: 1.5,
          valueColor: AlwaysStoppedAnimation<Color>(
            Colors.white.withValues(alpha: 0.5),
          ),
        ),
      );
    }

    return CustomPaint(
      size: Size(
        status == MessageDeliveryStatus.sent ? size : size * 1.4,
        size,
      ),
      painter: ReadReceiptPainter(status: status),
    );
  }
}
