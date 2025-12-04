// ignore_for_file: duplicate_import
// Restored targeted import for ImageFilter blur usage
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../auth/login_screen.dart';
import '../auth/email_verification_screen.dart';
import '../onboarding/optimized_onboarding_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../../l10n/app_localizations.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _particleController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<double> _particleOpacity;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startSplashSequence();
  }

  void _initializeAnimations() {
    // Logo animation controller
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // Text animation controller
    _textController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    // Particle animation controller
    _particleController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    // Logo scale animation
    _logoScale = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    ));

    // Logo opacity animation
    _logoOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
    ));

    // Text opacity animation
    _textOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeOut,
    ));

    // Particle opacity animation
    _particleOpacity = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _particleController,
      curve: Curves.easeInOut,
    ));
  }

  void _startSplashSequence() async {
    // Start logo animation
    _logoController.forward();

    // Start text animation after logo
    await Future.delayed(const Duration(milliseconds: 500));
    _textController.forward();

    // Start particle animation
    _particleController.forward();

    // Wait for animations to complete
    await Future.delayed(const Duration(milliseconds: 2000));

    // Check authentication status and navigate
    _navigateToNextScreen();
  }

  void _navigateToNextScreen() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    // Wait a bit more for smooth transition
    await Future.delayed(const Duration(milliseconds: 500));

    if (mounted) {
      if (authProvider.isAuthenticated) {
        final user = authProvider.user;

        // Check if email is verified first (for email/password accounts)
        if (!authProvider.isEmailVerified && user?.email != null) {
          // User is authenticated but email not verified - go to verification screen
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const EmailVerificationScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 800),
            ),
          );
        } else if (user != null && user.onboardingCompleted) {
          // Email verified and onboarding completed - go to dashboard
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const DashboardScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return FadeTransition(
                  opacity: animation,
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 800),
            ),
          );
        } else {
          // Email verified but onboarding not completed - go to onboarding
          Navigator.pushReplacement(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const OptimizedOnboardingScreen(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                return SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(1.0, 0.0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  )),
                  child: child,
                );
              },
              transitionDuration: const Duration(milliseconds: 800),
            ),
          );
        }
      } else {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const LoginScreen(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
              return SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.0, 1.0),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                )),
                child: child,
              );
            },
            transitionDuration: const Duration(milliseconds: 800),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          // 🎨 Rich gradient background matching onboarding theme
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              // Deep, vibrant colors for glassmorphic effect
              const Color(0xFF1A1A2E), // Deep navy base
              colorScheme.primary.withValues(alpha: 0.85),
              colorScheme.secondary.withValues(alpha: 0.75),
              colorScheme.tertiary.withValues(alpha: 0.65),
              const Color(0xFF16213E), // Rich dark blue
            ],
            stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Animated background particles
            _buildAnimatedBackground(),

            // Floating glassmorphic orbs for depth
            _buildFloatingOrbs(context),

            // Main content
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo with animation
                  AnimatedBuilder(
                    animation: _logoController,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _logoScale.value,
                        child: Opacity(
                          opacity: _logoOpacity.value,
                          child: _buildLogo(context),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 30),

                  // App name with animation
                  AnimatedBuilder(
                    animation: _textController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _textOpacity.value,
                        child: _buildAppName(context),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // Tagline with animation
                  AnimatedBuilder(
                    animation: _textController,
                    builder: (context, child) {
                      return Opacity(
                        opacity: _textOpacity.value,
                        child: _buildTagline(context),
                      );
                    },
                  ),

                  const SizedBox(height: 50),

                  // Loading indicator with glassmorphic card
                  _buildLoadingIndicator(context),
                ],
              ),
            ),

            // Version info
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: _buildVersionInfo(context),
            ),
          ],
        ),
      ),
    );
  }

  /// Build floating glassmorphic orbs for depth effect
  Widget _buildFloatingOrbs(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        return Stack(
          children: [
            // Large orb - top right (more visible)
            Positioned(
              top: -50 + (_particleController.value * 20),
              right: -30,
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      colorScheme.primary.withValues(alpha: 0.45),
                      colorScheme.primary.withValues(alpha: 0.2),
                      colorScheme.primary.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.3),
                      blurRadius: 50,
                      spreadRadius: 10,
                    ),
                  ],
                ),
              ),
            ),
            // Medium orb - bottom left (more visible)
            Positioned(
              bottom: -30 + (_particleController.value * 15),
              left: -40,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      colorScheme.secondary.withValues(alpha: 0.4),
                      colorScheme.secondary.withValues(alpha: 0.15),
                      colorScheme.secondary.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.secondary.withValues(alpha: 0.25),
                      blurRadius: 40,
                      spreadRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
            // Small orb - center right (more visible)
            Positioned(
              top: MediaQuery.of(context).size.height * 0.4,
              right: 20 + (_particleController.value * 10),
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      colorScheme.tertiary.withValues(alpha: 0.5),
                      colorScheme.tertiary.withValues(alpha: 0.2),
                      colorScheme.tertiary.withValues(alpha: 0.05),
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.tertiary.withValues(alpha: 0.3),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
            // Extra orb - top left for balance
            Positioned(
              top: 80 - (_particleController.value * 12),
              left: 30,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      colorScheme.primary.withValues(alpha: 0.35),
                      colorScheme.secondary.withValues(alpha: 0.15),
                      Colors.transparent,
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.2),
                      blurRadius: 35,
                      spreadRadius: 5,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        return Opacity(
          opacity: _particleOpacity.value * 0.4,
          child: CustomPaint(
            painter: ParticlePainter(_particleController.value),
            size: Size.infinite,
          ),
        );
      },
    );
  }

  Widget _buildLogo(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: 140,
          height: 140,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Enhanced glassmorphic gradient
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.45),
                Colors.white.withValues(alpha: 0.25),
                Colors.white.withValues(alpha: 0.15),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.6),
              width: 3,
            ),
            boxShadow: [
              // Primary color glow
              BoxShadow(
                color: colorScheme.primary.withValues(alpha: 0.5),
                blurRadius: 50,
                spreadRadius: 15,
              ),
              // Inner white highlight
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.3),
                blurRadius: 25,
                spreadRadius: -8,
                offset: const Offset(-8, -8),
              ),
              // Secondary color accent
              BoxShadow(
                color: colorScheme.secondary.withValues(alpha: 0.3),
                blurRadius: 30,
                spreadRadius: 5,
                offset: const Offset(8, 8),
              ),
            ],
          ),
          child: ShaderMask(
            shaderCallback: (bounds) => LinearGradient(
              colors: [
                colorScheme.primary,
                colorScheme.secondary,
                colorScheme.tertiary,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ).createShader(bounds),
            child: const Icon(
              Icons.school,
              size: 70,
              color: Colors.white,
            ),
          ),
        ),
      ),
    )
        .animate()
        .shimmer(duration: 2500.ms, color: Colors.white.withValues(alpha: 0.7))
        .then()
        .scale(duration: 600.ms, curve: Curves.elasticOut);
  }

  Widget _buildAppName(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        colors: [
          colorScheme.primary,
          colorScheme.secondary,
          colorScheme.tertiary,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds),
      child: Text(
        'Flaire',
        style: Theme.of(context).textTheme.headlineLarge?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: 48,
          letterSpacing: 3,
          color: Colors.white,
          shadows: [
            Shadow(
              color: colorScheme.primary.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, 4),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 1000.ms, delay: 500.ms)
        .slideY(begin: 0.3, end: 0, duration: 1000.ms, delay: 500.ms);
  }

  Widget _buildTagline(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.2),
                Colors.white.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Text(
            l10n?.aiPoweredStudyPlatform ?? 'AI-Powered Study Platform',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  letterSpacing: 1.5,
                  color: Colors.white.withValues(alpha: 0.95),
                ),
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 1000.ms, delay: 800.ms)
        .slideY(begin: 0.3, end: 0, duration: 1000.ms, delay: 800.ms);
  }

  Widget _buildLoadingIndicator(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.2),
                Colors.white.withValues(alpha: 0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colorScheme.primary,
                  ),
                  strokeWidth: 2.5,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'Initializing Flaire...',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 500.ms, delay: 1200.ms)
        .scale(duration: 500.ms, delay: 1200.ms);
  }

  Widget _buildVersionInfo(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Text(
      '${l10n?.version ?? 'Version'} 1.0.0',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Colors.white.withValues(alpha: 0.6),
            letterSpacing: 1,
          ),
    ).animate().fadeIn(duration: 1000.ms, delay: 1500.ms);
  }
}

class ParticlePainter extends CustomPainter {
  ParticlePainter(this.animationValue);
  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    // Create multiple layers of floating particles with varying sizes and opacities
    for (int layer = 0; layer < 3; layer++) {
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: 0.08 + (layer * 0.03))
        ..style = PaintingStyle.fill;

      final particleCount = 15 - (layer * 3);
      final baseSize = 2.0 + (layer * 1.5);

      for (int i = 0; i < particleCount; i++) {
        final progress = (i / particleCount.toDouble());
        final xOffset =
            (animationValue * (40 + layer * 20) * (i % 2 == 0 ? 1 : -1));
        final yOffset =
            (animationValue * (25 + layer * 15) * (i % 3 == 0 ? 1 : -1));

        final x = (size.width * progress + xOffset) % size.width;
        final y = (size.height * (1 - progress) +
                yOffset +
                (layer * size.height * 0.2)) %
            size.height;

        // Draw particle with subtle glow
        final glowPaint = Paint()
          ..color = Colors.white.withValues(alpha: 0.03)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

        canvas.drawCircle(
          Offset(x, y),
          baseSize + 4,
          glowPaint,
        );

        canvas.drawCircle(
          Offset(x, y),
          baseSize + (animationValue * 2),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
