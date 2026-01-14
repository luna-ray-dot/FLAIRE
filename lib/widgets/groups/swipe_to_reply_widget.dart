import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// WhatsApp-style swipe to reply gesture widget
/// Wraps a message bubble and enables swiping right to trigger reply
class SwipeToReplyWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback onSwipeToReply;
  final bool enabled;
  final double threshold;
  final Color iconColor;

  const SwipeToReplyWrapper({
    super.key,
    required this.child,
    required this.onSwipeToReply,
    this.enabled = true,
    this.threshold = 60.0,
    this.iconColor = Colors.white,
  });

  @override
  State<SwipeToReplyWrapper> createState() => _SwipeToReplyWrapperState();
}

class _SwipeToReplyWrapperState extends State<SwipeToReplyWrapper>
    with SingleTickerProviderStateMixin {
  double _dragExtent = 0.0;
  late AnimationController _resetController;
  late Animation<double> _resetAnimation;
  bool _hasTriggered = false;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _resetAnimation = Tween<double>(begin: 0.0, end: 0.0).animate(
      CurvedAnimation(parent: _resetController, curve: Curves.easeOut),
    );
    _resetController.addListener(() {
      setState(() {
        _dragExtent = _resetAnimation.value;
      });
    });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _handleDragStart(DragStartDetails details) {
    if (!widget.enabled) return;
    _hasTriggered = false;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!widget.enabled) return;

    setState(() {
      // Only allow right swipe (positive delta)
      _dragExtent =
          (_dragExtent + details.delta.dx).clamp(0.0, widget.threshold * 1.5);
    });

    // Trigger reply when threshold is crossed
    if (_dragExtent >= widget.threshold && !_hasTriggered) {
      _hasTriggered = true;
      HapticFeedback.mediumImpact();
    }
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!widget.enabled) return;

    if (_hasTriggered) {
      widget.onSwipeToReply();
    }

    // Animate back to original position
    _resetAnimation = Tween<double>(
      begin: _dragExtent,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _resetController,
      curve: Curves.easeOut,
    ));
    _resetController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    final progress = (_dragExtent / widget.threshold).clamp(0.0, 1.0);

    return GestureDetector(
      onHorizontalDragStart: _handleDragStart,
      onHorizontalDragUpdate: _handleDragUpdate,
      onHorizontalDragEnd: _handleDragEnd,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          // Reply icon that appears behind the message
          Positioned(
            left: 16,
            child: AnimatedOpacity(
              opacity: progress,
              duration: const Duration(milliseconds: 50),
              child: Transform.scale(
                scale: 0.5 + (progress * 0.5),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: widget.iconColor.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.reply,
                    color: widget.iconColor,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          // The message bubble that slides
          Transform.translate(
            offset: Offset(_dragExtent, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

/// Alternative: Swipe indicator that appears on the side
class SwipeReplyIndicator extends StatelessWidget {
  final double progress; // 0.0 to 1.0
  final Color color;

  const SwipeReplyIndicator({
    super.key,
    required this.progress,
    this.color = Colors.blue,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 50),
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withValues(alpha: progress * 0.3),
        shape: BoxShape.circle,
        border: Border.all(
          color: color.withValues(alpha: progress),
          width: 2,
        ),
      ),
      child: Transform.rotate(
        angle: -progress * 0.5, // Slight rotation for visual feedback
        child: Icon(
          Icons.reply,
          color: color.withValues(alpha: progress),
          size: 18,
        ),
      ),
    );
  }
}

/// Double-tap to react widget
/// Quick way to like/heart a message
class DoubleTapToReact extends StatefulWidget {
  final Widget child;
  final VoidCallback onDoubleTap;
  final String emoji;
  final bool enabled;

  const DoubleTapToReact({
    super.key,
    required this.child,
    required this.onDoubleTap,
    this.emoji = '❤️',
    this.enabled = true,
  });

  @override
  State<DoubleTapToReact> createState() => _DoubleTapToReactState();
}

class _DoubleTapToReactState extends State<DoubleTapToReact>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  bool _showEmoji = false;
  Offset? _tapPosition;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.5),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.5, end: 1.0),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.2),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.2, end: 1.0),
        weight: 30,
      ),
    ]).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: ConstantTween(1.0),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0),
        weight: 20,
      ),
    ]).animate(_controller);

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() => _showEmoji = false);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    if (!widget.enabled) return;

    HapticFeedback.mediumImpact();
    widget.onDoubleTap();

    setState(() => _showEmoji = true);
    _controller.forward(from: 0.0);
  }

  void _handleDoubleTapDown(TapDownDetails details) {
    _tapPosition = details.localPosition;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: _handleDoubleTapDown,
      onDoubleTap: _handleDoubleTap,
      child: Stack(
        children: [
          widget.child,
          if (_showEmoji && _tapPosition != null)
            Positioned(
              left: _tapPosition!.dx - 24,
              top: _tapPosition!.dy - 24,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Opacity(
                    opacity: _opacityAnimation.value,
                    child: Transform.scale(
                      scale: _scaleAnimation.value,
                      child: Text(
                        widget.emoji,
                        style: const TextStyle(fontSize: 48),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Combined swipe + double tap gesture wrapper
class MessageGestureWrapper extends StatelessWidget {
  final Widget child;
  final VoidCallback? onSwipeToReply;
  final VoidCallback? onDoubleTapReact;
  final String reactEmoji;
  final bool swipeEnabled;
  final bool doubleTapEnabled;

  const MessageGestureWrapper({
    super.key,
    required this.child,
    this.onSwipeToReply,
    this.onDoubleTapReact,
    this.reactEmoji = '❤️',
    this.swipeEnabled = true,
    this.doubleTapEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    Widget result = child;

    // Wrap with double tap if enabled
    if (doubleTapEnabled && onDoubleTapReact != null) {
      result = DoubleTapToReact(
        onDoubleTap: onDoubleTapReact!,
        emoji: reactEmoji,
        enabled: doubleTapEnabled,
        child: result,
      );
    }

    // Wrap with swipe if enabled
    if (swipeEnabled && onSwipeToReply != null) {
      result = SwipeToReplyWrapper(
        onSwipeToReply: onSwipeToReply!,
        enabled: swipeEnabled,
        child: result,
      );
    }

    return result;
  }
}
