import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:math' as math;

/// Beautiful animated progress indicators
class ProgressIndicators {
  
  /// Animated circular progress indicator
  static Widget circularProgress({
    required double progress,
    double size = 60,
    double strokeWidth = 6,
    Color? color,
    Color? backgroundColor,
    String? label,
    TextStyle? labelStyle,
    BuildContext? context,
  }) {
    final effectiveColor = color ?? (context != null ? Theme.of(context).primaryColor : Colors.blue);
    final effectiveBackgroundColor = backgroundColor ?? (context != null ? Theme.of(context).colorScheme.surfaceContainerHighest : Colors.grey[300]!);
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            children: [
              // Background circle
              CircularProgressIndicator(
                value: 1.0,
                strokeWidth: strokeWidth,
                valueColor: AlwaysStoppedAnimation<Color>(effectiveBackgroundColor),
              ),
              // Progress circle
              CircularProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                strokeWidth: strokeWidth,
                valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
              ),
            ],
          ),
        ).animate()
            .scale(duration: 300.ms, curve: Curves.elasticOut),
        if (label != null) ...[
          const SizedBox(height: 8),
          Text(
            label,
            style: labelStyle ?? (context != null ? Theme.of(context).textTheme.bodyMedium : null),
          ).animate()
              .fadeIn(duration: 500.ms, delay: 200.ms),
        ],
      ],
    );
  }

  /// Animated linear progress indicator
  static Widget linearProgress({
    required double progress,
    double height = 8,
    Color? color,
    Color? backgroundColor,
    String? label,
    TextStyle? labelStyle,
    BuildContext? context,
  }) {
    final effectiveColor = color ?? (context != null ? Theme.of(context).primaryColor : Colors.blue);
    final effectiveBackgroundColor = backgroundColor ?? (context != null ? Theme.of(context).colorScheme.surfaceContainerHighest : Colors.grey[300]!);
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            backgroundColor: effectiveBackgroundColor,
            valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
            minHeight: height,
          ),
        ).animate()
            .custom(
          duration: 800.ms,
          builder: (context, value, child) {
            return LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0) * value,
              backgroundColor: effectiveBackgroundColor,
              valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
              minHeight: height,
            );
          },
        ),
        if (label != null) ...[
          const SizedBox(height: 8),
          Text(
            label,
            style: labelStyle ?? (context != null ? Theme.of(context).textTheme.bodyMedium : null),
          ).animate()
              .fadeIn(duration: 500.ms, delay: 200.ms),
        ],
      ],
    );
  }

  /// Animated dots loading indicator
  static Widget dotsLoading({
    Color? color,
    double dotSize = 8,
    int numberOfDots = 3,
    Duration animationDuration = const Duration(milliseconds: 600),
    Duration delayBetweenDots = const Duration(milliseconds: 150),
    BuildContext? context,
  }) {
    final effectiveColor = color ?? (context != null ? Theme.of(context).primaryColor : Colors.blue);
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(numberOfDots, (index) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: dotSize / 2),
          child: Container(
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: effectiveColor,
              shape: BoxShape.circle,
            ),
          ).animate(
            onPlay: (controller) => controller.repeat(),
            delay: delayBetweenDots * index,
          )
              .scaleXY(
            begin: 0.5,
            end: 1.0,
            duration: animationDuration,
            curve: Curves.easeInOutSine,
          )
              .then(delay: animationDuration)
              .scaleXY(
            begin: 1.0,
            end: 0.5,
            duration: animationDuration,
            curve: Curves.easeInOutSine,
          ),
        );
      }),
    );
  }

  /// Animated pulse indicator
  static Widget pulseIndicator({
    Color? color,
    double size = 40,
    Duration duration = const Duration(milliseconds: 1000),
    BuildContext? context,
  }) {
    final effectiveColor = color ?? (context != null ? Theme.of(context).primaryColor : Colors.blue);
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: effectiveColor,
        shape: BoxShape.circle,
      ),
    ).animate(onPlay: (controller) => controller.repeat(reverse: true))
        .scale(
      begin: const Offset(0.8, 0.8),
      end: const Offset(1.2, 1.2),
      duration: duration,
      curve: Curves.easeInOut,
    )
        .fadeIn(
      duration: duration,
      curve: Curves.easeInOut,
    );
  }

  /// Animated wave indicator
  static Widget waveIndicator({
    Color? color,
    double height = 40,
    int numberOfBars = 5,
    Duration duration = const Duration(milliseconds: 1200),
    BuildContext? context,
  }) {
    final effectiveColor = color ?? (context != null ? Theme.of(context).primaryColor : Colors.blue);
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(numberOfBars, (index) {
        return Container(
          width: 4,
          height: height * (0.3 + (index % 2) * 0.4),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: effectiveColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ).animate(
          onPlay: (controller) => controller.repeat(),
          delay: Duration(milliseconds: (index * 100)),
        )
            .scaleY(
          begin: 0.3,
          end: 1.0,
          duration: duration,
          curve: Curves.easeInOut,
        )
            .then(delay: duration)
            .scaleY(
          begin: 1.0,
          end: 0.3,
          duration: duration,
          curve: Curves.easeInOut,
        );
      }),
    );
  }

  /// Animated rotating indicator
  static Widget rotatingIndicator({
    Color? color,
    double size = 40,
    double strokeWidth = 4,
    Duration duration = const Duration(milliseconds: 1000),
    BuildContext? context,
  }) {
    final effectiveColor = color ?? (context != null ? Theme.of(context).primaryColor : Colors.blue);
    
    return SizedBox(
      width: size,
      height: size,
      child: CircularProgressIndicator(
        strokeWidth: strokeWidth,
        valueColor: AlwaysStoppedAnimation<Color>(effectiveColor),
      ),
    ).animate(onPlay: (controller) => controller.repeat())
        .rotate(duration: duration);
  }

  /// Animated bouncing indicator
  static Widget bouncingIndicator({
    Color? color,
    double size = 40,
    Duration duration = const Duration(milliseconds: 800),
    BuildContext? context,
  }) {
    final effectiveColor = color ?? (context != null ? Theme.of(context).primaryColor : Colors.blue);
    
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: effectiveColor,
        shape: BoxShape.circle,
      ),
    ).animate(onPlay: (controller) => controller.repeat())
        .scale(
      begin: const Offset(0.5, 0.5),
      end: const Offset(1.0, 1.0),
      duration: duration,
      curve: Curves.elasticOut,
    )
        .then(delay: duration)
        .scale(
      begin: const Offset(1.0, 1.0),
      end: const Offset(0.5, 0.5),
      duration: duration,
      curve: Curves.elasticIn,
    );
  }

  /// Animated shimmer indicator
  static Widget shimmerIndicator({
    Color? baseColor,
    Color? highlightColor,
    double width = 200,
    double height = 20,
    Duration duration = const Duration(milliseconds: 1500),
    BuildContext? context,
  }) {
    final effectiveBaseColor = baseColor ?? (context != null ? Theme.of(context).colorScheme.surfaceContainerHighest : Colors.grey[300]!);
    final effectiveHighlightColor = highlightColor ?? (context != null ? Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5) : Colors.grey[100]!);
    
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: effectiveBaseColor,
        borderRadius: BorderRadius.circular(4),
      ),
    ).animate(onPlay: (controller) => controller.repeat())
        .shimmer(
      duration: duration,
      color: effectiveHighlightColor,
    );
  }

  /// Animated progress ring
  static Widget progressRing({
    required double progress,
    double size = 80,
    double strokeWidth = 8,
    Color? color,
    Color? backgroundColor,
    String? centerText,
    TextStyle? textStyle,
    BuildContext? context,
  }) {
    final effectiveColor = color ?? (context != null ? Theme.of(context).primaryColor : Colors.blue);
    final effectiveBackgroundColor = backgroundColor ?? (context != null ? Theme.of(context).colorScheme.surfaceContainerHighest : Colors.grey[300]!);
    
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          // Background ring
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: 1.0,
              strokeWidth: strokeWidth,
              color: effectiveBackgroundColor,
            ),
          ),
          // Progress ring
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress.clamp(0.0, 1.0),
              strokeWidth: strokeWidth,
              color: effectiveColor,
            ),
          ),
          // Center text
          if (centerText != null)
            Center(
              child: Text(
                centerText,
                style: textStyle ?? (context != null ? Theme.of(context).textTheme.titleMedium : null),
              ),
            ),
        ],
      ),
    ).animate()
        .scale(duration: 300.ms, curve: Curves.elasticOut);
  }
}

class _RingPainter extends CustomPainter {

  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
  });
  final double progress;
  final double strokeWidth;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start from top
      2 * math.pi * progress, // Progress arc
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.color != color;
  }
}