import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Swipeable Flashcard Wrapper - Modern Gesture-Based Navigation
///
/// Implements intuitive gestures inspired by Tinder, Instagram Stories, Anki:
/// - TAP: Flip between FRONT (concept) and BACK (question) - NEVER advances
/// - SWIPE LEFT: Next card (ONLY if answered correctly)
/// - SWIPE RIGHT: Previous card (max 3 back)
/// - LONG PRESS: Show detailed explanation modal
///
/// Auto-navigation: After correct answer, waits 1.5s then auto-advances
class SwipeableFlashcardWrapper extends StatefulWidget {
  const SwipeableFlashcardWrapper({
    super.key,
    required this.child,
    required this.canSwipeLeft,
    required this.canSwipeRight,
    required this.onSwipeLeft,
    required this.onSwipeRight,
    required this.onTap,
    required this.onLongPress,
    this.isFirstCard = false,
    this.isLastCard = false,
    this.isDuringAnimation = false,
  });

  final Widget child;
  final bool canSwipeLeft; // Enabled only if answered correctly
  final bool canSwipeRight; // Disabled on first card
  final VoidCallback onSwipeLeft;
  final VoidCallback onSwipeRight;
  final VoidCallback onTap; // Only flips card, never advances
  final VoidCallback onLongPress;
  final bool isFirstCard;
  final bool isLastCard;
  final bool isDuringAnimation;

  @override
  State<SwipeableFlashcardWrapper> createState() =>
      _SwipeableFlashcardWrapperState();
}

class _SwipeableFlashcardWrapperState extends State<SwipeableFlashcardWrapper>
    with SingleTickerProviderStateMixin {
  // Swipe tracking
  double _dragStartX = 0.0;
  double _dragDeltaX = 0.0;
  bool _isDragging = false;

  // Swipe animation
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  // Swipe threshold (30% of screen width)
  static const double _swipeThreshold = 0.30;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  void _handleDragStart(DragStartDetails details) {
    if (widget.isDuringAnimation) return;

    setState(() {
      _dragStartX = details.globalPosition.dx;
      _dragDeltaX = 0.0;
      _isDragging = true;
    });
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (widget.isDuringAnimation || !_isDragging) return;

    setState(() {
      _dragDeltaX = details.globalPosition.dx - _dragStartX;

      // Prevent swipe left if not allowed (wrong answer or unanswered)
      if (_dragDeltaX < 0 && !widget.canSwipeLeft) {
        _dragDeltaX = _dragDeltaX * 0.1; // Resistance effect
      }

      // Prevent swipe right if on first card
      if (_dragDeltaX > 0 && !widget.canSwipeRight) {
        _dragDeltaX = _dragDeltaX * 0.1; // Resistance effect
      }
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    if (widget.isDuringAnimation || !_isDragging) return;

    final screenWidth = MediaQuery.of(context).size.width;
    final swipeDistance = _dragDeltaX.abs();
    final swipeVelocity = details.primaryVelocity ?? 0.0;

    // Calculate if swipe threshold is met
    final isSwipeDistanceMet = swipeDistance > (screenWidth * _swipeThreshold);
    final isSwipeVelocityMet = swipeVelocity.abs() > 500;

    setState(() {
      _isDragging = false;
    });

    // Determine swipe direction
    if (_dragDeltaX < 0 && (isSwipeDistanceMet || isSwipeVelocityMet)) {
      // Swipe LEFT - Next card
      if (widget.canSwipeLeft) {
        _animateSwipeLeft();
      } else {
        _animateBounceBack();
        _showLockedFeedback('Answer correctly to continue');
      }
    } else if (_dragDeltaX > 0 && (isSwipeDistanceMet || isSwipeVelocityMet)) {
      // Swipe RIGHT - Previous card
      if (widget.canSwipeRight) {
        _animateSwipeRight();
      } else {
        _animateBounceBack();
        _showLockedFeedback('This is the first card');
      }
    } else {
      // Not enough distance or velocity - bounce back
      _animateBounceBack();
    }
  }

  void _animateSwipeLeft() {
    HapticFeedback.mediumImpact();

    setState(() {
      _slideAnimation = Tween<Offset>(
        begin: Offset(_dragDeltaX / MediaQuery.of(context).size.width, 0.0),
        end: const Offset(-1.5, 0.0),
      ).animate(CurvedAnimation(
        parent: _slideController,
        curve: Curves.easeOutCubic,
      ));
    });

    _slideController.forward(from: 0.0).then((_) {
      widget.onSwipeLeft();
      _slideController.reset();
      setState(() {
        _dragDeltaX = 0.0;
      });
    });
  }

  void _animateSwipeRight() {
    HapticFeedback.lightImpact();

    setState(() {
      _slideAnimation = Tween<Offset>(
        begin: Offset(_dragDeltaX / MediaQuery.of(context).size.width, 0.0),
        end: const Offset(1.5, 0.0),
      ).animate(CurvedAnimation(
        parent: _slideController,
        curve: Curves.easeOutCubic,
      ));
    });

    _slideController.forward(from: 0.0).then((_) {
      widget.onSwipeRight();
      _slideController.reset();
      setState(() {
        _dragDeltaX = 0.0;
      });
    });
  }

  void _animateBounceBack() {
    HapticFeedback.lightImpact();

    setState(() {
      _slideAnimation = Tween<Offset>(
        begin: Offset(_dragDeltaX / MediaQuery.of(context).size.width, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: _slideController,
        curve: Curves.elasticOut,
      ));
    });

    _slideController.forward(from: 0.0).then((_) {
      _slideController.reset();
      setState(() {
        _dragDeltaX = 0.0;
      });
    });
  }

  void _showLockedFeedback(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.lock, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        duration: const Duration(milliseconds: 1500),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.red.shade600,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _handleTap() {
    if (widget.isDuringAnimation) return;

    HapticFeedback.lightImpact();
    widget.onTap();
  }

  void _handleLongPress() {
    if (widget.isDuringAnimation) return;

    HapticFeedback.mediumImpact();
    widget.onLongPress();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      onLongPress: _handleLongPress,
      onHorizontalDragStart: _handleDragStart,
      onHorizontalDragUpdate: _handleDragUpdate,
      onHorizontalDragEnd: _handleDragEnd,
      child: Stack(
        children: [
          // Main flashcard with drag offset
          Transform.translate(
            offset: _isDragging
                ? Offset(_dragDeltaX, 0.0)
                : (_slideController.isAnimating
                    ? Offset(
                        _slideAnimation.value.dx * screenWidth,
                        _slideAnimation.value.dy,
                      )
                    : Offset.zero),
            child: Opacity(
              opacity: _isDragging
                  ? (1.0 - (_dragDeltaX.abs() / screenWidth) * 0.3)
                      .clamp(0.5, 1.0)
                  : 1.0,
              child: widget.child,
            ),
          ),

          // Swipe direction indicators
          if (_isDragging && _dragDeltaX.abs() > 50)
            Positioned.fill(
              child: _buildSwipeIndicator(),
            ),

          // Lock icon when swipe is disabled
          if (_isDragging && _dragDeltaX < -50 && !widget.canSwipeLeft)
            Positioned(
              right: 40,
              top: 0,
              bottom: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(color: Colors.red, width: 2),
                  ),
                  child: const Icon(
                    Icons.lock,
                    color: Colors.red,
                    size: 40,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSwipeIndicator() {
    final isSwipingLeft = _dragDeltaX < 0;
    final opacity = (_dragDeltaX.abs() / 150).clamp(0.0, 1.0);

    return Positioned(
      left: isSwipingLeft ? null : 40,
      right: isSwipingLeft ? 40 : null,
      top: 0,
      bottom: 0,
      child: Center(
        child: Opacity(
          opacity: opacity,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSwipingLeft
                  ? Colors.green.withValues(alpha: 0.2)
                  : Colors.blue.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(50),
              border: Border.all(
                color: isSwipingLeft ? Colors.green : Colors.blue,
                width: 2,
              ),
            ),
            child: Icon(
              isSwipingLeft ? Icons.arrow_forward : Icons.arrow_back,
              color: isSwipingLeft ? Colors.green : Colors.blue,
              size: 40,
            ),
          ),
        ),
      ),
    );
  }
}
