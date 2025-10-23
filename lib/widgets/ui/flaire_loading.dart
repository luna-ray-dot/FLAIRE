import 'package:flutter/material.dart';
import '../../theme/design_tokens.dart';

/// FLAIRE Loading Component System
/// Beautiful loading indicators, progress bars, and skeleton screens

/// Circular Loading Indicator
class FlaireLoader extends StatelessWidget {
  const FlaireLoader({
    super.key,
    this.size = FlaireLoaderSize.medium,
    this.color,
    this.gradient,
  });

  final FlaireLoaderSize size;
  final Color? color;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final double dimension = _getSize();

    if (gradient != null) {
      return SizedBox(
        width: dimension,
        height: dimension,
        child: CircularProgressIndicator(
          strokeWidth: _getStrokeWidth(),
          valueColor: AlwaysStoppedAnimation<Color>(
            color ?? DesignTokens.primaryBase,
          ),
        ),
      );
    }

    return SizedBox(
      width: dimension,
      height: dimension,
      child: CircularProgressIndicator(
        strokeWidth: _getStrokeWidth(),
        valueColor: AlwaysStoppedAnimation<Color>(
          color ?? DesignTokens.primaryBase,
        ),
      ),
    );
  }

  double _getSize() {
    switch (size) {
      case FlaireLoaderSize.small:
        return 16;
      case FlaireLoaderSize.medium:
        return 24;
      case FlaireLoaderSize.large:
        return 32;
      case FlaireLoaderSize.xlarge:
        return 48;
    }
  }

  double _getStrokeWidth() {
    switch (size) {
      case FlaireLoaderSize.small:
        return 2;
      case FlaireLoaderSize.medium:
        return 3;
      case FlaireLoaderSize.large:
        return 4;
      case FlaireLoaderSize.xlarge:
        return 4;
    }
  }
}

enum FlaireLoaderSize {
  small,
  medium,
  large,
  xlarge,
}

/// Progress Bar
class FlaireProgressBar extends StatelessWidget {
  const FlaireProgressBar({
    super.key,
    required this.value,
    this.gradient,
    this.backgroundColor,
    this.height = 8,
    this.showLabel = false,
  });

  final double value; // 0.0 to 1.0
  final Gradient? gradient;
  final Color? backgroundColor;
  final double height;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLabel) ...[
          Text(
            '${(value * 100).toInt()}%',
            style: const TextStyle(
              fontSize: DesignTokens.fontSizeSm,
              fontWeight: DesignTokens.fontWeightMedium,
              color: DesignTokens.neutral700,
            ),
          ),
          const SizedBox(height: DesignTokens.spaceSm),
        ],
        Container(
          height: height,
          decoration: BoxDecoration(
            color: backgroundColor ?? DesignTokens.neutral200,
            borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
            child: LinearProgressIndicator(
              value: value,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(
                gradient == null
                    ? DesignTokens.primaryBase
                    : Colors.transparent,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Linear Progress Indicator (Indeterminate)
class FlaireLinearLoader extends StatelessWidget {
  const FlaireLinearLoader({
    super.key,
    this.color,
    this.backgroundColor,
    this.height = 4,
  });

  final Color? color;
  final Color? backgroundColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor ?? DesignTokens.neutral200,
        borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
        child: LinearProgressIndicator(
          backgroundColor: Colors.transparent,
          valueColor: AlwaysStoppedAnimation<Color>(
            color ?? DesignTokens.primaryBase,
          ),
        ),
      ),
    );
  }
}

/// Skeleton Loader - For content placeholders
class FlaireSkeleton extends StatefulWidget {
  const FlaireSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  final double width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  State<FlaireSkeleton> createState() => _FlaireSkeletonState();
}

class _FlaireSkeletonState extends State<FlaireSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius ??
                BorderRadius.circular(DesignTokens.radiusMd),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: const [
                DesignTokens.neutral200,
                DesignTokens.neutral100,
                DesignTokens.neutral200,
              ],
              stops: [
                _animation.value - 0.3,
                _animation.value,
                _animation.value + 0.3,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Skeleton List Item
class FlaireSkeletonListItem extends StatelessWidget {
  const FlaireSkeletonListItem({
    super.key,
    this.showAvatar = true,
    this.lines = 2,
  });

  final bool showAvatar;
  final int lines;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(DesignTokens.spaceBase),
      child: Row(
        children: [
          if (showAvatar) ...[
            const FlaireSkeleton(
              width: 48,
              height: 48,
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
            const SizedBox(width: DesignTokens.spaceMd),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FlaireSkeleton(
                  width: double.infinity,
                  height: 16,
                ),
                ...List.generate(
                  lines - 1,
                  (index) => Padding(
                    padding: const EdgeInsets.only(top: DesignTokens.spaceSm),
                    child: FlaireSkeleton(
                      width: double.infinity * (0.8 - index * 0.1),
                      height: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Skeleton Card
class FlaireSkeletonCard extends StatelessWidget {
  const FlaireSkeletonCard({
    super.key,
    this.showImage = true,
    this.lines = 3,
  });

  final bool showImage;
  final int lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(DesignTokens.spaceBase),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(DesignTokens.radiusXl),
        boxShadow: DesignTokens.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showImage)
            const FlaireSkeleton(
              width: double.infinity,
              height: 160,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(DesignTokens.radiusXl),
                topRight: Radius.circular(DesignTokens.radiusXl),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(DesignTokens.spaceBase),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FlaireSkeleton(
                  width: double.infinity,
                  height: 20,
                ),
                ...List.generate(
                  lines,
                  (index) => Padding(
                    padding: const EdgeInsets.only(top: DesignTokens.spaceSm),
                    child: FlaireSkeleton(
                      width: double.infinity * (1.0 - index * 0.15),
                      height: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Shimmer Effect Wrapper
class FlaireShimmer extends StatefulWidget {
  const FlaireShimmer({
    super.key,
    required this.child,
    this.baseColor = DesignTokens.neutral200,
    this.highlightColor = DesignTokens.neutral100,
  });

  final Widget child;
  final Color baseColor;
  final Color highlightColor;

  @override
  State<FlaireShimmer> createState() => _FlaireShimmerState();
}

class _FlaireShimmerState extends State<FlaireShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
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
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: [
                _controller.value - 0.3,
                _controller.value,
                _controller.value + 0.3,
              ],
            ).createShader(bounds);
          },
          child: widget.child,
        );
      },
    );
  }
}

/// Dots Loading Indicator
class FlaireDotsLoader extends StatefulWidget {
  const FlaireDotsLoader({
    super.key,
    this.color,
    this.size = 8.0,
  });

  final Color? color;
  final double size;

  @override
  State<FlaireDotsLoader> createState() => _FlaireDotsLoaderState();
}

class _FlaireDotsLoaderState extends State<FlaireDotsLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final delay = index * 0.2;
            final value = ((_controller.value - delay) % 1.0).clamp(0.0, 1.0);
            final scale = 0.5 + (0.5 * (1 - (value - 0.5).abs() * 2));

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: widget.size * 0.25),
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.color ?? DesignTokens.primaryBase,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

/// Loading Overlay - Full screen
class FlaireLoadingOverlay extends StatelessWidget {
  const FlaireLoadingOverlay({
    super.key,
    this.message,
    this.showProgress = false,
    this.progress,
  });

  final String? message;
  final bool showProgress;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(DesignTokens.spaceLg),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DesignTokens.radiusXl),
            boxShadow: DesignTokens.shadowXl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showProgress && progress != null)
                SizedBox(
                  width: 120,
                  child: FlaireProgressBar(
                    value: progress!,
                    showLabel: true,
                  ),
                )
              else
                const FlaireLoader(size: FlaireLoaderSize.large),
              if (message != null) ...[
                const SizedBox(height: DesignTokens.spaceBase),
                Text(
                  message!,
                  style: const TextStyle(
                    fontSize: DesignTokens.fontSizeBase,
                    fontWeight: DesignTokens.fontWeightMedium,
                    color: DesignTokens.neutral700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Refresh Indicator (Pull to refresh)
class FlaireRefreshIndicator extends StatelessWidget {
  const FlaireRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: color ?? DesignTokens.primaryBase,
      backgroundColor: Colors.white,
      strokeWidth: 3,
      child: child,
    );
  }
}

/// Pulsing Loader - Animated circle
class FlairePulseLoader extends StatefulWidget {
  const FlairePulseLoader({
    super.key,
    this.color,
    this.size = 48.0,
  });

  final Color? color;
  final double size;

  @override
  State<FlairePulseLoader> createState() => _FlairePulseLoaderState();
}

class _FlairePulseLoaderState extends State<FlairePulseLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat();
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.3).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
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
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: widget.color ?? DesignTokens.primaryBase,
                shape: BoxShape.circle,
              ),
            ),
          ),
        );
      },
    );
  }
}
