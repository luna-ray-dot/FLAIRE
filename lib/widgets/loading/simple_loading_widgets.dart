import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// A collection of simple loading widgets that do not require a BuildContext
/// for basic styling, making them suitable for static utility calls.
class SimpleLoadingWidgets {

  /// Simple main loading spinner
  static Widget simpleMainLoader({
    Color color = Colors.blue,
    double size = 40,
    String? message,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(color),
            strokeWidth: 3,
          ),
        ).animate(onPlay: (controller) => controller.repeat())
            .rotate(duration: 1000.ms)
            .then()
            .scale(duration: 200.ms),
        if (message != null) ...[
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(color: Colors.grey[600]),
          ).animate()
              .fadeIn(duration: 500.ms, delay: 200.ms),
        ],
      ],
    );
  }

  /// Simple dots loading animation
  static Widget simpleDotsLoader({
    Color color = Colors.blue,
    double size = 8,
    int numberOfDots = 3,
    Duration animationDuration = const Duration(milliseconds: 600),
    Duration delayBetweenDots = const Duration(milliseconds: 150),
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(numberOfDots, (index) {
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: size / 2),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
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
}