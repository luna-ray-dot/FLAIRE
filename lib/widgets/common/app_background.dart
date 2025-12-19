import 'package:flutter/material.dart';

/// Reusable gradient background widget that provides consistent styling
/// across the entire FLAIRE app.
///
/// This widget applies the same gradient used in the onboarding screen
/// to ensure visual consistency throughout the application.
///
/// Usage:
/// ```dart
/// Scaffold(
///   body: AppBackground(
///     child: YourContent(),
///   ),
/// )
/// ```
class AppBackground extends StatelessWidget {
  final Widget child;

  const AppBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
            Theme.of(context).colorScheme.secondary.withValues(alpha: 0.1),
            Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Extension method to easily wrap any widget with AppBackground
extension AppBackgroundExtension on Widget {
  Widget withAppBackground() {
    return AppBackground(child: this);
  }
}
