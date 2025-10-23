import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// A collection of skeleton loading widgets to improve user experience
/// while content is being loaded.

class SkeletonLoader extends StatelessWidget {

  const SkeletonLoader({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8.0,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1500),
  });
  final double width;
  final double height;
  final double borderRadius;
  final Color? baseColor;
  final Color? highlightColor;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBaseColor = baseColor ?? theme.colorScheme.surfaceContainerHighest;
    final effectiveHighlightColor = highlightColor ?? theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5);

    return Shimmer.fromColors(
      baseColor: effectiveBaseColor,
      highlightColor: effectiveHighlightColor,
      period: duration,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white, // Shimmer will overlay this color
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

class SkeletonListTile extends StatelessWidget {

  const SkeletonListTile({
    super.key,
    this.height = 70.0,
    this.padding = const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
    this.hasLeading = true,
    this.hasTrailing = false,
    this.leadingSize = 40.0,
    this.trailingSize = 24.0,
  });
  final double height;
  final EdgeInsetsGeometry padding;
  final bool hasLeading;
  final bool hasTrailing;
  final double leadingSize;
  final double trailingSize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            if (hasLeading) ...[
              SkeletonLoader(width: leadingSize, height: leadingSize, borderRadius: leadingSize / 2),
              const SizedBox(width: 16),
            ],
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SkeletonLoader(width: double.infinity, height: 16, borderRadius: 4),
                  SizedBox(height: 8),
                  SkeletonLoader(width: 150, height: 12, borderRadius: 4),
                ],
              ),
            ),
            if (hasTrailing) ...[
              const SizedBox(width: 16),
              SkeletonLoader(width: trailingSize, height: trailingSize, borderRadius: trailingSize / 2),
            ],
          ],
        ),
      ),
    );
  }
}

class SkeletonCard extends StatelessWidget {

  const SkeletonCard({
    super.key,
    this.width = double.infinity,
    this.height = 120,
    this.borderRadius = 16.0,
    this.padding = const EdgeInsets.all(16.0),
  });
  final double width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: SkeletonLoader(
        width: width,
        height: height,
        borderRadius: borderRadius,
      ),
    );
  }
}

class SkeletonText extends StatelessWidget {

  const SkeletonText({
    super.key,
    this.width = double.infinity,
    this.height = 14,
    this.borderRadius = 4.0,
    this.lines = 1,
    this.margin = const EdgeInsets.only(bottom: 8.0),
  });
  final double width;
  final double height;
  final double borderRadius;
  final int lines;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(lines, (index) {
        return Padding(
          padding: margin,
          child: SkeletonLoader(
            width: index == lines - 1 && width == double.infinity ? width * 0.7 : width,
            height: height,
            borderRadius: borderRadius,
          ),
        );
      }),
    );
  }
}

// A full-screen skeleton loader for initial page loads
class FullScreenSkeletonLoader extends StatelessWidget {

  const FullScreenSkeletonLoader({super.key, this.itemCount = 5});
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        children: List.generate(itemCount, (index) => const SkeletonListTile()),
      ),
    );
  }
}