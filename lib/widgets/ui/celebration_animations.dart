import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/design_tokens.dart';

// Yellow/Gold color for XP/LP displays
const Color _xpGoldColor = Color(0xFFFFD700);

/// Celebration Animations Library
/// Provides confetti, fireworks, and achievement celebration effects

// ============================================================================
// CONFETTI ANIMATION
// ============================================================================

/// Confetti celebration effect
class ConfettiOverlay extends StatefulWidget {
  const ConfettiOverlay({
    super.key,
    this.particleCount = 100,
    this.duration = const Duration(seconds: 3),
    this.colors,
    this.autoPlay = true,
    this.onComplete,
  });

  final int particleCount;
  final Duration duration;
  final List<Color>? colors;
  final bool autoPlay;
  final VoidCallback? onComplete;

  @override
  State<ConfettiOverlay> createState() => ConfettiOverlayState();
}

class ConfettiOverlayState extends State<ConfettiOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_ConfettiParticle> _particles;
  final math.Random _random = math.Random();

  static const List<Color> _defaultColors = [
    Color(0xFFFF6B6B),
    Color(0xFF4ECDC4),
    Color(0xFFFFE66D),
    Color(0xFF95E1D3),
    Color(0xFFF38181),
    Color(0xFFAA96DA),
    Color(0xFFFCBF49),
    Color(0xFF2EC4B6),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    _initParticles();

    if (widget.autoPlay) {
      play();
    }
  }

  void _initParticles() {
    final colors = widget.colors ?? _defaultColors;
    _particles = List.generate(widget.particleCount, (index) {
      return _ConfettiParticle(
        x: _random.nextDouble(),
        y: -0.1 - _random.nextDouble() * 0.3,
        velocityX: (_random.nextDouble() - 0.5) * 0.3,
        velocityY: 0.3 + _random.nextDouble() * 0.4,
        rotation: _random.nextDouble() * 2 * math.pi,
        rotationSpeed: (_random.nextDouble() - 0.5) * 10,
        size: 8 + _random.nextDouble() * 8,
        color: colors[_random.nextInt(colors.length)],
        shape: _ConfettiShape
            .values[_random.nextInt(_ConfettiShape.values.length)],
      );
    });
  }

  void play() {
    _initParticles();
    _controller.forward(from: 0);
    HapticFeedback.heavyImpact();
  }

  void stop() {
    _controller.stop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _controller.value,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

enum _ConfettiShape { rectangle, circle, triangle }

class _ConfettiParticle {
  _ConfettiParticle({
    required this.x,
    required this.y,
    required this.velocityX,
    required this.velocityY,
    required this.rotation,
    required this.rotationSpeed,
    required this.size,
    required this.color,
    required this.shape,
  });

  double x;
  double y;
  final double velocityX;
  final double velocityY;
  double rotation;
  final double rotationSpeed;
  final double size;
  final Color color;
  final _ConfettiShape shape;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({
    required this.particles,
    required this.progress,
  });

  final List<_ConfettiParticle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      // Update position based on progress
      final x = (particle.x + particle.velocityX * progress) * size.width;
      final y = (particle.y +
              particle.velocityY * progress +
              0.5 * progress * progress) *
          size.height;
      final rotation = particle.rotation + particle.rotationSpeed * progress;

      // Skip if off screen
      if (y > size.height + 50) continue;

      // Fade out near the end
      final opacity = progress > 0.8 ? (1 - (progress - 0.8) / 0.2) : 1.0;

      final paint = Paint()
        ..color = particle.color.withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);

      switch (particle.shape) {
        case _ConfettiShape.rectangle:
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: particle.size,
              height: particle.size * 0.6,
            ),
            paint,
          );
          break;
        case _ConfettiShape.circle:
          canvas.drawCircle(Offset.zero, particle.size / 2, paint);
          break;
        case _ConfettiShape.triangle:
          final path = Path()
            ..moveTo(0, -particle.size / 2)
            ..lineTo(particle.size / 2, particle.size / 2)
            ..lineTo(-particle.size / 2, particle.size / 2)
            ..close();
          canvas.drawPath(path, paint);
          break;
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ============================================================================
// FIREWORKS ANIMATION
// ============================================================================

/// Fireworks celebration effect
class FireworksOverlay extends StatefulWidget {
  const FireworksOverlay({
    super.key,
    this.burstCount = 5,
    this.duration = const Duration(seconds: 3),
    this.colors,
    this.autoPlay = true,
    this.onComplete,
  });

  final int burstCount;
  final Duration duration;
  final List<Color>? colors;
  final bool autoPlay;
  final VoidCallback? onComplete;

  @override
  State<FireworksOverlay> createState() => FireworksOverlayState();
}

class FireworksOverlayState extends State<FireworksOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_FireworkBurst> _bursts;
  final math.Random _random = math.Random();

  static const List<Color> _defaultColors = [
    Color(0xFFFF6B6B),
    Color(0xFFFFE66D),
    Color(0xFF4ECDC4),
    Color(0xFFAA96DA),
    Color(0xFFF38181),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    _initBursts();

    if (widget.autoPlay) {
      play();
    }
  }

  void _initBursts() {
    final colors = widget.colors ?? _defaultColors;
    _bursts = List.generate(widget.burstCount, (index) {
      final burstTime = index / widget.burstCount * 0.5;
      return _FireworkBurst(
        center: Offset(
          0.15 + _random.nextDouble() * 0.7,
          0.2 + _random.nextDouble() * 0.4,
        ),
        color: colors[_random.nextInt(colors.length)],
        startTime: burstTime,
        particleCount: 30 + _random.nextInt(20),
      );
    });
  }

  void play() {
    _initBursts();
    _controller.forward(from: 0);
    HapticFeedback.heavyImpact();
  }

  void stop() {
    _controller.stop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _FireworksPainter(
              bursts: _bursts,
              progress: _controller.value,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _FireworkBurst {
  _FireworkBurst({
    required this.center,
    required this.color,
    required this.startTime,
    required this.particleCount,
  });

  final Offset center;
  final Color color;
  final double startTime;
  final int particleCount;
}

class _FireworksPainter extends CustomPainter {
  _FireworksPainter({
    required this.bursts,
    required this.progress,
  });

  final List<_FireworkBurst> bursts;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    for (final burst in bursts) {
      if (progress < burst.startTime) continue;

      final burstProgress =
          ((progress - burst.startTime) / (1 - burst.startTime))
              .clamp(0.0, 1.0);
      if (burstProgress == 0) continue;

      final center = Offset(
        burst.center.dx * size.width,
        burst.center.dy * size.height,
      );

      // Draw particles
      for (int i = 0; i < burst.particleCount; i++) {
        final angle = (i / burst.particleCount) * 2 * math.pi;
        final speed = 80 + math.Random(i).nextDouble() * 40;
        final distance = speed * burstProgress;

        // Apply gravity
        final gravity = 50 * burstProgress * burstProgress;

        final particleX = center.dx + math.cos(angle) * distance;
        final particleY = center.dy + math.sin(angle) * distance + gravity;

        // Fade out
        final opacity = (1 - burstProgress).clamp(0.0, 1.0);
        final particleSize = 3.0 * (1 - burstProgress * 0.5);

        final paint = Paint()
          ..color = burst.color.withValues(alpha: opacity)
          ..style = PaintingStyle.fill;

        canvas.drawCircle(Offset(particleX, particleY), particleSize, paint);

        // Trail effect
        if (burstProgress < 0.5) {
          final trailPaint = Paint()
            ..color = burst.color.withValues(alpha: opacity * 0.3)
            ..strokeWidth = 1.5
            ..style = PaintingStyle.stroke;

          final trailStart = Offset(
            center.dx + math.cos(angle) * distance * 0.5,
            center.dy + math.sin(angle) * distance * 0.5 + gravity * 0.25,
          );
          canvas.drawLine(trailStart, Offset(particleX, particleY), trailPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_FireworksPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// ============================================================================
// ACHIEVEMENT UNLOCKED ANIMATION
// ============================================================================

/// Achievement unlocked celebration modal
class AchievementUnlockedOverlay extends StatefulWidget {
  const AchievementUnlockedOverlay({
    super.key,
    required this.achievementName,
    required this.achievementIcon,
    this.description,
    this.rarity,
    this.xpReward,
    this.onDismiss,
    this.autoPlay = true,
  });

  final String achievementName;
  final IconData achievementIcon;
  final String? description;
  final String? rarity;
  final int? xpReward;
  final VoidCallback? onDismiss;
  final bool autoPlay;

  @override
  State<AchievementUnlockedOverlay> createState() =>
      _AchievementUnlockedOverlayState();

  /// Show achievement overlay as a dialog
  static Future<void> show(
    BuildContext context, {
    required String achievementName,
    required IconData achievementIcon,
    String? description,
    String? rarity,
    int? xpReward,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Achievement',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return AchievementUnlockedOverlay(
          achievementName: achievementName,
          achievementIcon: achievementIcon,
          description: description,
          rarity: rarity,
          xpReward: xpReward,
          onDismiss: () => Navigator.of(context).pop(),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
          ),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );
      },
    );
  }
}

class _AchievementUnlockedOverlayState extends State<AchievementUnlockedOverlay>
    with TickerProviderStateMixin {
  late AnimationController _iconController;
  late AnimationController _shineController;
  late Animation<double> _iconAnimation;
  late Animation<double> _shineAnimation;

  @override
  void initState() {
    super.initState();

    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _shineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _iconAnimation = CurvedAnimation(
      parent: _iconController,
      curve: Curves.elasticOut,
    );
    _shineAnimation = CurvedAnimation(
      parent: _shineController,
      curve: Curves.easeInOut,
    );

    if (widget.autoPlay) {
      _iconController.forward();
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) _shineController.repeat();
      });
      HapticFeedback.heavyImpact();
    }
  }

  @override
  void dispose() {
    _iconController.dispose();
    _shineController.dispose();
    super.dispose();
  }

  Color _getRarityColor() {
    switch (widget.rarity?.toLowerCase()) {
      case 'legendary':
        return const Color(0xFFFF6B00);
      case 'epic':
        return const Color(0xFF9B59B6);
      case 'rare':
        return const Color(0xFF3498DB);
      case 'uncommon':
        return const Color(0xFF2ECC71);
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rarityColor = _getRarityColor();

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Confetti background
          const Positioned.fill(
            child: ConfettiOverlay(
              particleCount: 50,
              duration: Duration(seconds: 4),
            ),
          ),
          // Achievement card
          Material(
            color: Colors.transparent,
            child: Container(
              width: 300,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.grey[900]!,
                    Colors.grey[850]!,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: rarityColor.withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: rarityColor.withValues(alpha: 0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Text(
                    '🏆 ACHIEVEMENT UNLOCKED',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: rarityColor,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Icon with animation
                  AnimatedBuilder(
                    animation: _iconAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _iconAnimation.value,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Shine effect
                            AnimatedBuilder(
                              animation: _shineAnimation,
                              builder: (context, _) {
                                return Container(
                                  width: 100,
                                  height: 100,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: SweepGradient(
                                      startAngle:
                                          _shineAnimation.value * 2 * math.pi,
                                      colors: [
                                        rarityColor.withValues(alpha: 0),
                                        rarityColor.withValues(alpha: 0.3),
                                        rarityColor.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            // Icon container
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    rarityColor,
                                    rarityColor.withValues(alpha: 0.7),
                                  ],
                                ),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: rarityColor.withValues(alpha: 0.5),
                                    blurRadius: 15,
                                  ),
                                ],
                              ),
                              child: Icon(
                                widget.achievementIcon,
                                size: 40,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  // Achievement name
                  Text(
                    widget.achievementName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  if (widget.description != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      widget.description!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                  if (widget.rarity != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: rarityColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: rarityColor.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        widget.rarity!.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: rarityColor,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                  if (widget.xpReward != null) ...[
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.stars,
                          color: _xpGoldColor,
                          size: 20,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '+${widget.xpReward} XP',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: _xpGoldColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  // Dismiss button
                  TextButton(
                    onPressed: widget.onDismiss,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    child: const Text('TAP TO CONTINUE'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// LEVEL UP ANIMATION
// ============================================================================

/// Level up celebration overlay
class LevelUpOverlay extends StatefulWidget {
  const LevelUpOverlay({
    super.key,
    required this.newLevel,
    this.perks,
    this.onDismiss,
  });

  final int newLevel;
  final List<String>? perks;
  final VoidCallback? onDismiss;

  @override
  State<LevelUpOverlay> createState() => _LevelUpOverlayState();

  /// Show level up overlay as a dialog
  static Future<void> show(
    BuildContext context, {
    required int newLevel,
    List<String>? perks,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Level Up',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return LevelUpOverlay(
          newLevel: newLevel,
          perks: perks,
          onDismiss: () => Navigator.of(context).pop(),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
          ),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );
      },
    );
  }
}

class _LevelUpOverlayState extends State<LevelUpOverlay>
    with TickerProviderStateMixin {
  late AnimationController _numberController;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();

    _numberController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _numberController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Fireworks background
          const Positioned.fill(
            child: FireworksOverlay(
              burstCount: 6,
              duration: Duration(seconds: 4),
            ),
          ),
          // Level up card
          Material(
            color: Colors.transparent,
            child: Container(
              width: 280,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    DesignTokens.primaryDark,
                    DesignTokens.primaryDark.withValues(alpha: 0.9),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _xpGoldColor.withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: _xpGoldColor.withValues(alpha: 0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  const Text(
                    '⬆️ LEVEL UP!',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _xpGoldColor,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Animated level number
                  AnimatedBuilder(
                    animation:
                        Listenable.merge([_numberController, _pulseController]),
                    builder: (context, _) {
                      final scale = 1.0 +
                          math.sin(_pulseController.value * math.pi) * 0.05;
                      return Transform.scale(
                        scale: scale,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Glow
                            Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: _xpGoldColor.withValues(alpha: 0.4),
                                    blurRadius: 30,
                                    spreadRadius: 10,
                                  ),
                                ],
                              ),
                            ),
                            // Number
                            TweenAnimationBuilder<int>(
                              tween: IntTween(
                                  begin: widget.newLevel - 1,
                                  end: widget.newLevel),
                              duration: const Duration(milliseconds: 600),
                              builder: (context, value, _) {
                                return Text(
                                  '$value',
                                  style: const TextStyle(
                                    fontSize: 72,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    shadows: [
                                      Shadow(
                                        color: _xpGoldColor,
                                        blurRadius: 20,
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Level ${widget.newLevel}',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[400],
                    ),
                  ),
                  if (widget.perks != null && widget.perks!.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Divider(color: Colors.white24),
                    const SizedBox(height: 12),
                    const Text(
                      'NEW PERKS UNLOCKED',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white54,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...widget.perks!.map((perk) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: DesignTokens.successBase,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  perk,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                  ],
                  const SizedBox(height: 20),
                  // Dismiss button
                  TextButton(
                    onPressed: widget.onDismiss,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    child: const Text('AWESOME!'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// STREAK MILESTONE ANIMATION
// ============================================================================

/// Streak milestone celebration
class StreakMilestoneOverlay extends StatelessWidget {
  const StreakMilestoneOverlay({
    super.key,
    required this.streakDays,
    this.bonusXP,
    this.onDismiss,
  });

  final int streakDays;
  final int? bonusXP;
  final VoidCallback? onDismiss;

  static Future<void> show(
    BuildContext context, {
    required int streakDays,
    int? bonusXP,
  }) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Streak',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, animation, secondaryAnimation) {
        return StreakMilestoneOverlay(
          streakDays: streakDays,
          bonusXP: bonusXP,
          onDismiss: () => Navigator.of(context).pop(),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutBack,
          ),
          child: FadeTransition(
            opacity: animation,
            child: child,
          ),
        );
      },
    );
  }

  Color _getStreakColor() {
    if (streakDays >= 365) return Colors.purple;
    if (streakDays >= 100) return Colors.blue;
    if (streakDays >= 30) return Colors.orange;
    if (streakDays >= 7) return Colors.red;
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    final streakColor = _getStreakColor();

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Confetti
          const Positioned.fill(
            child: ConfettiOverlay(
              particleCount: 60,
              duration: Duration(seconds: 3),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: Container(
              width: 280,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.grey[900]!,
                    Colors.grey[850]!,
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: streakColor.withValues(alpha: 0.5),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: streakColor.withValues(alpha: 0.3),
                    blurRadius: 30,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Fire icon
                  Icon(
                    Icons.local_fire_department,
                    size: 60,
                    color: streakColor,
                  ),
                  const SizedBox(height: 12),
                  // Streak count
                  Text(
                    '$streakDays',
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.bold,
                      color: streakColor,
                      shadows: [
                        Shadow(
                          color: streakColor.withValues(alpha: 0.5),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'DAY STREAK! 🔥',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[300],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Keep up the momentum!',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                  if (bonusXP != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _xpGoldColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.stars,
                            color: _xpGoldColor,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '+$bonusXP Bonus XP',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _xpGoldColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: onDismiss,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white70,
                    ),
                    child: const Text('KEEP GOING!'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
