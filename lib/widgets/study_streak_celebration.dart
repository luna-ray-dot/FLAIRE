import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:math' as math;

class StudyStreakCelebration extends StatefulWidget {

  const StudyStreakCelebration({
    super.key,
    required this.streakCount,
    this.onComplete,
    this.onSkip,
  });
  final int streakCount;
  final VoidCallback? onComplete;
  final VoidCallback? onSkip;

  @override
  State<StudyStreakCelebration> createState() => _StudyStreakCelebrationState();
}

class _StudyStreakCelebrationState extends State<StudyStreakCelebration>
    with TickerProviderStateMixin {
  late AnimationController _celebrationController;
  late AnimationController _confettiController;
  late AnimationController _textController;
  
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _opacityAnimation;
  
  bool _showConfetti = false;
  bool _showText = false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startCelebration();
  }

  void _initializeAnimations() {
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    
    _confettiController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    );
    
    _textController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.elasticOut,
    ));

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(
      parent: _celebrationController,
      curve: Curves.easeInOut,
    ));

    _opacityAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeIn,
    ));
  }

  void _startCelebration() async {
    // Start confetti
    setState(() => _showConfetti = true);
    _confettiController.forward();
    
    // Start main celebration
    await _celebrationController.forward();
    
    // Show text
    setState(() => _showText = true);
    await _textController.forward();
    
    // Wait a bit then complete
    await Future.delayed(const Duration(milliseconds: 2000));
    widget.onComplete?.call();
  }

  @override
  void dispose() {
    _celebrationController.dispose();
    _confettiController.dispose();
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.7),
      child: Stack(
        children: [
          // Confetti
          if (_showConfetti)
            AnimatedBuilder(
              animation: _confettiController,
              builder: (context, child) {
                return CustomPaint(
                  painter: ConfettiPainter(_confettiController.value),
                  size: Size.infinite,
                );
              },
            ),
          
          // Main celebration content
          Center(
            child: AnimatedBuilder(
              animation: _celebrationController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Transform.rotate(
                    angle: _rotationAnimation.value * 0.1,
                    child: Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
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
                          // Fire emoji with animation
                          const Text(
                            '🔥',
                            style: TextStyle(fontSize: 80),
                          ).animate()
                              .scale(duration: 600.ms, curve: Curves.elasticOut)
                              .then()
                              .shimmer(duration: 1000.ms),
                          
                          const SizedBox(height: 16),
                          
                          // Streak text
                          Text(
                            '${widget.streakCount} Day Streak!',
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                            textAlign: TextAlign.center,
                          ).animate()
                              .fadeIn(duration: 800.ms, delay: 300.ms)
                              .slideY(begin: 0.3, end: 0, duration: 800.ms, delay: 300.ms),
                          
                          const SizedBox(height: 8),
                          
                          // Congratulatory text
                          Text(
                            'Amazing dedication! Keep up the great work!',
                            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.center,
                          ).animate()
                              .fadeIn(duration: 600.ms, delay: 600.ms)
                              .slideY(begin: 0.2, end: 0, duration: 600.ms, delay: 600.ms),
                          
                          const SizedBox(height: 24),
                          
                          // Action buttons
                          if (_showText)
                            AnimatedBuilder(
                              animation: _opacityAnimation,
                              builder: (context, child) {
                                return Opacity(
                                  opacity: _opacityAnimation.value,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton(
                                        onPressed: widget.onSkip,
                                        child: const Text('Skip'),
                                      ),
                                      const SizedBox(width: 16),
                                      ElevatedButton(
                                        onPressed: widget.onComplete,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.orange,
                                          foregroundColor: Colors.white,
                                        ),
                                        child: const Text('Continue'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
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

class ConfettiPainter extends CustomPainter {
  
  ConfettiPainter(this.animationValue);
  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(42); // Fixed seed for consistent confetti
    
    for (int i = 0; i < 50; i++) {
      final x = random.nextDouble() * size.width;
      final y = size.height * (1 - animationValue) + random.nextDouble() * size.height * animationValue;
      final color = _getRandomColor(random);
      final confettiSize = 4.0 + random.nextDouble() * 6.0;
      
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      
      // Draw confetti piece
      final rect = Rect.fromCenter(
        center: Offset(x, y),
        width: confettiSize,
        height: confettiSize * 0.6,
      );
      
      canvas.drawRect(rect, paint);
    }
  }

  Color _getRandomColor(math.Random random) {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.orange,
      Colors.purple,
      Colors.pink,
    ];
    return colors[random.nextInt(colors.length)];
  }

  @override
  bool shouldRepaint(ConfettiPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}
