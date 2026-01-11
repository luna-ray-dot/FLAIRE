import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../theme/app_theme.dart';

/// Custom empty state widget with animated illustrations
/// Provides context-specific empty states for marketplace sections
class MarketplaceEmptyState extends StatefulWidget {
  final EmptyStateType type;
  final VoidCallback? onAction;
  final String? customTitle;
  final String? customSubtitle;
  final String? actionLabel;

  const MarketplaceEmptyState({
    super.key,
    required this.type,
    this.onAction,
    this.customTitle,
    this.customSubtitle,
    this.actionLabel,
  });

  @override
  State<MarketplaceEmptyState> createState() => _MarketplaceEmptyStateState();
}

class _MarketplaceEmptyStateState extends State<MarketplaceEmptyState>
    with TickerProviderStateMixin {
  late AnimationController _floatController;
  late AnimationController _pulseController;
  late Animation<double> _floatAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: -10, end: 10).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOutSine),
    );

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = _getEmptyStateConfig();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated illustration
            AnimatedBuilder(
              animation: Listenable.merge([_floatAnimation, _pulseAnimation]),
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _floatAnimation.value),
                  child: Transform.scale(
                    scale: _pulseAnimation.value,
                    child: _buildIllustration(config),
                  ),
                );
              },
            ),
            const SizedBox(height: 32),

            // Title
            Text(
              widget.customTitle ?? config.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Subtitle
            Text(
              widget.customSubtitle ?? config.subtitle,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),

            if (widget.onAction != null) ...[
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: widget.onAction,
                icon: Icon(config.actionIcon),
                label: Text(widget.actionLabel ?? config.actionLabel),
                style: ElevatedButton.styleFrom(
                  backgroundColor: config.accentColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIllustration(_EmptyStateConfig config) {
    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            config.accentColor.withValues(alpha: 0.2),
            config.accentColor.withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer ring
          Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: config.accentColor.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
          ),
          // Inner content
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  config.accentColor.withValues(alpha: 0.4),
                  config.accentColor.withValues(alpha: 0.2),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: config.accentColor.withValues(alpha: 0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Icon(
              config.icon,
              size: 56,
              color: Colors.white,
            ),
          ),
          // Decorative elements
          ..._buildDecorativeElements(config),
        ],
      ),
    );
  }

  List<Widget> _buildDecorativeElements(_EmptyStateConfig config) {
    final elements = <Widget>[];
    final random = math.Random(42); // Fixed seed for consistency

    for (int i = 0; i < 5; i++) {
      final angle = (i * 72) * math.pi / 180; // 72 degrees apart
      final radius = 85.0 + random.nextDouble() * 15;

      elements.add(
        Transform.translate(
          offset: Offset(
            radius * math.cos(angle),
            radius * math.sin(angle),
          ),
          child: Container(
            width: 8 + random.nextDouble() * 8,
            height: 8 + random.nextDouble() * 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: config.accentColor
                  .withValues(alpha: 0.4 + random.nextDouble() * 0.3),
            ),
          ),
        ),
      );
    }

    return elements;
  }

  _EmptyStateConfig _getEmptyStateConfig() {
    switch (widget.type) {
      case EmptyStateType.noItems:
        return _EmptyStateConfig(
          icon: Icons.inventory_2_outlined,
          title: 'No Items Found',
          subtitle: 'The marketplace is waiting for amazing content!',
          actionLabel: 'Be First to Publish',
          actionIcon: Icons.upload,
          accentColor: AppTheme.accentColor,
        );

      case EmptyStateType.noSearchResults:
        return _EmptyStateConfig(
          icon: Icons.search_off,
          title: 'No Results',
          subtitle: 'Try adjusting your search or filters',
          actionLabel: 'Clear Filters',
          actionIcon: Icons.clear_all,
          accentColor: Colors.orange,
        );

      case EmptyStateType.noWishlist:
        return _EmptyStateConfig(
          icon: Icons.favorite_border,
          title: 'Your Wishlist is Empty',
          subtitle: 'Save items you love for later',
          actionLabel: 'Browse Items',
          actionIcon: Icons.shopping_bag,
          accentColor: Colors.red,
        );

      case EmptyStateType.noCart:
        return _EmptyStateConfig(
          icon: Icons.shopping_cart_outlined,
          title: 'Your Cart is Empty',
          subtitle: 'Add some items to get started',
          actionLabel: 'Start Shopping',
          actionIcon: Icons.store,
          accentColor: Colors.blue,
        );

      case EmptyStateType.noPurchases:
        return _EmptyStateConfig(
          icon: Icons.library_books_outlined,
          title: 'No Purchases Yet',
          subtitle: 'Discover amazing study materials',
          actionLabel: 'Explore Marketplace',
          actionIcon: Icons.explore,
          accentColor: Colors.green,
        );

      case EmptyStateType.noReviews:
        return _EmptyStateConfig(
          icon: Icons.rate_review_outlined,
          title: 'No Reviews Yet',
          subtitle: 'Be the first to share your thoughts',
          actionLabel: 'Write Review',
          actionIcon: Icons.edit,
          accentColor: Colors.amber,
        );

      case EmptyStateType.noBundles:
        return _EmptyStateConfig(
          icon: Icons.inventory_2_outlined,
          title: 'No Bundles Available',
          subtitle: 'Create your first bundle deal',
          actionLabel: 'Create Bundle',
          actionIcon: Icons.add,
          accentColor: AppTheme.secondaryColor,
        );

      case EmptyStateType.noFollowers:
        return _EmptyStateConfig(
          icon: Icons.people_outline,
          title: 'No Followers Yet',
          subtitle: 'Share great content to attract followers',
          actionLabel: 'Publish Content',
          actionIcon: Icons.upload,
          accentColor: Colors.purple,
        );

      case EmptyStateType.noRecentlyViewed:
        return _EmptyStateConfig(
          icon: Icons.history,
          title: 'No Recent Items',
          subtitle: 'Start browsing to build your history',
          actionLabel: 'Start Browsing',
          actionIcon: Icons.explore,
          accentColor: Colors.teal,
        );

      case EmptyStateType.noContent:
        return _EmptyStateConfig(
          icon: Icons.create_new_folder_outlined,
          title: 'No Content Yet',
          subtitle: 'This creator hasn\'t published anything',
          actionLabel: 'Explore More',
          actionIcon: Icons.search,
          accentColor: Colors.indigo,
        );

      case EmptyStateType.noEarnings:
        return _EmptyStateConfig(
          icon: Icons.account_balance_wallet_outlined,
          title: 'No Earnings Yet',
          subtitle: 'Start selling to earn LP',
          actionLabel: 'Publish Content',
          actionIcon: Icons.upload,
          accentColor: AppTheme.accentColor,
        );

      case EmptyStateType.error:
        return _EmptyStateConfig(
          icon: Icons.error_outline,
          title: 'Something Went Wrong',
          subtitle: 'Please try again later',
          actionLabel: 'Retry',
          actionIcon: Icons.refresh,
          accentColor: Colors.red,
        );
    }
  }
}

/// Configuration for empty state appearance
class _EmptyStateConfig {
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final IconData actionIcon;
  final Color accentColor;

  _EmptyStateConfig({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.actionIcon,
    required this.accentColor,
  });
}

/// Types of empty states
enum EmptyStateType {
  noItems,
  noSearchResults,
  noWishlist,
  noCart,
  noPurchases,
  noReviews,
  noBundles,
  noFollowers,
  noRecentlyViewed,
  noContent,
  noEarnings,
  error,
}

/// Custom refresh indicator with marketplace branding
class MarketplaceRefreshIndicator extends StatelessWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const MarketplaceRefreshIndicator({
    super.key,
    required this.child,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppTheme.accentColor,
      backgroundColor: const Color(0xFF1A2137),
      strokeWidth: 3,
      displacement: 60,
      child: child,
    );
  }
}

/// Animated LP coin for loading/refresh states
class AnimatedLPCoin extends StatefulWidget {
  final double size;

  const AnimatedLPCoin({
    super.key,
    this.size = 60,
  });

  @override
  State<AnimatedLPCoin> createState() => _AnimatedLPCoinState();
}

class _AnimatedLPCoinState extends State<AnimatedLPCoin>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotationAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _rotationAnimation = Tween<double>(begin: 0, end: 2 * math.pi).animate(
      CurvedAnimation(parent: _controller, curve: Curves.linear),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.1), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.1, end: 1.0), weight: 1),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_rotationAnimation, _scaleAnimation]),
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(_rotationAnimation.value),
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.amber.shade400,
                    Colors.amber.shade700,
                    Colors.orange.shade800,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withValues(alpha: 0.4),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  'LP',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.size * 0.35,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        offset: const Offset(1, 1),
                        blurRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Loading overlay with animated LP coin
class MarketplaceLoadingOverlay extends StatelessWidget {
  final String? message;

  const MarketplaceLoadingOverlay({
    super.key,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const AnimatedLPCoin(size: 80),
            if (message != null) ...[
              const SizedBox(height: 24),
              Text(
                message!,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 16,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
