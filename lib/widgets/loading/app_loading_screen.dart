import 'package:flutter/material.dart';
import 'dart:ui';
import '../../theme/app_theme.dart';

/// App loading screen with glassmorphic UI and customizable message
/// Features floating orbs, gradient background, and smooth animations
class AppLoadingScreen extends StatefulWidget {
  const AppLoadingScreen({
    super.key,
    required this.message,
    this.onRetry,
    this.showProgress = true,
  });
  final String message;
  final VoidCallback? onRetry;
  final bool showProgress;

  @override
  State<AppLoadingScreen> createState() => _AppLoadingScreenState();
}

class _AppLoadingScreenState extends State<AppLoadingScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _particleController;
  late AnimationController _rotationController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Main entrance animation
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    // Floating particles animation
    _particleController = AnimationController(
      duration: const Duration(milliseconds: 3000),
      vsync: this,
    )..repeat(reverse: true);

    // 3D rotation animation for logo
    _rotationController = AnimationController(
      duration: const Duration(milliseconds: 4000),
      vsync: this,
    )..repeat();

    // Pulsing glow animation
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _rotationController,
      curve: Curves.linear,
    ));

    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _particleController.dispose();
    _rotationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          // 🎨 Rich gradient background matching splash/onboarding theme
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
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
            // Floating glassmorphic orbs for depth
            _buildFloatingOrbs(context),

            // 3D Parallax layers
            _build3DParallaxLayers(context),

            // Main content
            SafeArea(
              child: Center(
                child: AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return FadeTransition(
                      opacity: _fadeAnimation,
                      child: ScaleTransition(
                        scale: _scaleAnimation,
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Glassmorphic Logo Container
                              _buildGlassmorphicLogo(context),

                              const SizedBox(height: AppTheme.spacingXXL),

                              // App Name with gradient
                              _buildAppName(context),

                              const SizedBox(height: AppTheme.spacingS),

                              // Tagline
                              _buildTagline(context),

                              const SizedBox(height: AppTheme.spacingXXL * 1.5),

                              // Loading Indicator in glassmorphic card
                              if (widget.showProgress) ...[
                                _buildLoadingIndicator(context),
                                const SizedBox(height: AppTheme.spacingXL),
                              ],

                              // Message
                              _buildMessage(context),

                              // Retry Button
                              if (widget.onRetry != null) ...[
                                const SizedBox(height: AppTheme.spacingXXL),
                                _buildRetryButton(context),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build 3D parallax floating elements
  Widget _build3DParallaxLayers(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        return Stack(
          children: [
            // Floating ring 1 - top left with 3D depth
            Positioned(
              top: 100 + (_particleController.value * 30),
              left: 30 - (_particleController.value * 15),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.002) // Perspective
                  ..rotateZ(_particleController.value * 0.5)
                  ..rotateY(_particleController.value * 0.3),
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.3),
                      width: 2,
                    ),
                    gradient: RadialGradient(
                      colors: [
                        Colors.transparent,
                        colorScheme.primary.withValues(alpha: 0.1),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Floating ring 2 - bottom right
            Positioned(
              bottom: 150 - (_particleController.value * 25),
              right: 40 + (_particleController.value * 20),
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateZ(-_particleController.value * 0.4)
                  ..rotateX(_particleController.value * 0.4),
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colorScheme.secondary.withValues(alpha: 0.3),
                      width: 2,
                    ),
                    gradient: RadialGradient(
                      colors: [
                        Colors.transparent,
                        colorScheme.secondary.withValues(alpha: 0.15),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Floating diamond - middle left
            Positioned(
              top: MediaQuery.of(context).size.height * 0.4 -
                  (_particleController.value * 20),
              left: 50,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.003)
                  ..rotateZ(_particleController.value * 3.14159)
                  ..rotateY(_particleController.value * 0.5),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colorScheme.tertiary.withValues(alpha: 0.4),
                        colorScheme.tertiary.withValues(alpha: 0.1),
                      ],
                    ),
                    border: Border.all(
                      color: colorScheme.tertiary.withValues(alpha: 0.4),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.tertiary.withValues(alpha: 0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Floating square - top right
            Positioned(
              top: 200 + (_particleController.value * 15),
              right: 60,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.002)
                  ..rotateZ(-_particleController.value * 0.6)
                  ..rotateX(_particleController.value * 0.3),
                child: Container(
                  width: 35,
                  height: 35,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: LinearGradient(
                      colors: [
                        colorScheme.primary.withValues(alpha: 0.35),
                        colorScheme.primary.withValues(alpha: 0.15),
                      ],
                    ),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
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
            // Large orb - top right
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
            // Medium orb - bottom left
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
                      colorScheme.secondary.withValues(alpha: 0.2),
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
            // Small orb - middle right
            Positioned(
              top: MediaQuery.of(context).size.height * 0.3 -
                  (_particleController.value * 10),
              right: 20,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      colorScheme.tertiary.withValues(alpha: 0.35),
                      colorScheme.tertiary.withValues(alpha: 0.15),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Build glassmorphic logo container with 3D animation
  Widget _buildGlassmorphicLogo(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: Listenable.merge([_rotationController, _pulseController]),
      builder: (context, child) {
        // Calculate 3D rotation angles
        final rotationValue =
            _rotationAnimation.value * 2 * 3.14159; // Full rotation
        final tiltX = 0.3 * (_particleController.value - 0.5);
        final tiltY = 0.2 * (_particleController.value - 0.5);

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // Perspective
            ..rotateY(tiltX)
            ..rotateX(tiltY)
            ..scale(_pulseAnimation.value),
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                // Animated pulsing glow
                BoxShadow(
                  color: colorScheme.primary.withValues(
                    alpha: 0.6 * _pulseAnimation.value,
                  ),
                  blurRadius: 60 * _pulseAnimation.value,
                  spreadRadius: 20 * _pulseAnimation.value,
                ),
                // Secondary glow layer
                BoxShadow(
                  color: colorScheme.secondary.withValues(
                    alpha: 0.4 * _pulseAnimation.value,
                  ),
                  blurRadius: 40 * _pulseAnimation.value,
                  spreadRadius: 10 * _pulseAnimation.value,
                ),
              ],
            ),
            child: ClipOval(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    // Enhanced glassmorphic gradient with depth
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.5),
                        Colors.white.withValues(alpha: 0.3),
                        Colors.white.withValues(alpha: 0.2),
                        Colors.white.withValues(alpha: 0.1),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.7),
                      width: 3,
                    ),
                    boxShadow: [
                      // Inner highlight for 3D depth
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.4),
                        blurRadius: 30,
                        spreadRadius: -10,
                        offset: const Offset(-10, -10),
                      ),
                      // Shadow for depth
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 30,
                        spreadRadius: -5,
                        offset: const Offset(10, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Rotating gradient overlay
                      Transform.rotate(
                        angle: rotationValue,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SweepGradient(
                              colors: [
                                colorScheme.primary.withValues(alpha: 0.3),
                                colorScheme.secondary.withValues(alpha: 0.3),
                                colorScheme.tertiary.withValues(alpha: 0.3),
                                colorScheme.primary.withValues(alpha: 0.3),
                              ],
                              stops: const [0.0, 0.33, 0.66, 1.0],
                            ),
                          ),
                        ),
                      ),
                      // Icon with gradient shader
                      ShaderMask(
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
                          size: 80,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Build app name with 3D gradient shader and depth effect
  Widget _buildAppName(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _particleController,
      builder: (context, child) {
        // Subtle 3D tilt based on particle animation
        final tiltValue = (_particleController.value - 0.5) * 0.05;

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001) // Perspective
            ..rotateX(tiltValue)
            ..rotateY(tiltValue * 0.5),
          child: Stack(
            children: [
              // Shadow layer for 3D depth (back layer)
              Transform.translate(
                offset: const Offset(4, 4),
                child: ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.5),
                      Colors.black.withValues(alpha: 0.3),
                      Colors.black.withValues(alpha: 0.2),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: Text(
                    'Flaire',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 52,
                          letterSpacing: 2,
                          color: Colors.white,
                        ),
                  ),
                ),
              ),
              // Mid layer for depth
              Transform.translate(
                offset: const Offset(2, 2),
                child: ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [
                      colorScheme.primary.withValues(alpha: 0.6),
                      colorScheme.secondary.withValues(alpha: 0.6),
                      colorScheme.tertiary.withValues(alpha: 0.6),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: Text(
                    'Flaire',
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 52,
                          letterSpacing: 2,
                          color: Colors.white,
                        ),
                  ),
                ),
              ),
              // Front layer with full color
              ShaderMask(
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
                    fontSize: 52,
                    letterSpacing: 2,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: colorScheme.primary.withValues(alpha: 0.6),
                        blurRadius: 30,
                        offset: const Offset(0, 5),
                      ),
                      Shadow(
                        color: Colors.white.withValues(alpha: 0.4),
                        blurRadius: 10,
                        offset: const Offset(-2, -2),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Build tagline text
  Widget _buildTagline(BuildContext context) {
    return Text(
      'AI-Powered Study Platform',
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: Colors.white.withValues(alpha: 0.9),
        fontWeight: FontWeight.w500,
        letterSpacing: 1.2,
        shadows: [
          Shadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }

  /// Build glassmorphic loading indicator with 3D animation
  Widget _buildLoadingIndicator(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(_particleController.value * 0.2)
            ..scale(_pulseAnimation.value * 0.95 + 0.05),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusXL),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
              child: Container(
                padding: const EdgeInsets.all(AppTheme.spacingXL),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.3),
                      Colors.white.withValues(alpha: 0.2),
                      Colors.white.withValues(alpha: 0.1),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusXL),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.4),
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 30,
                      offset: const Offset(0, 15),
                    ),
                    BoxShadow(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.3 * _pulseAnimation.value),
                      blurRadius: 40 * _pulseAnimation.value,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Outer ring with gradient
                    SizedBox(
                      width: 50,
                      height: 50,
                      child: CircularProgressIndicator(
                        strokeWidth: 4,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ),
                    // Inner spinning indicator
                    const SizedBox(
                      width: 40,
                      height: 40,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Build message text
  Widget _buildMessage(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spacingXXL,
      ),
      child: Text(
        widget.message,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: Colors.white.withValues(alpha: 0.9),
          fontWeight: FontWeight.w500,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  /// Build glassmorphic retry button
  Widget _buildRetryButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusL),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.3),
                Colors.white.withValues(alpha: 0.2),
              ],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusL),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.4),
              width: 2,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onRetry,
              borderRadius: BorderRadius.circular(AppTheme.radiusL),
              splashColor: colorScheme.primary.withValues(alpha: 0.3),
              highlightColor: Colors.white.withValues(alpha: 0.2),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingXXL,
                  vertical: AppTheme.spacingL,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.refresh_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: AppTheme.spacingM),
                    Text(
                      'Retry',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
