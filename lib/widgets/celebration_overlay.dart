/// 🎉 Celebration Overlay Widget
///
/// Production-grade celebration animation with confetti effects and sounds.
/// Displays when user achieves milestones, conquers weak spots, or unlocks achievements.
///
/// Features:
/// - Confetti/particle animations
/// - Celebration sounds with haptic feedback
/// - Customizable celebration types
/// - Auto-dismiss with manual option
/// - Responsive design
/// - Dark mode support
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/sound_service.dart';
import '../utils/logger.dart';

/// Celebration type determines animation style and sound
enum CelebrationType {
  weakSpotConquered, // Confetti burst + achievement sound
  achievementUnlocked, // Star burst + unlock sound
  levelUp, // Golden particles + level up sound
  streakMilestone, // Fire particles + streak sound
  perfectScore, // Rainbow burst + perfect sound
  xpBonus, // Coin shower + XP sound
}

/// Celebration overlay widget with confetti animation
class CelebrationOverlay extends StatefulWidget {
  final CelebrationType type;
  final String title;
  final String message;
  final VoidCallback? onDismiss;
  final Duration duration;

  const CelebrationOverlay({
    super.key,
    required this.type,
    required this.title,
    required this.message,
    this.onDismiss,
    this.duration = const Duration(seconds: 5),
  });

  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();

  /// Show celebration overlay with auto-dismiss
  static void show(
    BuildContext context, {
    required CelebrationType type,
    required String title,
    required String message,
    VoidCallback? onDismiss,
    Duration duration = const Duration(seconds: 5),
  }) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (context) => CelebrationOverlay(
        type: type,
        title: title,
        message: message,
        duration: duration,
        onDismiss: () {
          entry.remove();
          onDismiss?.call();
        },
      ),
    );

    overlay.insert(entry);

    // Auto-dismiss after duration
    Future.delayed(duration + const Duration(milliseconds: 500), () {
      if (entry.mounted) {
        entry.remove();
      }
    });
  }
}

class _CelebrationOverlayState extends State<CelebrationOverlay>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _confettiController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  final List<_ConfettiParticle> _particles = [];
  final SoundService _soundService = SoundService();

  @override
  void initState() {
    super.initState();

    // Fade animation
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );

    // Scale animation
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    );

    // Confetti animation
    _confettiController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    );

    // Generate particles
    _generateParticles();

    // Start animations
    _fadeController.forward();
    _scaleController.forward();
    _confettiController.forward();

    // Play celebration sound with haptics
    _playCelebrationSound();
    _triggerHaptics();

    // Auto-dismiss fade out
    Future.delayed(widget.duration, () {
      if (mounted) {
        _fadeController.reverse().then((_) {
          widget.onDismiss?.call();
        });
      }
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scaleController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  /// Generate confetti particles based on celebration type
  void _generateParticles() {
    final random = math.Random();
    final particleCount = _getParticleCount();
    final colors = _getParticleColors();

    for (int i = 0; i < particleCount; i++) {
      _particles.add(_ConfettiParticle(
        color: colors[random.nextInt(colors.length)],
        startX: random.nextDouble(),
        startY: -0.1 + random.nextDouble() * 0.2,
        velocityX: (random.nextDouble() - 0.5) * 2,
        velocityY: random.nextDouble() * 2 + 1,
        rotation: random.nextDouble() * math.pi * 2,
        rotationSpeed: (random.nextDouble() - 0.5) * 4,
        size: random.nextDouble() * 15 + 10,
        shape: _getParticleShape(),
      ));
    }
  }

  int _getParticleCount() {
    switch (widget.type) {
      case CelebrationType.weakSpotConquered:
      case CelebrationType.achievementUnlocked:
        return 50;
      case CelebrationType.levelUp:
        return 80;
      case CelebrationType.streakMilestone:
        return 60;
      case CelebrationType.perfectScore:
        return 100;
      case CelebrationType.xpBonus:
        return 40;
    }
  }

  List<Color> _getParticleColors() {
    switch (widget.type) {
      case CelebrationType.weakSpotConquered:
        return [
          Colors.purple,
          Colors.pink,
          Colors.blue,
          Colors.cyan,
        ];
      case CelebrationType.achievementUnlocked:
        return [
          Colors.amber,
          Colors.orange,
          Colors.yellow,
          Colors.deepOrange,
        ];
      case CelebrationType.levelUp:
        return [
          Colors.amber,
          Colors.yellow,
          Colors.lime,
          Colors.lightGreenAccent,
        ];
      case CelebrationType.streakMilestone:
        return [
          Colors.red,
          Colors.orange,
          Colors.deepOrange,
          Colors.amber,
        ];
      case CelebrationType.perfectScore:
        return [
          Colors.red,
          Colors.orange,
          Colors.yellow,
          Colors.green,
          Colors.blue,
          Colors.indigo,
          Colors.purple,
        ];
      case CelebrationType.xpBonus:
        return [
          Colors.amber,
          Colors.yellow,
          Colors.orange,
        ];
    }
  }

  _ParticleShape _getParticleShape() {
    switch (widget.type) {
      case CelebrationType.weakSpotConquered:
        return _ParticleShape.rectangle;
      case CelebrationType.achievementUnlocked:
        return _ParticleShape.star;
      case CelebrationType.levelUp:
        return _ParticleShape.circle;
      case CelebrationType.streakMilestone:
        return _ParticleShape.flame;
      case CelebrationType.perfectScore:
        return _ParticleShape.heart;
      case CelebrationType.xpBonus:
        return _ParticleShape.diamond;
    }
  }

  Future<void> _playCelebrationSound() async {
    try {
      switch (widget.type) {
        case CelebrationType.weakSpotConquered:
        case CelebrationType.achievementUnlocked:
          await _soundService.playAchievementUnlock();
          break;
        case CelebrationType.levelUp:
          await _soundService.playLevelUp();
          break;
        case CelebrationType.streakMilestone:
          await _soundService.playStreakMilestone();
          break;
        case CelebrationType.perfectScore:
          await _soundService.playPerfectScore();
          break;
        case CelebrationType.xpBonus:
          await _soundService.playXpGain();
          break;
      }
    } catch (e) {
      Logger.error('Failed to play celebration sound: $e');
    }
  }

  Future<void> _triggerHaptics() async {
    try {
      switch (widget.type) {
        case CelebrationType.weakSpotConquered:
        case CelebrationType.achievementUnlocked:
        case CelebrationType.levelUp:
          await HapticFeedback.heavyImpact();
          await Future.delayed(const Duration(milliseconds: 100));
          await HapticFeedback.mediumImpact();
          break;
        case CelebrationType.streakMilestone:
        case CelebrationType.perfectScore:
          await HapticFeedback.heavyImpact();
          await Future.delayed(const Duration(milliseconds: 80));
          await HapticFeedback.heavyImpact();
          await Future.delayed(const Duration(milliseconds: 80));
          await HapticFeedback.mediumImpact();
          break;
        case CelebrationType.xpBonus:
          await HapticFeedback.mediumImpact();
          break;
      }
    } catch (e) {
      Logger.error('Failed to trigger haptics: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            // Semi-transparent backdrop
            GestureDetector(
              onTap: () {
                _fadeController.reverse().then((_) {
                  widget.onDismiss?.call();
                });
              },
              child: Container(
                color: Colors.black.withValues(alpha: 0.3),
              ),
            ),

            // Confetti particles
            AnimatedBuilder(
              animation: _confettiController,
              builder: (context, child) {
                return CustomPaint(
                  painter: _ConfettiPainter(
                    particles: _particles,
                    progress: _confettiController.value,
                  ),
                  size: Size.infinite,
                );
              },
            ),

            // Celebration card
            Center(
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: _buildCelebrationCard(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCelebrationCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _getCardGradient(isDark),
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _getCardGradient(isDark).first.withValues(alpha: 0.4),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon
          _buildCelebrationIcon(),
          const SizedBox(height: 24),

          // Title
          Text(
            widget.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              shadows: [
                Shadow(
                  color: Colors.black26,
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Message
          Text(
            widget.message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
              shadows: [
                Shadow(
                  color: Colors.black26,
                  offset: Offset(0, 1),
                  blurRadius: 2,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Dismiss button
          TextButton(
            onPressed: () {
              _fadeController.reverse().then((_) {
                widget.onDismiss?.call();
              });
            },
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Text(
              'Awesome!',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCelebrationIcon() {
    IconData icon;
    Color iconColor;

    switch (widget.type) {
      case CelebrationType.weakSpotConquered:
        icon = Icons.military_tech;
        iconColor = Colors.amber;
        break;
      case CelebrationType.achievementUnlocked:
        icon = Icons.emoji_events;
        iconColor = Colors.amber;
        break;
      case CelebrationType.levelUp:
        icon = Icons.trending_up;
        iconColor = Colors.greenAccent;
        break;
      case CelebrationType.streakMilestone:
        icon = Icons.local_fire_department;
        iconColor = Colors.deepOrange;
        break;
      case CelebrationType.perfectScore:
        icon = Icons.stars;
        iconColor = Colors.yellow;
        break;
      case CelebrationType.xpBonus:
        icon = Icons.diamond;
        iconColor = Colors.cyan;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.3),
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: 64,
        color: iconColor,
        shadows: const [
          Shadow(
            color: Colors.black26,
            offset: Offset(0, 2),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }

  List<Color> _getCardGradient(bool isDark) {
    switch (widget.type) {
      case CelebrationType.weakSpotConquered:
        return [Colors.purple.shade700, Colors.blue.shade900];
      case CelebrationType.achievementUnlocked:
        return [Colors.amber.shade700, Colors.orange.shade900];
      case CelebrationType.levelUp:
        return [Colors.green.shade700, Colors.teal.shade900];
      case CelebrationType.streakMilestone:
        return [Colors.deepOrange.shade700, Colors.red.shade900];
      case CelebrationType.perfectScore:
        return [Colors.purple.shade700, Colors.pink.shade900];
      case CelebrationType.xpBonus:
        return [Colors.cyan.shade700, Colors.blue.shade900];
    }
  }
}

// ============================================================================
// CONFETTI PARTICLE SYSTEM
// ============================================================================

enum _ParticleShape {
  circle,
  rectangle,
  star,
  heart,
  diamond,
  flame,
}

class _ConfettiParticle {
  final Color color;
  final double startX;
  final double startY;
  final double velocityX;
  final double velocityY;
  final double rotation;
  final double rotationSpeed;
  final double size;
  final _ParticleShape shape;

  _ConfettiParticle({
    required this.color,
    required this.startX,
    required this.startY,
    required this.velocityX,
    required this.velocityY,
    required this.rotation,
    required this.rotationSpeed,
    required this.size,
    required this.shape,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({
    required this.particles,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      final x = size.width * particle.startX +
          particle.velocityX * size.width * 0.3 * progress;
      final y = size.height * particle.startY +
          particle.velocityY * size.height * progress;

      // Skip if out of bounds
      if (y > size.height || x < -50 || x > size.width + 50) continue;

      final paint = Paint()
        ..color = particle.color.withValues(alpha: (1 - progress * 0.5).clamp(0, 1))
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(particle.rotation + particle.rotationSpeed * progress);

      switch (particle.shape) {
        case _ParticleShape.circle:
          canvas.drawCircle(Offset.zero, particle.size / 2, paint);
          break;
        case _ParticleShape.rectangle:
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: particle.size,
              height: particle.size * 0.6,
            ),
            paint,
          );
          break;
        case _ParticleShape.star:
          _drawStar(canvas, paint, particle.size);
          break;
        case _ParticleShape.heart:
          _drawHeart(canvas, paint, particle.size);
          break;
        case _ParticleShape.diamond:
          _drawDiamond(canvas, paint, particle.size);
          break;
        case _ParticleShape.flame:
          _drawFlame(canvas, paint, particle.size);
          break;
      }

      canvas.restore();
    }
  }

  void _drawStar(Canvas canvas, Paint paint, double size) {
    final path = Path();
    final outerRadius = size / 2;
    final innerRadius = size / 4;

    for (int i = 0; i < 5; i++) {
      final outerAngle = -math.pi / 2 + (2 * math.pi * i / 5);
      final innerAngle = outerAngle + math.pi / 5;

      if (i == 0) {
        path.moveTo(
          outerRadius * math.cos(outerAngle),
          outerRadius * math.sin(outerAngle),
        );
      } else {
        path.lineTo(
          outerRadius * math.cos(outerAngle),
          outerRadius * math.sin(outerAngle),
        );
      }

      path.lineTo(
        innerRadius * math.cos(innerAngle),
        innerRadius * math.sin(innerAngle),
      );
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawHeart(Canvas canvas, Paint paint, double size) {
    final path = Path();
    final s = size / 2;

    path.moveTo(0, s * 0.3);
    path.cubicTo(-s, -s * 0.3, -s * 1.5, s * 0.5, 0, s * 1.5);
    path.cubicTo(s * 1.5, s * 0.5, s, -s * 0.3, 0, s * 0.3);

    canvas.drawPath(path, paint);
  }

  void _drawDiamond(Canvas canvas, Paint paint, double size) {
    final path = Path();
    final s = size / 2;

    path.moveTo(0, -s);
    path.lineTo(s, 0);
    path.lineTo(0, s);
    path.lineTo(-s, 0);
    path.close();

    canvas.drawPath(path, paint);
  }

  void _drawFlame(Canvas canvas, Paint paint, double size) {
    final path = Path();
    final s = size / 2;

    path.moveTo(0, -s);
    path.quadraticBezierTo(s * 0.7, -s * 0.3, s * 0.5, s * 0.5);
    path.quadraticBezierTo(s * 0.2, s * 0.8, 0, s);
    path.quadraticBezierTo(-s * 0.2, s * 0.8, -s * 0.5, s * 0.5);
    path.quadraticBezierTo(-s * 0.7, -s * 0.3, 0, -s);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      progress != oldDelegate.progress;
}
