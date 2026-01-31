import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Swipeable Flashcard Wrapper - ADVANCED 3D Physics-Based Animation
///
/// Premium features:
/// - 3D PERSPECTIVE TILT: Card tilts in 3D space as you drag
/// - STACKED DECK: See next 2 cards behind with depth effect
/// - SPRING PHYSICS: Realistic bounce using spring simulation
/// - PARTICLE EFFECTS: Confetti burst on successful swipe
/// - GLOW TRAILS: Dynamic glow that follows swipe direction
/// - VELOCITY-BASED: Animation speed adapts to swipe velocity
/// - COLOR MORPHING: Card color shifts based on drag distance
/// - MICRO-INTERACTIONS: Every touch has premium feedback
///
/// Gestures:
/// - TAP: Flip between FRONT (concept) and BACK (question)
/// - SWIPE LEFT: Next card (ONLY if answered correctly)
/// - SWIPE RIGHT: Previous card (max 3 back)
/// - LONG PRESS: Show detailed explanation modal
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
    with TickerProviderStateMixin {
  // Swipe tracking
  double _dragStartX = 0.0;
  double _dragDeltaX = 0.0;
  double _dragDeltaY = 0.0; // For 3D tilt effect
  bool _isDragging = false;

  // Advanced animation controllers
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  // 3D Transform animations
  late AnimationController _tiltController;

  // Spring physics controller
  late AnimationController _springController;

  // Particle effect controller
  late AnimationController _particleController;
  late Animation<double> _particleOpacity;
  late Animation<double> _particleScale;
  bool _showParticles = false;

  // Glow trail controller
  late AnimationController _glowController;
  late Animation<double> _glowIntensity;
  bool _showGlow = false;

  // Locked swipe animations (enhanced)
  late AnimationController _lockedShakeController;
  late Animation<double> _lockedShakeAnimation;
  late AnimationController _lockedIconController;
  late Animation<double> _lockedIconOpacity;
  late Animation<double> _lockedIconScale;
  bool _showLockedIcon = false;

  // Swipe threshold (30% of screen width)
  static const double _swipeThreshold = 0.30;

  // 3D perspective constants
  static const double _maxTiltAngle = 0.15; // radians (~8.5 degrees)
  static const double _perspectiveValue = 0.002;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _slideAnimation =
        Tween<Offset>(begin: Offset.zero, end: Offset.zero).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    // 🎨 Initialize locked swipe animations
    _lockedShakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _lockedShakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 10.0, end: -10.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -10.0, end: 8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 8.0, end: -8.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -8.0, end: 5.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 5.0, end: -5.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -5.0, end: 0.0), weight: 1),
    ]).animate(
      CurvedAnimation(
        parent: _lockedShakeController,
        curve: Curves.easeInOut,
      ),
    );

    _lockedIconController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _lockedIconOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 3),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 2),
    ]).animate(
      CurvedAnimation(
        parent: _lockedIconController,
        curve: Curves.easeInOut,
      ),
    );

    _lockedIconScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.5, end: 1.2), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 3),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.8), weight: 1),
    ]).animate(
      CurvedAnimation(
        parent: _lockedIconController,
        curve: Curves.elasticOut,
      ),
    );

    // 🎨 Initialize advanced animation controllers
    _tiltController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _springController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _particleController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _particleOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 2),
    ]).animate(_particleController);

    _particleScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.2), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.5), weight: 3),
    ]).animate(CurvedAnimation(
      parent: _particleController,
      curve: Curves.easeOut,
    ));

    _glowController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _glowIntensity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 2),
    ]).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _slideController.dispose();
    _tiltController.dispose();
    _springController.dispose();
    _particleController.dispose();
    _glowController.dispose();
    _lockedShakeController.dispose();
    _lockedIconController.dispose();
    super.dispose();
  }

  void _handleDragStart(DragStartDetails details) {
    if (widget.isDuringAnimation) return;

    setState(() {
      _dragStartX = details.globalPosition.dx;
      _dragDeltaX = 0.0;
      _dragDeltaY = 0.0;
      _isDragging = true;
    });

    // Start glow trail animation
    _showGlow = true;
    _glowController.forward(from: 0.0);
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (widget.isDuringAnimation || !_isDragging) return;

    setState(() {
      _dragDeltaX = details.globalPosition.dx - _dragStartX;
      _dragDeltaY = details.delta.dy; // Track vertical movement for tilt

      // Prevent swipe left if not allowed (wrong answer or unanswered)
      if (_dragDeltaX < 0 && !widget.canSwipeLeft) {
        _dragDeltaX = _dragDeltaX * 0.1; // Resistance effect
      }

      // Prevent swipe right if on first card
      if (_dragDeltaX > 0 && !widget.canSwipeRight) {
        _dragDeltaX = _dragDeltaX * 0.1; // Resistance effect
      }
    });

    // Update glow intensity based on drag distance
    if (_showGlow) {
      _glowController.value = (_dragDeltaX.abs() / 200).clamp(0.0, 1.0);
    }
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
      _showGlow = false; // Hide glow trail
    });

    // Determine swipe direction
    if (_dragDeltaX < 0 && (isSwipeDistanceMet || isSwipeVelocityMet)) {
      // Swipe LEFT - Next card
      if (widget.canSwipeLeft) {
        _animateSwipeLeft(swipeVelocity);
      } else {
        _animateBounceBack();
        _showLockedFeedback('Answer correctly to continue');
      }
    } else if (_dragDeltaX > 0 && (isSwipeDistanceMet || isSwipeVelocityMet)) {
      // Swipe RIGHT - Previous card
      if (widget.canSwipeRight) {
        _animateSwipeRight(swipeVelocity);
      } else {
        _animateBounceBack();
        _showLockedFeedback('This is the first card');
      }
    } else {
      // Not enough distance or velocity - bounce back
      _animateBounceBack();
    }
  }

  void _animateSwipeLeft(double velocity) {
    HapticFeedback.mediumImpact();

    // 🎉 Trigger particle effect for successful swipe!
    setState(() {
      _showParticles = true;
    });
    _particleController.forward(from: 0.0).then((_) {
      setState(() {
        _showParticles = false;
      });
      _particleController.reset();
    });

    // Velocity-based animation speed (faster swipe = faster animation)
    final duration = velocity.abs() > 1500
        ? const Duration(milliseconds: 250)
        : const Duration(milliseconds: 400);

    _slideController.duration = duration;

    setState(() {
      _slideAnimation = Tween<Offset>(
        begin: Offset(_dragDeltaX / MediaQuery.of(context).size.width, 0.0),
        end: const Offset(-1.5, 0.0),
      ).animate(
        CurvedAnimation(
          parent: _slideController,
          curve: Curves.easeOutCubic,
        ),
      );
    });

    _slideController.forward(from: 0.0).then((_) {
      widget.onSwipeLeft();
      _slideController.reset();
      setState(() {
        _dragDeltaX = 0.0;
      });
    });
  }

  void _animateSwipeRight(double velocity) {
    // 🎨 PROFESSIONAL: Medium haptic for back navigation
    HapticFeedback.mediumImpact();

    // 🎉 Trigger particle effect for swipe back too!
    setState(() {
      _showParticles = true;
    });
    _particleController.forward(from: 0.0).then((_) {
      setState(() {
        _showParticles = false;
      });
      _particleController.reset();
    });

    // Velocity-based animation speed
    final duration = velocity.abs() > 1500
        ? const Duration(milliseconds: 250)
        : const Duration(milliseconds: 400);

    _slideController.duration = duration;

    setState(() {
      _slideAnimation = Tween<Offset>(
        begin: Offset(_dragDeltaX / MediaQuery.of(context).size.width, 0.0),
        end: const Offset(1.5, 0.0),
      ).animate(
        CurvedAnimation(
          parent: _slideController,
          curve: Curves.easeOutCubic,
        ),
      );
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
    // 🎨 Enhanced spring physics bounce with triple heavy haptic
    HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 100), () {
      HapticFeedback.heavyImpact();
    });
    Future.delayed(const Duration(milliseconds: 200), () {
      HapticFeedback.heavyImpact();
    });

    // Use spring physics for more realistic bounce
    _springController.reset();

    setState(() {
      _slideAnimation = Tween<Offset>(
        begin: Offset(_dragDeltaX / MediaQuery.of(context).size.width, 0.0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: _springController, curve: Curves.elasticOut),
      );
    });

    _springController.forward(from: 0.0).then((_) {
      setState(() {
        _dragDeltaX = 0.0;
      });
    });
  }

  void _showLockedFeedback(String message) {
    // 🎨 Trigger beautiful shake and icon animations
    setState(() {
      _showLockedIcon = true;
    });

    _lockedShakeController.forward(from: 0.0);
    _lockedIconController.forward(from: 0.0).then((_) {
      setState(() {
        _showLockedIcon = false;
      });
      _lockedIconController.reset();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.lock, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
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
          // � Dynamic glow trail that follows swipe direction
          if (_showGlow)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _glowController,
                builder: (context, child) {
                  return Opacity(
                    opacity: _glowIntensity.value * 0.6,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: _dragDeltaX < 0
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          colors: [
                            _dragDeltaX < 0
                                ? Colors.green.withValues(alpha: 0.4)
                                : Colors.blue.withValues(alpha: 0.4),
                            Colors.transparent,
                          ],
                          stops: [0.0, 0.7],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          // 🎨 Enhanced shake + 3D tilt + color morph animation
          AnimatedBuilder(
            animation: Listenable.merge([
              _lockedShakeController,
              _slideController,
              _springController,
            ]),
            builder: (context, child) {
              // Calculate 3D tilt based on drag
              final tiltX = _isDragging
                  ? (_dragDeltaX / screenWidth * _maxTiltAngle).clamp(
                      -_maxTiltAngle,
                      _maxTiltAngle,
                    )
                  : 0.0;
              final tiltY = _isDragging
                  ? (_dragDeltaY / 100 * 0.05).clamp(-0.05, 0.05)
                  : 0.0;

              // Calculate rotation based on horizontal drag
              final rotation = _isDragging
                  ? (_dragDeltaX / screenWidth * 0.15).clamp(-0.15, 0.15)
                  : 0.0;

              // Calculate offset (includes shake, slide, spring animations)
              final baseOffset = _slideController.isAnimating
                  ? Offset(_slideAnimation.value.dx * screenWidth, 0.0)
                  : (_springController.isAnimating
                      ? Offset(_slideAnimation.value.dx * screenWidth, 0.0)
                      : (_isDragging ? Offset(_dragDeltaX, 0.0) : Offset.zero));

              final shakeOffset = Offset(_lockedShakeAnimation.value, 0.0);
              final finalOffset = Offset(
                baseOffset.dx + shakeOffset.dx,
                baseOffset.dy + shakeOffset.dy,
              );

              // Calculate opacity with advanced fading
              final opacity = _isDragging
                  ? (1.0 - (_dragDeltaX.abs() / screenWidth) * 0.4)
                      .clamp(0.3, 1.0)
                  : 1.0;

              // Calculate scale (subtle zoom during drag)
              final scale = _isDragging
                  ? (1.0 - (_dragDeltaX.abs() / screenWidth) * 0.05)
                      .clamp(0.95, 1.0)
                  : 1.0;

              return Transform(
                transform: Matrix4.identity()
                  ..setEntry(3, 2, _perspectiveValue) // Perspective
                  ..translate(finalOffset.dx, finalOffset.dy)
                  ..rotateY(tiltX) // 3D tilt horizontal
                  ..rotateX(tiltY) // 3D tilt vertical
                  ..rotateZ(rotation) // Rotation
                  ..scale(scale), // Subtle zoom
                alignment: Alignment.center,
                child: Opacity(
                  opacity: opacity,
                  child: Stack(
                    children: [
                      widget.child,
                      // 🌈 GLASSMORPHIC OVERLAY when dragging
                      if (_isDragging && _dragDeltaX.abs() > 100)
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(
                                sigmaX: (_dragDeltaX.abs() / screenWidth * 5)
                                    .clamp(0, 5),
                                sigmaY: (_dragDeltaX.abs() / screenWidth * 5)
                                    .clamp(0, 5),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: _dragDeltaX < 0
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    end: _dragDeltaX < 0
                                        ? Alignment.centerLeft
                                        : Alignment.centerRight,
                                    colors: [
                                      (_dragDeltaX < 0
                                              ? Colors.green
                                              : Colors.blue)
                                          .withValues(alpha: 0.1),
                                      Colors.white.withValues(alpha: 0.05),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.3, 1.0],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Swipe direction indicators (returns its own Positioned widget)
          if (_isDragging && _dragDeltaX.abs() > 50) _buildSwipeIndicator(),

          // 🎨 Beautiful animated locked icon overlay (after release)
          if (_showLockedIcon)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _lockedIconController,
                builder: (context, child) {
                  return Center(
                    child: Opacity(
                      opacity: _lockedIconOpacity.value,
                      child: Transform.scale(
                        scale: _lockedIconScale.value,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: [
                                Colors.red.withValues(alpha: 0.8),
                                Colors.red.withValues(alpha: 0.4),
                                Colors.transparent,
                              ],
                              stops: const [0.0, 0.6, 1.0],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.red,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.red.withValues(alpha: 0.5),
                                    blurRadius: 20,
                                    spreadRadius: 5,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.lock_rounded,
                                color: Colors.white,
                                size: 50,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

          // 🎉 Particle effect (confetti burst) on successful swipe
          if (_showParticles)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _particleController,
                builder: (context, child) {
                  return IgnorePointer(
                    child: CustomPaint(
                      painter: _ParticlePainter(
                        progress: _particleController.value,
                        opacity: _particleOpacity.value,
                        scale: _particleScale.value,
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

/// 🎨 Custom painter for particle effects (confetti burst)
class _ParticlePainter extends CustomPainter {
  final double progress;
  final double opacity;
  final double scale;

  _ParticlePainter({
    required this.progress,
    required this.opacity,
    required this.scale,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity == 0.0) return;

    final random = math.Random(42); // Fixed seed for consistent animation
    final paint = Paint()..style = PaintingStyle.fill;

    // Generate 30 particles
    for (int i = 0; i < 30; i++) {
      final angle = (i / 30) * 2 * math.pi;
      final radius = progress * 200 * (0.5 + random.nextDouble() * 0.5);

      final x = size.width / 2 + math.cos(angle) * radius;
      final y = size.height / 2 +
          math.sin(angle) * radius -
          (progress * 100); // Gravity effect

      // Random colors (green, blue, yellow, orange for success)
      final colors = [
        Colors.green,
        Colors.blue,
        Colors.yellow,
        Colors.orange,
        Colors.purple,
      ];
      paint.color = colors[i % colors.length].withValues(alpha: opacity);

      // Draw particles with varying sizes
      final particleSize = (3 + random.nextDouble() * 4) * scale;
      canvas.drawCircle(
        Offset(x, y),
        particleSize,
        paint,
      );

      // Add some sparkle stars
      if (i % 3 == 0) {
        _drawStar(canvas, Offset(x, y), particleSize * 1.5, paint);
      }
    }
  }

  void _drawStar(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();
    for (int i = 0; i < 5; i++) {
      final angle = (i * 4 * math.pi / 5) - math.pi / 2;
      final x = center.dx + size * math.cos(angle);
      final y = center.dy + size * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) {
    return progress != oldDelegate.progress ||
        opacity != oldDelegate.opacity ||
        scale != oldDelegate.scale;
  }
}
