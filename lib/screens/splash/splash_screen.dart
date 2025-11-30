// ignore_for_file: duplicate_import
// Restored targeted import for ImageFilter blur usage
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ui/glass_card.dart';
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
    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColor.withValues(alpha: 0.8),
              Theme.of(context).colorScheme.secondary,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Animated background particles
            _buildAnimatedBackground(),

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
                          child: _buildLogo(),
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
                        child: _buildAppName(),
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
                        child: _buildTagline(),
                      );
                    },
                  ),

                  const SizedBox(height: 50),

                  // Loading indicator
                  _buildLoadingIndicator(),
                ],
              ),
            ),

            // Version info
            Positioned(
              bottom: 30,
              left: 0,
              right: 0,
              child: _buildVersionInfo(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedBackground() {
    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        return Opacity(
          opacity: _particleOpacity.value * 0.3,
          child: CustomPaint(
            painter: ParticlePainter(_particleController.value),
            size: Size.infinite,
          ),
        );
      },
    );
  }

  Widget _buildLogo() {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0.3),
                Colors.white.withValues(alpha: 0.1),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.4),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 30,
                spreadRadius: 5,
              ),
            ],
          ),
          child: const Icon(
            Icons.school,
            size: 60,
            color: Colors.white,
          ),
        ),
      ),
    )
        .animate()
        .shimmer(duration: 2000.ms, color: Colors.white.withValues(alpha: 0.5))
        .then()
        .scale(duration: 500.ms, curve: Curves.elasticOut);
  }

  Widget _buildAppName() {
    return Text(
      'Flaire',
      style: glassTextStyle(
        Theme.of(context).textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.bold,
              fontSize: 42,
              letterSpacing: 2,
            ),
        color: Colors.white,
        shadowOpacity: 0.4,
        shadowBlur: 8,
      ),
    )
        .animate()
        .fadeIn(duration: 1000.ms, delay: 500.ms)
        .slideY(begin: 0.3, end: 0, duration: 1000.ms, delay: 500.ms);
  }

  Widget _buildTagline() {
    final l10n = AppLocalizations.of(context);
    return Text(
      l10n?.aiPoweredStudyPlatform ?? 'AI-Powered Study Platform',
      style: glassTextStyle(
        Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w300,
              letterSpacing: 1,
            ),
        color: Colors.white.withValues(alpha: 0.95),
        shadowOpacity: 0.3,
        shadowBlur: 6,
      ),
    )
        .animate()
        .fadeIn(duration: 1000.ms, delay: 800.ms)
        .slideY(begin: 0.3, end: 0, duration: 1000.ms, delay: 800.ms);
  }

  Widget _buildLoadingIndicator() {
    return SizedBox(
      width: 40,
      height: 40,
      child: CircularProgressIndicator(
        valueColor: AlwaysStoppedAnimation<Color>(
          Colors.white.withValues(alpha: 0.8),
        ),
        strokeWidth: 3,
      ),
    )
        .animate()
        .fadeIn(duration: 500.ms, delay: 1200.ms)
        .scale(duration: 500.ms, delay: 1200.ms);
  }

  Widget _buildVersionInfo() {
    final l10n = AppLocalizations.of(context);
    return Text(
      '${l10n?.version ?? 'Version'} 1.0.0',
      textAlign: TextAlign.center,
      style: glassTextStyle(
        Theme.of(context).textTheme.bodySmall,
        color: Colors.white.withValues(alpha: 0.7),
        shadowOpacity: 0.2,
      ),
    ).animate().fadeIn(duration: 1000.ms, delay: 1500.ms);
  }
}

class ParticlePainter extends CustomPainter {
  ParticlePainter(this.animationValue);
  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.fill;

    // Create floating particles
    for (int i = 0; i < 20; i++) {
      final x = (size.width * (i / 20.0) +
              (animationValue * 50 * (i % 2 == 0 ? 1 : -1))) %
          size.width;
      final y = (size.height * (i / 20.0) +
              (animationValue * 30 * (i % 3 == 0 ? 1 : -1))) %
          size.height;

      canvas.drawCircle(
        Offset(x, y),
        2 + (animationValue * 3),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
