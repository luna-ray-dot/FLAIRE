import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';

/// A collection of beautiful loading widgets for different use cases
class LoadingWidgets {
  /// Main loading spinner with custom styling
  static Widget mainLoader({
    String? message,
    Color? color,
    double size = 40,
    BuildContext? context,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              color ??
                  (context != null
                      ? Theme.of(context).primaryColor
                      : Colors.blue),
            ),
            strokeWidth: 3,
          ),
        )
            .animate(onPlay: (controller) => controller.repeat())
            .rotate(duration: 1000.ms)
            .then()
            .scale(duration: 200.ms),
        if (message != null) ...[
          const SizedBox(height: 16),
          Text(
            message,
            style: context != null
                ? Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    )
                : TextStyle(color: Colors.grey[600]),
          ).animate().fadeIn(duration: 500.ms, delay: 200.ms),
        ],
      ],
    );
  }

  /// Dots loading animation
  static Widget dotsLoader({
    Color? color,
    double size = 8,
    int numberOfDots = 3,
    Duration animationDuration = const Duration(milliseconds: 600),
    Duration delayBetweenDots = const Duration(milliseconds: 150),
    BuildContext? context,
  }) {
    final effectiveColor = color ??
        (context != null ? Theme.of(context).primaryColor : Colors.blue);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(numberOfDots, (index) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: size / 2),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: effectiveColor,
              shape: BoxShape.circle,
            ),
          )
              .animate(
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

  /// Shimmer effect for content loading
  static Widget shimmerLoader({
    required Widget child,
    Color? baseColor,
    Color? highlightColor,
    Duration duration = const Duration(milliseconds: 1500),
    BuildContext? context,
  }) {
    final theme = Theme.of(context!);
    final effectiveBaseColor =
        baseColor ?? theme.colorScheme.surfaceContainerHighest;
    final effectiveHighlightColor = highlightColor ??
        theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);

    return Shimmer.fromColors(
      baseColor: effectiveBaseColor,
      highlightColor: effectiveHighlightColor,
      period: duration,
      child: child,
    );
  }

  /// Pulsing effect for attention
  static Widget pulseLoader({
    required Widget child,
    Color? color,
    Duration duration = const Duration(milliseconds: 1000),
    BuildContext? context,
  }) {
    return Animate(
      onPlay: (controller) => controller.repeat(reverse: true),
      effects: [
        ScaleEffect(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1.05, 1.05),
          duration: duration,
          curve: Curves.easeInOut,
        ),
        FadeEffect(
          begin: 0.7,
          end: 1.0,
          duration: duration,
          curve: Curves.easeInOut,
        ),
      ],
      child: child,
    );
  }

  /// Custom animated progress bar
  static Widget animatedProgressBar({
    required double value,
    Color? backgroundColor,
    Color? progressColor,
    double height = 10,
    Duration animationDuration = const Duration(milliseconds: 500),
    BuildContext? context,
  }) {
    final theme = Theme.of(context!);
    final effectiveBackgroundColor =
        backgroundColor ?? theme.colorScheme.surfaceContainerHighest;
    final effectiveProgressColor = progressColor ?? theme.colorScheme.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: value,
        backgroundColor: effectiveBackgroundColor,
        valueColor: AlwaysStoppedAnimation<Color>(effectiveProgressColor),
        minHeight: height,
      ).animate().custom(
            duration: animationDuration,
            builder: (context, value, child) {
              return LinearProgressIndicator(
                value: value,
                backgroundColor: effectiveBackgroundColor,
                valueColor:
                    AlwaysStoppedAnimation<Color>(effectiveProgressColor),
                minHeight: height,
              );
            },
          ),
    );
  }

  /// Animated checkmark for success states
  static Widget animatedCheckmark({
    Color? color,
    double size = 50,
    Duration duration = const Duration(milliseconds: 800),
    BuildContext? context,
  }) {
    final effectiveColor = color ??
        (context != null ? Theme.of(context).primaryColor : Colors.green);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CheckmarkPainter(
          progress: 1.0, // Will be animated
          color: effectiveColor,
        ),
      ),
    ).animate().custom(
          duration: duration,
          builder: (context, value, child) {
            return CustomPaint(
              painter: _CheckmarkPainter(
                progress: value,
                color: effectiveColor,
              ),
            );
          },
        );
  }

  /// Animated error cross for failure states
  static Widget animatedErrorCross({
    Color? color,
    double size = 50,
    Duration duration = const Duration(milliseconds: 800),
    BuildContext? context,
  }) {
    final effectiveColor = color ??
        (context != null ? Theme.of(context).colorScheme.error : Colors.red);

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ErrorCrossPainter(
          progress: 1.0, // Will be animated
          color: effectiveColor,
        ),
      ),
    ).animate().custom(
          duration: duration,
          builder: (context, value, child) {
            return CustomPaint(
              painter: _ErrorCrossPainter(
                progress: value,
                color: effectiveColor,
              ),
            );
          },
        );
  }
}

class _CheckmarkPainter extends CustomPainter {
  _CheckmarkPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    if (progress < 0.5) {
      path.moveTo(size.width * 0.2, size.height * 0.5);
      path.lineTo(size.width * 0.4, size.height * 0.7);
    } else {
      path.moveTo(size.width * 0.2, size.height * 0.5);
      path.lineTo(size.width * 0.4, size.height * 0.7);
      path.lineTo(size.width * 0.8, size.height * 0.3);
    }

    final pathMetrics = path.computeMetrics();
    for (final pathMetric in pathMetrics) {
      final extractPath = pathMetric.extractPath(
        0.0,
        pathMetric.length * progress,
      );
      canvas.drawPath(extractPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _ErrorCrossPainter extends CustomPainter {
  _ErrorCrossPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(size.width * 0.2, size.height * 0.2);
    path.lineTo(size.width * 0.8, size.height * 0.8);
    path.moveTo(size.width * 0.8, size.height * 0.2);
    path.lineTo(size.width * 0.2, size.height * 0.8);

    final pathMetrics = path.computeMetrics();
    for (final pathMetric in pathMetrics) {
      final extractPath = pathMetric.extractPath(
        0.0,
        pathMetric.length * progress,
      );
      canvas.drawPath(extractPath, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ErrorCrossPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
