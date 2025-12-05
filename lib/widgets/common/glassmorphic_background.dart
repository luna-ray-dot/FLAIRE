import 'package:flutter/material.dart';

/// Reusable glassmorphic background widget matching onboarding theme
/// Dark, elegant background with subtle color hints
class GlassmorphicBackground extends StatelessWidget {
  final Widget child;
  final double opacityLevel;

  const GlassmorphicBackground({
    super.key,
    required this.child,
    this.opacityLevel = 0.1,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context)
                .colorScheme
                .primary
                .withValues(alpha: opacityLevel),
            Theme.of(context)
                .colorScheme
                .secondary
                .withValues(alpha: opacityLevel),
            Theme.of(context)
                .colorScheme
                .tertiary
                .withValues(alpha: opacityLevel),
          ],
        ),
      ),
      child: child,
    );
  }
}

/// Fixed background for screens with scrolling content
/// Prevents background glitches during scroll/refresh
class GlassmorphicScrollableScreen extends StatelessWidget {
  final Widget child;
  final double opacityLevel;

  const GlassmorphicScrollableScreen({
    super.key,
    required this.child,
    this.opacityLevel = 0.1,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Fixed background
        GlassmorphicBackground(
          opacityLevel: opacityLevel,
          child: const SizedBox.expand(),
        ),
        // Transparent scaffold with content
        child,
      ],
    );
  }
}
