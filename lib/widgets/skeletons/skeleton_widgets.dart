import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../theme/design_tokens.dart';

/// Comprehensive skeleton loading widgets for all list screens
///
/// Provides beautiful loading states using shimmer effect.
/// Replaces CircularProgressIndicator throughout the app.

/// Base skeleton container with shimmer effect
class SkeletonContainer extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;
  final EdgeInsets? margin;

  const SkeletonContainer({
    super.key,
    this.width,
    this.height,
    this.borderRadius = DesignTokens.radiusMD,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: DesignTokens.neutral200,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Skeleton for flashcard list item
class FlashcardListSkeleton extends StatelessWidget {
  final int itemCount;

  const FlashcardListSkeleton({super.key, this.itemCount = 5});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        itemBuilder: (context, index) => Card(
          margin: const EdgeInsets.symmetric(
            horizontal: DesignTokens.space4,
            vertical: DesignTokens.space2,
          ),
          child: Padding(
            padding: const EdgeInsets.all(DesignTokens.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SkeletonContainer(
                      width: 40,
                      height: 40,
                      borderRadius: DesignTokens.radiusFull,
                    ),
                    const SizedBox(width: DesignTokens.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonContainer(
                            width: double.infinity,
                            height: 16,
                            borderRadius: DesignTokens.radiusSM,
                          ),
                          const SizedBox(height: DesignTokens.space2),
                          SkeletonContainer(
                            width: 150,
                            height: 12,
                            borderRadius: DesignTokens.radiusSM,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DesignTokens.space3),
                SkeletonContainer(
                  width: double.infinity,
                  height: 60,
                  borderRadius: DesignTokens.radiusMD,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton for study session list
class StudySessionSkeleton extends StatelessWidget {
  final int itemCount;

  const StudySessionSkeleton({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        itemBuilder: (context, index) => Card(
          margin: const EdgeInsets.all(DesignTokens.space3),
          child: Padding(
            padding: const EdgeInsets.all(DesignTokens.space4),
            child: Row(
              children: [
                SkeletonContainer(
                  width: 60,
                  height: 60,
                  borderRadius: DesignTokens.radiusMD,
                ),
                const SizedBox(width: DesignTokens.space4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonContainer(
                        width: double.infinity,
                        height: 18,
                        borderRadius: DesignTokens.radiusSM,
                      ),
                      const SizedBox(height: DesignTokens.space2),
                      SkeletonContainer(
                        width: 120,
                        height: 14,
                        borderRadius: DesignTokens.radiusSM,
                      ),
                      const SizedBox(height: DesignTokens.space2),
                      SkeletonContainer(
                        width: 80,
                        height: 12,
                        borderRadius: DesignTokens.radiusSM,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton for group chat list
class GroupChatSkeleton extends StatelessWidget {
  final int itemCount;

  const GroupChatSkeleton({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        itemBuilder: (context, index) => ListTile(
          leading: const SkeletonContainer(
            width: 50,
            height: 50,
            borderRadius: DesignTokens.radiusFull,
          ),
          title: SkeletonContainer(
            width: double.infinity,
            height: 16,
            borderRadius: DesignTokens.radiusSM,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: DesignTokens.space2),
            child: SkeletonContainer(
              width: 200,
              height: 14,
              borderRadius: DesignTokens.radiusSM,
            ),
          ),
          trailing: SkeletonContainer(
            width: 40,
            height: 20,
            borderRadius: DesignTokens.radiusSM,
          ),
        ),
      ),
    );
  }
}

/// Skeleton for leaderboard
class LeaderboardSkeleton extends StatelessWidget {
  final int itemCount;

  const LeaderboardSkeleton({super.key, this.itemCount = 10});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        itemBuilder: (context, index) => Container(
          margin: const EdgeInsets.symmetric(
            horizontal: DesignTokens.space4,
            vertical: DesignTokens.space2,
          ),
          padding: const EdgeInsets.all(DesignTokens.space3),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
            boxShadow: [DesignTokens.shadowSM],
          ),
          child: Row(
            children: [
              SkeletonContainer(
                width: 30,
                height: 30,
                borderRadius: DesignTokens.radiusSM,
              ),
              const SizedBox(width: DesignTokens.space3),
              SkeletonContainer(
                width: 40,
                height: 40,
                borderRadius: DesignTokens.radiusFull,
              ),
              const SizedBox(width: DesignTokens.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonContainer(
                      width: double.infinity,
                      height: 16,
                      borderRadius: DesignTokens.radiusSM,
                    ),
                    const SizedBox(height: DesignTokens.space1),
                    SkeletonContainer(
                      width: 100,
                      height: 12,
                      borderRadius: DesignTokens.radiusSM,
                    ),
                  ],
                ),
              ),
              SkeletonContainer(
                width: 60,
                height: 24,
                borderRadius: DesignTokens.radiusSM,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton for dashboard stats cards
class DashboardStatsSkeleton extends StatelessWidget {
  const DashboardStatsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: DesignTokens.space3,
        crossAxisSpacing: DesignTokens.space3,
        padding: const EdgeInsets.all(DesignTokens.space4),
        children: List.generate(
          4,
          (index) => Container(
            padding: const EdgeInsets.all(DesignTokens.space4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(DesignTokens.radiusLG),
              boxShadow: [DesignTokens.shadowMD],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SkeletonContainer(
                  width: 40,
                  height: 40,
                  borderRadius: DesignTokens.radiusSM,
                ),
                const SizedBox(height: DesignTokens.space3),
                SkeletonContainer(
                  width: 80,
                  height: 24,
                  borderRadius: DesignTokens.radiusSM,
                ),
                const SizedBox(height: DesignTokens.space2),
                SkeletonContainer(
                  width: 60,
                  height: 14,
                  borderRadius: DesignTokens.radiusSM,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton for profile screen
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: Column(
        children: [
          const SizedBox(height: DesignTokens.space8),
          const SkeletonContainer(
            width: 100,
            height: 100,
            borderRadius: DesignTokens.radiusFull,
          ),
          const SizedBox(height: DesignTokens.space4),
          SkeletonContainer(
            width: 150,
            height: 24,
            borderRadius: DesignTokens.radiusSM,
          ),
          const SizedBox(height: DesignTokens.space2),
          SkeletonContainer(
            width: 100,
            height: 16,
            borderRadius: DesignTokens.radiusSM,
          ),
          const SizedBox(height: DesignTokens.space8),
          ...List.generate(
            5,
            (index) => Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DesignTokens.space4,
                vertical: DesignTokens.space2,
              ),
              child: SkeletonContainer(
                width: double.infinity,
                height: 50,
                borderRadius: DesignTokens.radiusMD,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Generic grid skeleton
class GridSkeleton extends StatelessWidget {
  final int itemCount;
  final int crossAxisCount;

  const GridSkeleton({
    super.key,
    this.itemCount = 6,
    this.crossAxisCount = 2,
  });

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: DesignTokens.space3,
          crossAxisSpacing: DesignTokens.space3,
          childAspectRatio: 1,
        ),
        padding: const EdgeInsets.all(DesignTokens.space4),
        itemCount: itemCount,
        itemBuilder: (context, index) => SkeletonContainer(
          width: double.infinity,
          height: double.infinity,
          borderRadius: DesignTokens.radiusLG,
        ),
      ),
    );
  }
}

/// Skeleton for search results
class SearchResultsSkeleton extends StatelessWidget {
  final int itemCount;

  const SearchResultsSkeleton({super.key, this.itemCount = 5});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (context, index) => const Divider(),
        itemBuilder: (context, index) => ListTile(
          leading: const SkeletonContainer(
            width: 40,
            height: 40,
            borderRadius: DesignTokens.radiusMD,
          ),
          title: SkeletonContainer(
            width: double.infinity,
            height: 16,
            borderRadius: DesignTokens.radiusSM,
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: DesignTokens.space2),
            child: SkeletonContainer(
              width: 200,
              height: 14,
              borderRadius: DesignTokens.radiusSM,
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton for detail screen with image
class DetailScreenSkeleton extends StatelessWidget {
  const DetailScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: DesignTokens.neutral200,
      highlightColor: DesignTokens.neutral100,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonContainer(
              width: double.infinity,
              height: 200,
              borderRadius: DesignTokens.radiusNone,
            ),
            Padding(
              padding: const EdgeInsets.all(DesignTokens.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonContainer(
                    width: double.infinity,
                    height: 28,
                    borderRadius: DesignTokens.radiusSM,
                  ),
                  const SizedBox(height: DesignTokens.space3),
                  SkeletonContainer(
                    width: 150,
                    height: 16,
                    borderRadius: DesignTokens.radiusSM,
                  ),
                  const SizedBox(height: DesignTokens.space6),
                  ...List.generate(
                    5,
                    (index) => Padding(
                      padding:
                          const EdgeInsets.only(bottom: DesignTokens.space2),
                      child: SkeletonContainer(
                        width: double.infinity,
                        height: 14,
                        borderRadius: DesignTokens.radiusSM,
                      ),
                    ),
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
        child: const FlashcardListSkeleton(),
      ),
    );
  }

  /// Grid skeleton loader
  static Widget grid({int itemCount = 6, int crossAxisCount = 2}) {
    return GridSkeleton(itemCount: itemCount, crossAxisCount: crossAxisCount);
  }

  /// List tile skeleton loader
  static Widget listTile({int itemCount = 5}) {
    return ListView.builder(
      itemCount: itemCount,
      padding: const EdgeInsets.all(DesignTokens.space4),
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: DesignTokens.space2),
        child: SkeletonContainer(
          height: 72,
          width: double.infinity,
        ),
      ),
    );
  }

  /// Dashboard stats skeleton
  static Widget dashboardStats() => const DashboardStatsSkeleton();

  /// Profile skeleton
  static Widget profile() => const ProfileSkeleton();

  /// Search results skeleton
  static Widget searchResults({int itemCount = 5}) =>
      SearchResultsSkeleton(itemCount: itemCount);

  /// Detail screen skeleton
  static Widget detailScreen() => const DetailScreenSkeleton();

  /// Leaderboard skeleton
  static Widget leaderboard({int itemCount = 10}) =>
      LeaderboardSkeleton(itemCount: itemCount);

  /// Study session skeleton
  static Widget studySession() => const StudySessionSkeleton();

  /// Group chat skeleton
  static Widget groupChat({int itemCount = 8}) =>
      GroupChatSkeleton(itemCount: itemCount);
}
