import 'package:flutter/material.dart';

/// Button for sending emoji reactions during battle
/// Supports quick reactions: 🎉 (celebrate), 😢 (oops), 💪 (motivated), 🔥 (on fire)
class ReactionButton extends StatefulWidget {
  const ReactionButton({
    super.key,
    required this.emoji,
    required this.label,
    required this.onPressed,
    this.size = 48.0,
  });

  final String emoji;
  final String label;
  final VoidCallback onPressed;
  final double size;

  @override
  State<ReactionButton> createState() => _ReactionButtonState();
}

class _ReactionButtonState extends State<ReactionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    setState(() => _isPressed = true);
    _controller.forward().then((_) {
      _controller.reverse();
      widget.onPressed();
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          setState(() => _isPressed = false);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: _isPressed
                    ? Colors.blue.withValues(alpha: 0.2)
                    : Colors.white.withValues(alpha: 0.9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    spreadRadius: 1,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  widget.emoji,
                  style: TextStyle(fontSize: widget.size * 0.5),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Row of quick reaction buttons
class ReactionButtonRow extends StatelessWidget {
  const ReactionButtonRow({
    super.key,
    required this.onReaction,
  });

  final void Function(String emoji) onReaction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ReactionButton(
            emoji: '🎉',
            label: 'Celebrate',
            onPressed: () => onReaction('🎉'),
            size: 44,
          ),
          const SizedBox(width: 12),
          ReactionButton(
            emoji: '😢',
            label: 'Oops',
            onPressed: () => onReaction('😢'),
            size: 44,
          ),
          const SizedBox(width: 12),
          ReactionButton(
            emoji: '💪',
            label: 'Motivated',
            onPressed: () => onReaction('💪'),
            size: 44,
          ),
          const SizedBox(width: 12),
          ReactionButton(
            emoji: '🔥',
            label: 'On Fire',
            onPressed: () => onReaction('🔥'),
            size: 44,
          ),
        ],
      ),
    );
  }
}

/// Floating reaction animation above player avatar
class FloatingReactionAnimation extends StatefulWidget {
  const FloatingReactionAnimation({
    super.key,
    required this.emoji,
  });

  final String emoji;

  @override
  State<FloatingReactionAnimation> createState() =>
      _FloatingReactionAnimationState();
}

class _FloatingReactionAnimationState extends State<FloatingReactionAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );

    _slideAnimation = Tween<double>(begin: 0, end: -50).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOut),
      ),
    );

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1.0, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.5).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.3, curve: Curves.elasticOut),
      ),
    );

    _controller.forward();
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
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _fadeAnimation.value,
              child: Text(
                widget.emoji,
                style: const TextStyle(fontSize: 32),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Shows player reaction with floating animation
class PlayerReactionDisplay extends StatelessWidget {
  const PlayerReactionDisplay({
    super.key,
    required this.reaction,
    required this.timestamp,
  });

  final String reaction;
  final DateTime timestamp;

  @override
  Widget build(BuildContext context) {
    // Only show if reaction is recent (within 3 seconds)
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds >= 3) {
      return const SizedBox.shrink();
    }

    return Positioned(
      top: -10,
      right: -10,
      child: FloatingReactionAnimation(emoji: reaction),
    );
  }
}
