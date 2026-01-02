import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/bundle_service.dart';
import '../../utils/haptics_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/marketplace/marketplace_item_card.dart';
import 'item_detail_screen.dart';
import 'bundle_detail_screen.dart';

/// Badge types for creator achievements
enum BadgeType {
  verified,
  topSeller,
  qualityCreator,
  topRated,
  earlyAdopter,
  communityHelper,
}

/// Creator Profile Screen
/// 
/// Displays a creator's profile, stats, and published content
class CreatorProfileScreen extends StatefulWidget {
  final String creatorId;
  final String? currentUserId;

  const CreatorProfileScreen({
    super.key,
    required this.creatorId,
    this.currentUserId,
  });

  @override
  State<CreatorProfileScreen> createState() => _CreatorProfileScreenState();
}

class _CreatorProfileScreenState extends State<CreatorProfileScreen>
    with SingleTickerProviderStateMixin {
  final MarketplaceService _marketplaceService = MarketplaceService();
  final HapticsService _haptics = HapticsService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  late TabController _tabController;

  CreatorProfile? _profile;
  List<MarketplaceItem> _items = [];
  List<MarketplaceBundle> _bundles = [];
  bool _isLoading = true;
  bool _isFollowing = false;
  bool _isFollowLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadCreatorData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadCreatorData() async {
    setState(() => _isLoading = true);

    try {
      // Load creator profile
      final profile = await _marketplaceService.getCreatorProfile(widget.creatorId);

      // Load creator's items
      final itemsQuery = await _firestore
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: widget.creatorId)
          .where('status', isEqualTo: 'published')
          .orderBy('publishedAt', descending: true)
          .limit(50)
          .get();

      final items = itemsQuery.docs
          .map((doc) => MarketplaceItem.fromFirestore(doc))
          .toList();

      // Load creator's bundles
      final bundlesQuery = await _firestore
          .collection('marketplace_bundles')
          .where('creatorId', isEqualTo: widget.creatorId)
          .where('status', isEqualTo: 'active')
          .limit(20)
          .get();

      final bundles = bundlesQuery.docs
          .map((doc) => MarketplaceBundle.fromFirestore(doc))
          .toList();

      // Check if current user is following
      bool isFollowing = false;
      if (widget.currentUserId != null && widget.currentUserId != widget.creatorId) {
        isFollowing = await _marketplaceService.isFollowingCreator(
          widget.currentUserId!,
          widget.creatorId,
        );
      }

      if (mounted) {
        setState(() {
          _profile = profile;
          _items = items;
          _bundles = bundles;
          _isFollowing = isFollowing;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading profile: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _toggleFollow() async {
    if (widget.currentUserId == null || 
        widget.currentUserId == widget.creatorId) return;

    setState(() => _isFollowLoading = true);

    try {
      if (_isFollowing) {
        await _marketplaceService.unfollowCreator(
          widget.currentUserId!,
          widget.creatorId,
        );
        _haptics.lightImpact();
      } else {
        await _marketplaceService.followCreator(
          widget.currentUserId!,
          widget.creatorId,
        );
        _haptics.success();
      }

      if (mounted) {
        setState(() {
          _isFollowing = !_isFollowing;
          _isFollowLoading = false;
        });
      }
    } catch (e) {
      _haptics.error();
      if (mounted) {
        setState(() => _isFollowLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1128),
      body: _isLoading
          ? _buildLoadingState()
          : _profile == null
              ? _buildErrorState()
              : CustomScrollView(
                  slivers: [
                    _buildAppBar(),
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          _buildProfileHeader(),
                          _buildStatsRow(),
                          _buildBio(),
                          _buildBadges(),
                          _buildSocialLinks(),
                        ],
                      ),
                    ),
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _TabBarDelegate(
                        tabBar: TabBar(
                          controller: _tabController,
                          indicatorColor: AppTheme.accentColor,
                          labelColor: AppTheme.accentColor,
                          unselectedLabelColor: Colors.white54,
                          tabs: [
                            Tab(
                              icon: const Icon(Icons.library_books),
                              text: 'Content (${_items.length})',
                            ),
                            Tab(
                              icon: const Icon(Icons.inventory_2),
                              text: 'Bundles (${_bundles.length})',
                            ),
                            Tab(
                              icon: const Icon(Icons.star),
                              text: 'Reviews',
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverFillRemaining(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildContentTab(),
                          _buildBundlesTab(),
                          _buildReviewsTab(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: CircularProgressIndicator(color: AppTheme.accentColor),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_off, size: 80, color: Colors.white30),
          const SizedBox(height: 16),
          const Text(
            'Creator not found',
            style: TextStyle(color: Colors.white70, fontSize: 18),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Go Back'),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: const Color(0xFF0A1128),
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Banner image or gradient
            if (_profile?.bannerUrl != null && _profile!.bannerUrl!.isNotEmpty)
              Image.network(
                _profile!.bannerUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildDefaultBanner(),
              )
            else
              _buildDefaultBanner(),
            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    const Color(0xFF0A1128).withValues(alpha: 0.7),
                    const Color(0xFF0A1128),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.share),
          onPressed: () {
            _haptics.lightImpact();
            // Share profile
          },
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          color: const Color(0xFF1A2137),
          onSelected: (value) {
            switch (value) {
              case 'report':
                _showReportDialog();
                break;
              case 'block':
                _showBlockConfirmation();
                break;
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'report',
              child: Row(
                children: [
                  Icon(Icons.flag, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Report', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'block',
              child: Row(
                children: [
                  Icon(Icons.block, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Block', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDefaultBanner() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.primaryColor.withValues(alpha: 0.8),
            AppTheme.accentColor.withValues(alpha: 0.6),
            AppTheme.secondaryColor.withValues(alpha: 0.4),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Padding(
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
              gradient: LinearGradient(
                colors: [AppTheme.accentColor, AppTheme.primaryColor],
              ),
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.accentColor.withValues(alpha: 0.4),
                  blurRadius: 12,
                ),
              ],
            ),
            child: ClipOval(
              child: _profile?.avatarUrl.isNotEmpty == true
                  ? Image.network(
                      _profile!.avatarUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _buildAvatarPlaceholder(),
                    )
                  : _buildAvatarPlaceholder(),
            ),
          ),
          const SizedBox(width: 16),

          // Name and verification
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _profile?.displayName ?? 'Creator',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_profile?.isVerified == true) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),

                // Tier badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getTierColor(_profile?.tier).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _getTierColor(_profile?.tier).withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _profile?.tier.name.toUpperCase() ?? 'CREATOR',
                    style: TextStyle(
                      color: _getTierColor(_profile?.tier),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Follow button
                if (widget.currentUserId != null && 
                    widget.currentUserId != widget.creatorId)
                  _buildFollowButton(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarPlaceholder() {
    return Container(
      color: Colors.grey[800],
      child: Icon(
        Icons.person,
        size: 50,
        color: Colors.grey[600],
      ),
    );
  }

  Widget _buildFollowButton() {
    return GestureDetector(
      onTap: _isFollowLoading ? null : _toggleFollow,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          gradient: _isFollowing
              ? null
              : LinearGradient(
                  colors: [AppTheme.accentColor, AppTheme.primaryColor],
                ),
          color: _isFollowing ? Colors.transparent : null,
          borderRadius: BorderRadius.circular(25),
          border: Border.all(
            color: _isFollowing
                ? Colors.white.withValues(alpha: 0.5)
                : Colors.transparent,
            width: 2,
          ),
        ),
        child: _isFollowLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isFollowing ? Icons.check : Icons.person_add,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _isFollowing ? 'Following' : 'Follow',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildStatsRow() {
    final stats = _profile?.stats;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            label: 'Followers',
            value: _formatNumber(_profile?.followerCount ?? 0),
            icon: Icons.people,
          ),
          _buildDivider(),
          _buildStatItem(
            label: 'Items',
            value: '${stats?.totalItems ?? _items.length}',
            icon: Icons.library_books,
          ),
          _buildDivider(),
          _buildStatItem(
            label: 'Sales',
            value: _formatNumber(stats?.totalSales ?? 0),
            icon: Icons.shopping_cart,
          ),
          _buildDivider(),
          _buildStatItem(
            label: 'Rating',
            value: (stats?.avgRating ?? 0).toStringAsFixed(1),
            icon: Icons.star,
            iconColor: Colors.amber,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required IconData icon,
    Color? iconColor,
  }) {
    return Column(
      children: [
        Icon(icon, color: iconColor ?? AppTheme.accentColor, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 40,
      width: 1,
      color: Colors.white.withValues(alpha: 0.1),
    );
  }

  Widget _buildBio() {
    if (_profile?.bio.isEmpty ?? true) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Text(
        _profile!.bio,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.8),
          fontSize: 15,
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildBadges() {
    final badges = _profile?.badges ?? [];
    if (badges.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: badges.length,
        itemBuilder: (context, index) {
          final badge = badges[index];
          final badgeColor = _getBadgeColorByName(badge.name);
          return Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  badgeColor.withValues(alpha: 0.3),
                  badgeColor.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: badgeColor.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_getBadgeIcon(badge.name), style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  badge.name,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSocialLinks() {
    final links = <Widget>[];

    if (_profile?.websiteUrl != null) {
      links.add(_buildSocialButton(Icons.language, 'Website'));
    }
    if (_profile?.twitterHandle != null) {
      links.add(_buildSocialButton(Icons.alternate_email, 'Twitter'));
    }
    if (_profile?.linkedinUrl != null) {
      links.add(_buildSocialButton(Icons.work, 'LinkedIn'));
    }

    if (links.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: links,
      ),
    );
  }

  Widget _buildSocialButton(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white54, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentTab() {
    if (_items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.library_books_outlined, size: 64, color: Colors.white30),
            const SizedBox(height: 16),
            const Text(
              'No content yet',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final item = _items[index];
        return MarketplaceItemCard(
          item: item,
          onTap: () {
            _haptics.lightImpact();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ItemDetailScreen(
                  item: item,
                  userId: widget.currentUserId ?? '',
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBundlesTab() {
    if (_bundles.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, size: 64, color: Colors.white30),
            const SizedBox(height: 16),
            const Text(
              'No bundles available',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _bundles.length,
      itemBuilder: (context, index) {
        final bundle = _bundles[index];
        return _buildBundleCard(bundle);
      },
    );
  }

  Widget _buildBundleCard(MarketplaceBundle bundle) {
    return GestureDetector(
      onTap: () {
        _haptics.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => BundleDetailScreen(bundleId: bundle.id),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.secondaryColor.withValues(alpha: 0.2),
              AppTheme.secondaryColor.withValues(alpha: 0.1),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.secondaryColor.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.inventory_2, color: AppTheme.secondaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    bundle.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '-${bundle.discountPercent}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              bundle.description,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.library_books, color: Colors.white54, size: 16),
                const SizedBox(width: 4),
                Text(
                  '${bundle.itemCount} items',
                  style: const TextStyle(color: Colors.white54),
                ),
                const Spacer(),
                Text(
                  '${bundle.bundlePrice} LP',
                  style: TextStyle(
                    color: AppTheme.accentColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsTab() {
    return FutureBuilder<List<ItemRating>>(
      future: _marketplaceService.getCreatorReviews(widget.creatorId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: CircularProgressIndicator(color: AppTheme.accentColor),
          );
        }

        final reviews = snapshot.data ?? [];

        if (reviews.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.rate_review_outlined, size: 64, color: Colors.white30),
                const SizedBox(height: 16),
                const Text(
                  'No reviews yet',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: reviews.length,
          itemBuilder: (context, index) {
            final review = reviews[index];
            return _buildReviewCard(review);
          },
        );
      },
    );
  }

  Widget _buildReviewCard(ItemRating review) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Stars
              Row(
                children: List.generate(5, (i) {
                  return Icon(
                    i < review.rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 18,
                  );
                }),
              ),
              const Spacer(),
              Text(
                _formatDate(review.createdAt),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (review.review != null && review.review!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              review.review!,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '- ${review.userName}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Color _getTierColor(CreatorTier? tier) {
    switch (tier) {
      case CreatorTier.platinum:
        return const Color(0xFFE5E4E2); // Platinum
      case CreatorTier.gold:
        return const Color(0xFFFFD700); // Gold
      case CreatorTier.silver:
        return Colors.grey.shade300;
      case CreatorTier.bronze:
        return const Color(0xFFCD7F32); // Bronze
      case CreatorTier.verified:
        return Colors.blue;
      case CreatorTier.rookie:
      case null:
        return Colors.grey;
    }
  }

  Color _getBadgeColorByName(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('verified')) return Colors.blue;
    if (lowerName.contains('seller') || lowerName.contains('top')) return Colors.amber;
    if (lowerName.contains('quality')) return Colors.green;
    if (lowerName.contains('rated')) return Colors.purple;
    if (lowerName.contains('early')) return Colors.orange;
    if (lowerName.contains('community')) return Colors.teal;
    return Colors.grey;
  }

  String _getBadgeIcon(String name) {
    final lowerName = name.toLowerCase();
    if (lowerName.contains('verified')) return '✓';
    if (lowerName.contains('seller')) return '🏆';
    if (lowerName.contains('quality')) return '⭐';
    if (lowerName.contains('rated')) return '💎';
    if (lowerName.contains('early')) return '🚀';
    if (lowerName.contains('community')) return '🤝';
    return '🎖️';
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 30) {
      return '${date.day}/${date.month}/${date.year}';
    } else if (diff.inDays > 0) {
      return '${diff.inDays}d ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ago';
    } else {
      return 'Just now';
    }
  }

  void _showReportDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A2137),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Report Creator',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to report this creator?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Report submitted'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            child: const Text(
              'Report',
              style: TextStyle(color: Colors.orange),
            ),
          ),
        ],
      ),
    );
  }

  void _showBlockConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1A2137),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Block Creator',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'You won\'t see content from this creator anymore.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Creator blocked'),
                  backgroundColor: Colors.red,
                ),
              );
            },
            child: const Text(
              'Block',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

/// Delegate for tab bar in sliver
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _TabBarDelegate({required this.tabBar});

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: const Color(0xFF0A1128),
      child: tabBar,
    );
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) {
    return tabBar != oldDelegate.tabBar;
  }
}

