import 'package:flutter/material.dart';

/// Shimmer loading effect widget
/// Creates an animated shimmer effect for skeleton loading states
class ShimmerEffect extends StatefulWidget {
  final Widget child;
  final Color baseColor;
  final Color highlightColor;

  const ShimmerEffect({
    super.key,
    required this.child,
    this.baseColor = const Color(0xFF1A2137),
    this.highlightColor = const Color(0xFF2A3147),
  });

  @override
  State<ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<ShimmerEffect>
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

    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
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
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: [
                (_animation.value - 1).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 1).clamp(0.0, 1.0),
              ],
              transform: GradientRotation(_animation.value),
            ).createShader(bounds);
          },
          blendMode: BlendMode.srcIn,
          child: widget.child,
        );
      },
      child: widget.child,
    );
  }
}

/// Skeleton container box for loading states
class SkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SkeletonBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF1A2137),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Marketplace item card skeleton
/// Shows loading state for item cards
class MarketplaceItemCardSkeleton extends StatelessWidget {
  final bool showPreview;

  const MarketplaceItemCardSkeleton({
    super.key,
    this.showPreview = true,
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerEffect(
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1629),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview section
            if (showPreview)
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2137),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                ),
              ),

            // Content section
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header badges
                  Row(
                    children: [
                      const SkeletonBox(
                          width: 70, height: 28, borderRadius: 10),
                      const SizedBox(width: 8),
                      const SkeletonBox(
                          width: 60, height: 28, borderRadius: 10),
                      const Spacer(),
                      const SkeletonBox(
                          width: 80, height: 32, borderRadius: 12),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Title
                  const SkeletonBox(width: double.infinity, height: 24),
                  const SizedBox(height: 8),
                  const SkeletonBox(width: 200, height: 24),

                  const SizedBox(height: 8),

                  // Description
                  const SkeletonBox(width: double.infinity, height: 16),
                  const SizedBox(height: 4),
                  const SkeletonBox(width: 250, height: 16),

                  const SizedBox(height: 12),

                  // Footer
                  Row(
                    children: [
                      const SkeletonBox(width: 80, height: 24, borderRadius: 8),
                      const SizedBox(width: 12),
                      const SkeletonBox(width: 40, height: 20),
                      const SizedBox(width: 12),
                      const SkeletonBox(width: 40, height: 20),
                      const Spacer(),
                      const SkeletonBox(
                          width: 100, height: 24, borderRadius: 8),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2137),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2137),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal item card skeleton for carousels
class HorizontalItemCardSkeleton extends StatelessWidget {
  const HorizontalItemCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerEffect(
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: const Color(0xFF0F1629),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Preview
            Container(
              height: 80,
              decoration: const BoxDecoration(
                color: Color(0xFF1A2137),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
              ),
            ),
            // Content
            const Padding(
              padding: EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 130, height: 14),
                  SizedBox(height: 6),
                  SkeletonBox(width: 100, height: 14),
                  SizedBox(height: 6),
                  SkeletonBox(width: 80, height: 12),
                  SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(width: 50, height: 14),
                      SkeletonBox(width: 40, height: 12),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stats banner skeleton
class StatsBannerSkeleton extends StatelessWidget {
  const StatsBannerSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerEffect(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1629),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: Row(
          children: [
            // LP Balance
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFF1A2137),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 60, height: 12),
                      SizedBox(height: 4),
                      SkeletonBox(width: 80, height: 20),
                    ],
                  ),
                ],
              ),
            ),
            // Divider
            Container(
              height: 40,
              width: 1,
              color: Colors.white.withValues(alpha: 0.1),
            ),
            // Quick stats
            const Expanded(
              flex: 2,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Column(
                    children: [
                      SkeletonBox(width: 40, height: 20),
                      SizedBox(height: 4),
                      SkeletonBox(width: 30, height: 12),
                    ],
                  ),
                  Column(
                    children: [
                      SkeletonBox(width: 40, height: 20),
                      SizedBox(height: 4),
                      SkeletonBox(width: 30, height: 12),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Creator profile header skeleton
class CreatorProfileHeaderSkeleton extends StatelessWidget {
  const CreatorProfileHeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerEffect(
      child: Column(
        children: [
          // Banner
          Container(
            height: 200,
            color: const Color(0xFF1A2137),
          ),
          // Profile info
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF1A2137),
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                ),
                const SizedBox(width: 16),
                // Name and info
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 150, height: 28),
                      SizedBox(height: 8),
                      SkeletonBox(width: 80, height: 24, borderRadius: 20),
                      SizedBox(height: 12),
                      SkeletonBox(width: 120, height: 40, borderRadius: 25),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Stats row
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF0F1629),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    SkeletonBox(width: 24, height: 24),
                    SizedBox(height: 6),
                    SkeletonBox(width: 40, height: 18),
                    SizedBox(height: 2),
                    SkeletonBox(width: 50, height: 12),
                  ],
                ),
                Column(
                  children: [
                    SkeletonBox(width: 24, height: 24),
                    SizedBox(height: 6),
                    SkeletonBox(width: 40, height: 18),
                    SizedBox(height: 2),
                    SkeletonBox(width: 50, height: 12),
                  ],
                ),
                Column(
                  children: [
                    SkeletonBox(width: 24, height: 24),
                    SizedBox(height: 6),
                    SkeletonBox(width: 40, height: 18),
                    SizedBox(height: 2),
                    SkeletonBox(width: 50, height: 12),
                  ],
                ),
                Column(
                  children: [
                    SkeletonBox(width: 24, height: 24),
                    SizedBox(height: 6),
                    SkeletonBox(width: 40, height: 18),
                    SizedBox(height: 2),
                    SkeletonBox(width: 50, height: 12),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bundle card skeleton
class BundleCardSkeleton extends StatelessWidget {
  const BundleCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerEffect(
      child: Container(
        width: 220,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1629),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
          ),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                SkeletonBox(width: 24, height: 24),
                Spacer(),
                SkeletonBox(width: 50, height: 24, borderRadius: 12),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 180, height: 18),
                SizedBox(height: 4),
                SkeletonBox(width: 140, height: 18),
                SizedBox(height: 8),
                Row(
                  children: [
                    SkeletonBox(width: 60, height: 14),
                    SizedBox(width: 12),
                    SkeletonBox(width: 60, height: 16),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// List of item card skeletons
class MarketplaceItemListSkeleton extends StatelessWidget {
  final int count;
  final bool showPreview;

  const MarketplaceItemListSkeleton({
    super.key,
    this.count = 3,
    this.showPreview = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: count,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemBuilder: (context, index) {
        return MarketplaceItemCardSkeleton(showPreview: showPreview);
      },
    );
  }
}

/// Horizontal scroll skeleton for carousels
class HorizontalItemListSkeleton extends StatelessWidget {
  final int count;

  const HorizontalItemListSkeleton({
    super.key,
    this.count = 4,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: count,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          return Padding(
            padding: EdgeInsets.only(right: index < count - 1 ? 12 : 0),
            child: const HorizontalItemCardSkeleton(),
          );
        },
      ),
    );
  }
}
