import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Skeleton loading widgets for professional loading experience
/// Uses shimmer effect to indicate loading state
class SkeletonLoaders {
  SkeletonLoaders._();

  /// Base shimmer configuration
  static Widget shimmer({
    required Widget child,
    bool enabled = true,
  }) {
    if (!enabled) return child;

    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      period: const Duration(milliseconds: 1500),
      child: child,
    );
  }

  /// Skeleton box (generic placeholder)
  static Widget box({
    double? width,
    double? height,
    BorderRadius? borderRadius,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: borderRadius ?? BorderRadius.circular(8),
      ),
    );
  }

  /// Skeleton text line
  static Widget textLine({
    double width = double.infinity,
    double height = 16,
    BorderRadius? borderRadius,
  }) {
    return box(
      width: width,
      height: height,
      borderRadius: borderRadius ?? BorderRadius.circular(4),
    );
  }

  /// Skeleton circle (for avatars, icons)
  static Widget circle({
    double size = 40,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
    );
  }

  /// Skeleton card
  static Widget card({
    double? width,
    double height = 120,
    EdgeInsets? padding,
    BorderRadius? borderRadius,
  }) {
    return Container(
      width: width,
      height: height,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: borderRadius ?? BorderRadius.circular(12),
      ),
    );
  }
}

/// Skeleton loader for group list items
class GroupListSkeleton extends StatelessWidget {
  final int itemCount;

  const GroupListSkeleton({
    super.key,
    this.itemCount = 5,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: itemCount,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SkeletonLoaders.shimmer(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Group icon
                    SkeletonLoaders.circle(size: 50),
                    const SizedBox(width: 12),
                    // Group info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonLoaders.textLine(
                            width: double.infinity,
                            height: 18,
                          ),
                          const SizedBox(height: 8),
                          SkeletonLoaders.textLine(
                            width: 150,
                            height: 14,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Description
                SkeletonLoaders.textLine(width: double.infinity, height: 12),
                const SizedBox(height: 6),
                SkeletonLoaders.textLine(width: 200, height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton loader for group detail screen
class GroupDetailSkeleton extends StatelessWidget {
  const GroupDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonLoaders.shimmer(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header image
            SkeletonLoaders.box(
              width: double.infinity,
              height: 200,
              borderRadius: BorderRadius.circular(16),
            ),
            const SizedBox(height: 16),

            // Group name
            SkeletonLoaders.textLine(
              width: 250,
              height: 24,
            ),
            const SizedBox(height: 12),

            // Member count & stats
            Row(
              children: [
                SkeletonLoaders.textLine(width: 100, height: 14),
                const SizedBox(width: 16),
                SkeletonLoaders.textLine(width: 80, height: 14),
              ],
            ),
            const SizedBox(height: 16),

            // Description
            SkeletonLoaders.textLine(width: double.infinity, height: 14),
            const SizedBox(height: 8),
            SkeletonLoaders.textLine(width: double.infinity, height: 14),
            const SizedBox(height: 8),
            SkeletonLoaders.textLine(width: 180, height: 14),
            const SizedBox(height: 24),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: SkeletonLoaders.box(
                    height: 48,
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                const SizedBox(width: 12),
                SkeletonLoaders.box(
                  width: 48,
                  height: 48,
                  borderRadius: BorderRadius.circular(24),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Tabs
            Row(
              children: [
                Expanded(
                  child: SkeletonLoaders.textLine(height: 36),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SkeletonLoaders.textLine(height: 36),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SkeletonLoaders.textLine(height: 36),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Content area
            ...List.generate(
              3,
              (index) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SkeletonLoaders.box(
                  width: double.infinity,
                  height: 80,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton loader for member list
class MemberListSkeleton extends StatelessWidget {
  final int itemCount;

  const MemberListSkeleton({
    super.key,
    this.itemCount = 10,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: itemCount,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SkeletonLoaders.shimmer(
          child: Row(
            children: [
              // Avatar
              SkeletonLoaders.circle(size: 48),
              const SizedBox(width: 12),
              // Member info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLoaders.textLine(
                      width: double.infinity,
                      height: 16,
                    ),
                    const SizedBox(height: 6),
                    SkeletonLoaders.textLine(
                      width: 100,
                      height: 12,
                    ),
                  ],
                ),
              ),
              // Role badge
              SkeletonLoaders.box(
                width: 60,
                height: 24,
                borderRadius: BorderRadius.circular(12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton loader for invite list
class InviteListSkeleton extends StatelessWidget {
  final int itemCount;

  const InviteListSkeleton({
    super.key,
    this.itemCount = 5,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: itemCount,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SkeletonLoaders.shimmer(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.grey[300]!,
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Group icon
                    SkeletonLoaders.circle(size: 40),
                    const SizedBox(width: 12),
                    // Group info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonLoaders.textLine(
                            width: double.infinity,
                            height: 16,
                          ),
                          const SizedBox(height: 6),
                          SkeletonLoaders.textLine(
                            width: 120,
                            height: 12,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Inviter info
                SkeletonLoaders.textLine(width: 180, height: 12),
                const SizedBox(height: 16),
                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: SkeletonLoaders.box(
                        height: 40,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SkeletonLoaders.box(
                        height: 40,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton loader for activity feed
class ActivityFeedSkeleton extends StatelessWidget {
  final int itemCount;

  const ActivityFeedSkeleton({
    super.key,
    this.itemCount = 8,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: itemCount,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SkeletonLoaders.shimmer(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              SkeletonLoaders.circle(size: 36),
              const SizedBox(width: 12),
              // Activity info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonLoaders.textLine(
                      width: double.infinity,
                      height: 14,
                    ),
                    const SizedBox(height: 6),
                    SkeletonLoaders.textLine(
                      width: 80,
                      height: 11,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton loader for resource cards
class ResourceCardSkeleton extends StatelessWidget {
  final int itemCount;

  const ResourceCardSkeleton({
    super.key,
    this.itemCount = 6,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.8,
      ),
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      itemBuilder: (context, index) => SkeletonLoaders.shimmer(
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail
              SkeletonLoaders.box(
                width: double.infinity,
                height: 120,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    SkeletonLoaders.textLine(
                      width: double.infinity,
                      height: 14,
                    ),
                    const SizedBox(height: 6),
                    // Type
                    SkeletonLoaders.textLine(
                      width: 80,
                      height: 12,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton loader for chat messages
class ChatMessageSkeleton extends StatelessWidget {
  final int itemCount;

  const ChatMessageSkeleton({
    super.key,
    this.itemCount = 10,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      reverse: true,
      itemCount: itemCount,
      padding: const EdgeInsets.all(16),
      itemBuilder: (context, index) {
        // Alternate between left and right aligned messages
        final isMyMessage = index % 3 == 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment:
                isMyMessage ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMyMessage) ...[
                SkeletonLoaders.shimmer(
                  child: SkeletonLoaders.circle(size: 32),
                ),
                const SizedBox(width: 8),
              ],
              SkeletonLoaders.shimmer(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMyMessage)
                        SkeletonLoaders.textLine(
                          width: 80,
                          height: 12,
                        ),
                      if (!isMyMessage) const SizedBox(height: 6),
                      SkeletonLoaders.textLine(
                        width: 150 + (index % 3) * 30.0,
                        height: 14,
                      ),
                    ],
                  ),
                ),
              ),
              if (isMyMessage) ...[
                const SizedBox(width: 8),
                SkeletonLoaders.shimmer(
                  child: SkeletonLoaders.circle(size: 32),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
