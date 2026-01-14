import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../theme/design_tokens.dart';

/// Enhanced Shimmer/Skeleton Loading Components
/// Provides polished loading states that match content structure

/// Generic shimmer wrapper
class FlaireShimmer extends StatelessWidget {
  const FlaireShimmer({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
    this.enabled = true,
  });

  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Shimmer.fromColors(
      baseColor:
          baseColor ?? (isDark ? Colors.grey.shade800 : Colors.grey.shade300),
      highlightColor: highlightColor ??
          (isDark ? Colors.grey.shade700 : Colors.grey.shade100),
      child: child,
    );
  }
}

/// Skeleton box placeholder
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = 8,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Skeleton circle placeholder (for avatars)
class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({
    super.key,
    this.size = 48,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Card skeleton loader
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({
    super.key,
    this.height = 120,
    this.padding = const EdgeInsets.all(16),
  });

  final double height;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: Container(
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Row(
              children: [
                SkeletonCircle(size: 40),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 120, height: 14),
                      SizedBox(height: 8),
                      SkeletonBox(width: 80, height: 12),
                    ],
                  ),
                ),
              ],
            ),
            Spacer(),
            SkeletonBox(height: 12),
            SizedBox(height: 8),
            SkeletonBox(width: 200, height: 12),
          ],
        ),
      ),
    );
  }
}

/// List item skeleton
class SkeletonListItem extends StatelessWidget {
  const SkeletonListItem({
    super.key,
    this.hasAvatar = true,
    this.hasSubtitle = true,
    this.hasTrailing = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final bool hasAvatar;
  final bool hasSubtitle;
  final bool hasTrailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (hasAvatar) ...[
              const SkeletonCircle(size: 48),
              const SizedBox(width: 16),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(height: 16),
                  if (hasSubtitle) ...[
                    const SizedBox(height: 8),
                    SkeletonBox(width: 150, height: 12),
                  ],
                ],
              ),
            ),
            if (hasTrailing) ...[
              const SizedBox(width: 16),
              SkeletonBox(width: 60, height: 24, borderRadius: 12),
            ],
          ],
        ),
      ),
    );
  }
}

/// Flashcard skeleton
class SkeletonFlashcard extends StatelessWidget {
  const SkeletonFlashcard({super.key});

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: Container(
        height: 200,
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            SkeletonBox(width: 200, height: 20),
            SizedBox(height: 16),
            SkeletonBox(height: 14),
            SizedBox(height: 8),
            SkeletonBox(width: 180, height: 14),
            SizedBox(height: 8),
            SkeletonBox(width: 160, height: 14),
          ],
        ),
      ),
    );
  }
}

/// Course card skeleton
class SkeletonCourseCard extends StatelessWidget {
  const SkeletonCourseCard({super.key});

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: Container(
        width: 280,
        height: 180,
        margin: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 100,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonBox(width: 180, height: 16),
                  SizedBox(height: 8),
                  SkeletonBox(width: 120, height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chat message skeleton
class SkeletonChatMessage extends StatelessWidget {
  const SkeletonChatMessage({
    super.key,
    this.isMe = false,
  });

  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          mainAxisAlignment:
              isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) ...[
              const SkeletonCircle(size: 32),
              const SizedBox(width: 8),
            ],
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.65,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isMe ? DesignTokens.primaryBase : Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonBox(width: 150, height: 14),
                  SizedBox(height: 6),
                  SkeletonBox(width: 100, height: 14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dashboard stats skeleton
class SkeletonDashboardStats extends StatelessWidget {
  const SkeletonDashboardStats({super.key});

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(
          4,
          (index) => Column(
            children: const [
              SkeletonCircle(size: 56),
              SizedBox(height: 8),
              SkeletonBox(width: 50, height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// Profile skeleton
class SkeletonProfile extends StatelessWidget {
  const SkeletonProfile({super.key});

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: Column(
        children: [
          const SkeletonCircle(size: 100),
          const SizedBox(height: 16),
          SkeletonBox(width: 150, height: 20),
          const SizedBox(height: 8),
          SkeletonBox(width: 100, height: 14),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(
              3,
              (index) => Column(
                children: const [
                  SkeletonBox(width: 40, height: 20),
                  SizedBox(height: 4),
                  SkeletonBox(width: 60, height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grid skeleton (for media galleries, etc.)
class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({
    super.key,
    this.crossAxisCount = 3,
    this.itemCount = 9,
    this.spacing = 4,
    this.aspectRatio = 1.0,
  });

  final int crossAxisCount;
  final int itemCount;
  final double spacing;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: spacing,
          mainAxisSpacing: spacing,
          childAspectRatio: aspectRatio,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(8),
            ),
          );
        },
      ),
    );
  }
}

/// Full page loading skeleton with customizable sections
class SkeletonPage extends StatelessWidget {
  const SkeletonPage({
    super.key,
    this.hasAppBar = true,
    this.hasHeader = true,
    this.listItemCount = 5,
  });

  final bool hasAppBar;
  final bool hasHeader;
  final int listItemCount;

  @override
  Widget build(BuildContext context) {
    return FlaireShimmer(
      child: Column(
        children: [
          if (hasAppBar)
            Container(
              height: 56,
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: const [
                  SkeletonBox(width: 24, height: 24),
                  SizedBox(width: 16),
                  SkeletonBox(width: 120, height: 20),
                  Spacer(),
                  SkeletonBox(width: 24, height: 24),
                ],
              ),
            ),
          if (hasHeader)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  SkeletonBox(width: 200, height: 24),
                  SizedBox(height: 8),
                  SkeletonBox(height: 14),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: listItemCount,
              itemBuilder: (context, index) => const SkeletonListItem(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Typing indicator skeleton (for AI responses)
class SkeletonTypingIndicator extends StatefulWidget {
  const SkeletonTypingIndicator({super.key});

  @override
  State<SkeletonTypingIndicator> createState() =>
      _SkeletonTypingIndicatorState();
}

class _SkeletonTypingIndicatorState extends State<SkeletonTypingIndicator>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      3,
      (index) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      ),
    );

    _animations = _controllers.map((controller) {
      return Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeInOut),
      );
    }).toList();

    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 200), () {
        if (mounted) {
          _controllers[i].repeat(reverse: true);
        }
      });
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        return AnimatedBuilder(
          animation: _animations[index],
          builder: (context, child) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: DesignTokens.primaryBase
                    .withValues(alpha: 0.3 + (_animations[index].value * 0.7)),
                shape: BoxShape.circle,
              ),
            );
          },
        );
      }),
    );
  }
}

/// Convenience class for creating skeleton loaders
/// Provides static methods for common skeleton patterns
class SkeletonLoaders {
  SkeletonLoaders._(); // Private constructor

  /// Card list skeleton loader
  static Widget cardList({int itemCount = 5}) {
    return ListView.builder(
      itemCount: itemCount,
      padding: const EdgeInsets.all(DesignTokens.space4),
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: DesignTokens.space3),
        child: FlaireShimmer(
          child: SkeletonCard(height: 100),
        ),
      ),
    );
  }

  /// Grid skeleton loader
  static Widget grid({int itemCount = 6, int crossAxisCount = 2}) {
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: DesignTokens.space3,
        mainAxisSpacing: DesignTokens.space3,
      ),
      itemCount: itemCount,
      padding: const EdgeInsets.all(DesignTokens.space4),
      itemBuilder: (context, index) => FlaireShimmer(
        child: SkeletonCard(height: 120),
      ),
    );
  }

  /// List tile skeleton loader
  static Widget listTile({int itemCount = 5}) {
    return ListView.builder(
      itemCount: itemCount,
      padding: const EdgeInsets.all(DesignTokens.space4),
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: DesignTokens.space2),
        child: FlaireShimmer(
          child: SkeletonBox(height: 72, width: double.infinity),
        ),
      ),
    );
  }

  /// Dashboard stats skeleton
  static Widget dashboardStats() {
    return FlaireShimmer(
      child: Column(
        children: [
          SkeletonCard(height: 80),
          const SizedBox(height: DesignTokens.space3),
          Row(
            children: [
              Expanded(child: SkeletonCard(height: 60)),
              const SizedBox(width: DesignTokens.space3),
              Expanded(child: SkeletonCard(height: 60)),
            ],
          ),
        ],
      ),
    );
  }

  /// Profile skeleton
  static Widget profile() {
    return FlaireShimmer(
      child: Column(
        children: const [
          SkeletonCircle(size: 80),
          SizedBox(height: DesignTokens.space4),
          SkeletonBox(height: 24, width: 150),
          SizedBox(height: DesignTokens.space2),
          SkeletonBox(height: 16, width: 200),
        ],
      ),
    );
  }
}
