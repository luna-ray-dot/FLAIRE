import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../models/achievement.dart';

class AchievementCelebrationWidget extends StatefulWidget {

  const AchievementCelebrationWidget({
    super.key,
    required this.achievement,
    this.onComplete,
  });
  final Achievement achievement;
  final VoidCallback? onComplete;

  @override
  State<AchievementCelebrationWidget> createState() => _AchievementCelebrationWidgetState();
}

class _AchievementCelebrationWidgetState extends State<AchievementCelebrationWidget>
    with TickerProviderStateMixin {
  late AnimationController _mainController;
  late AnimationController _confettiController;
  late AnimationController _sparkleController;
  
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _confettiAnimation;
  late Animation<double> _sparkleAnimation;

  @override
  void initState() {
    super.initState();
    
    _mainController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    
    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );
    
    _sparkleController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
    ));

    _rotationAnimation = Tween<double>(
      begin: -0.1,
      end: 0.1,
    ).animate(CurvedAnimation(
      parent: _mainController,
      curve: Curves.elasticInOut,
    ));

    _confettiAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _confettiController,
      curve: Curves.easeOut,
    ));

    _sparkleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _sparkleController,
      curve: Curves.easeInOut,
    ));

    _startCelebration();
  }

  @override
  void dispose() {
    _mainController.dispose();
    _confettiController.dispose();
    _sparkleController.dispose();
    super.dispose();
  }

  void _startCelebration() async {
    await _mainController.forward();
    _confettiController.forward();
    _sparkleController.repeat();
    
    // Auto-dismiss after 4 seconds
    await Future.delayed(const Duration(seconds: 4));
    if (mounted) {
      await _mainController.reverse();
      widget.onComplete?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        color: Colors.black.withValues(alpha: 0.5),
        child: Stack(
          children: [
            // Confetti Animation
            AnimatedBuilder(
              animation: _confettiAnimation,
              builder: (context, child) {
                return CustomPaint(
                  painter: ConfettiPainter(_confettiAnimation.value),
                  size: Size.infinite,
                );
              },
            ),
            
            // Main Content
            Center(
              child: AnimatedBuilder(
                animation: _mainController,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: SlideTransition(
                      position: _slideAnimation,
                      child: ScaleTransition(
                        scale: _scaleAnimation,
                        child: RotationTransition(
                          turns: _rotationAnimation,
                          child: _buildCelebrationContent(),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            
            // Sparkle Effects
            AnimatedBuilder(
              animation: _sparkleAnimation,
              builder: (context, child) {
                return CustomPaint(
                  painter: SparklePainter(_sparkleAnimation.value),
                  size: Size.infinite,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCelebrationContent() {
    return Container(
      margin: const EdgeInsets.all(32),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.amber.shade400,
            Colors.orange.shade600,
            Colors.red.shade600,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Achievement Icon
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Icon(
              _getAchievementIcon(widget.achievement.icon),
              size: 60,
              color: Colors.amber.shade600,
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Celebration Text
          Text(
            '🎉 Achievement Unlocked! 🎉',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 16),
          
          // Achievement Title
          Text(
            widget.achievement.title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 8),
          
          // Achievement Description
          Text(
            widget.achievement.description,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.white.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 24),
          
          // XP Reward
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.star,
                  color: Colors.white,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  '+${widget.achievement.xpReward} XP',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Close Button
          ElevatedButton(
            onPressed: () {
              _mainController.reverse().then((_) {
                widget.onComplete?.call();
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.orange.shade600,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: const Text(
              'Awesome!',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getAchievementIcon(String iconName) {
    switch (iconName.toLowerCase()) {
      case 'study_streak':
        return Icons.local_fire_department;
      case 'flashcard_master':
        return Icons.quiz;
      case 'battle_champion':
        return Icons.sports_esports;
      case 'exam_expert':
        return Icons.school;
      case 'time_master':
        return Icons.timer;
      case 'subject_expert':
        return Icons.subject;
      case 'social_learner':
        return Icons.people;
      case 'ai_tutor_fan':
        return Icons.smart_toy;
      case 'document_processor':
        return Icons.description;
      case 'milestone':
        return Icons.flag;
      default:
        return Icons.workspace_premium;
    }
  }
}

class ConfettiPainter extends CustomPainter {

  ConfettiPainter(this.animationValue) {
    if (confettiPieces.isEmpty) {
      _generateConfetti();
    }
  }
  final double animationValue;
  final List<ConfettiPiece> confettiPieces = [];

  void _generateConfetti() {
    final random = math.Random();
    for (int i = 0; i < 50; i++) {
      confettiPieces.add(ConfettiPiece(
        x: random.nextDouble(),
        y: random.nextDouble() * 0.3,
        color: _getRandomColor(),
        size: random.nextDouble() * 8 + 4,
        rotation: random.nextDouble() * 2 * math.pi,
        velocity: random.nextDouble() * 0.02 + 0.01,
      ));
    }
  }

  Color _getRandomColor() {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.purple,
      Colors.orange,
      Colors.pink,
    ];
    return colors[math.Random().nextInt(colors.length)];
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final piece in confettiPieces) {
      final paint = Paint()
        ..color = piece.color.withValues(alpha: 1 - animationValue)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(
        piece.x * size.width,
        (piece.y + piece.velocity * animationValue * 100) * size.height,
      );
      canvas.rotate(piece.rotation + animationValue * 2 * math.pi);

      canvas.drawRect(
        Rect.fromCenter(
          center: Offset.zero,
          width: piece.size,
          height: piece.size,
        ),
        paint,
      );

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class SparklePainter extends CustomPainter {

  SparklePainter(this.animationValue) {
    if (sparkles.isEmpty) {
      _generateSparkles();
    }
  }
  final double animationValue;
  final List<Sparkle> sparkles = [];

  void _generateSparkles() {
    final random = math.Random();
    for (int i = 0; i < 20; i++) {
      sparkles.add(Sparkle(
        x: random.nextDouble(),
        y: random.nextDouble(),
        size: random.nextDouble() * 6 + 2,
        opacity: random.nextDouble() * 0.8 + 0.2,
      ));
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final sparkle in sparkles) {
      final paint = Paint()
        ..color = Colors.white.withValues(
          alpha: sparkle.opacity * (0.5 + 0.5 * math.sin(animationValue * 2 * math.pi)),
        )
        ..style = PaintingStyle.fill;

      final center = Offset(
        sparkle.x * size.width,
        sparkle.y * size.height,
      );

      // Draw sparkle as a star
      _drawStar(canvas, center, sparkle.size, paint);
    }
  }

  void _drawStar(Canvas canvas, Offset center, double size, Paint paint) {
    final path = Path();
    final outerRadius = size;
    final innerRadius = size * 0.4;

    for (int i = 0; i < 5; i++) {
      final angle = (i * 2 * math.pi / 5) - math.pi / 2;
      final outerX = center.dx + outerRadius * math.cos(angle);
      final outerY = center.dy + outerRadius * math.sin(angle);
      final innerX = center.dx + innerRadius * math.cos(angle + math.pi / 5);
      final innerY = center.dy + innerRadius * math.sin(angle + math.pi / 5);

      if (i == 0) {
        path.moveTo(outerX, outerY);
      } else {
        path.lineTo(outerX, outerY);
      }
      path.lineTo(innerX, innerY);
    }
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class ConfettiPiece {

  ConfettiPiece({
    required this.x,
    required this.y,
    required this.color,
    required this.size,
    required this.rotation,
    required this.velocity,
  });
  final double x;
  final double y;
  final Color color;
  final double size;
  final double rotation;
  final double velocity;
}

class Sparkle {

  Sparkle({
    required this.x,
    required this.y,
    required this.size,
    required this.opacity,
  });
  final double x;
  final double y;
  final double size;
  final double opacity;
}
