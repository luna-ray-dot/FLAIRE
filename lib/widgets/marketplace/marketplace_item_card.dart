import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../services/marketplace/shopping_cart_service.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../navigation/app_router.dart';
import '../../utils/theme_helper.dart';
import '../../utils/haptics_service.dart';
import '../../theme/app_theme.dart';

/// Reusable marketplace item card widget
/// Displays both notes and decks with type-specific previews
class MarketplaceItemCard extends StatefulWidget {
  final MarketplaceItem item;
  final bool isTrending;
  final VoidCallback? onTap;
  final bool showPreview;
  final bool showActions; // Show add to cart and wishlist buttons
  final VoidCallback? onAddToCart;
  final VoidCallback? onWishlistToggle;

  const MarketplaceItemCard({
    super.key,
    required this.item,
    this.isTrending = false,
    this.onTap,
    this.showPreview = true,
    this.showActions = true,
    this.onAddToCart,
    this.onWishlistToggle,
  });

  @override
  State<MarketplaceItemCard> createState() => _MarketplaceItemCardState();
}

class _MarketplaceItemCardState extends State<MarketplaceItemCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  
  final ShoppingCartService _cartService = ShoppingCartService();
  final MarketplaceService _marketplaceService = MarketplaceService();
  final HapticsService _haptics = HapticsService();
  
  bool _isInCart = false;
  bool _isInWishlist = false;
  bool _isAddingToCart = false;
  bool _isTogglingWishlist = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _checkItemStatus();
  }
  
  Future<void> _checkItemStatus() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    
    try {
      // Check if item is in cart
      final cart = await _cartService.getCart(userId);
      final inWishlist = await _marketplaceService.isInWishlist(userId, widget.item.id);
      
      if (mounted) {
        setState(() {
          _isInCart = cart.items.contains(widget.item.id);
          _isInWishlist = inWishlist;
        });
      }
    } catch (e) {
      // Ignore errors for status check
    }
  }
  
  Future<void> _handleAddToCart() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    
    setState(() => _isAddingToCart = true);
    
    try {
      await _cartService.addToCart(userId: userId, itemId: widget.item.id);
      _haptics.success();
      
      if (mounted) {
        setState(() {
          _isInCart = true;
          _isAddingToCart = false;
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Text('Added "${widget.item.title}" to cart'),
              ],
            ),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 2),
            action: SnackBarAction(
              label: 'View Cart',
              textColor: Colors.white,
              onPressed: () {
                // Navigate to cart would be handled by parent
                widget.onAddToCart?.call();
              },
            ),
          ),
        );
      }
    } catch (e) {
      _haptics.error();
      if (mounted) {
        setState(() => _isAddingToCart = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }
  
  Future<void> _handleWishlistToggle() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;
    
    setState(() => _isTogglingWishlist = true);
    
    try {
      if (_isInWishlist) {
        await _marketplaceService.removeFromWishlist(userId, widget.item.id);
        _haptics.lightImpact();
      } else {
        await _marketplaceService.addToWishlist(userId, widget.item.id);
        _haptics.success();
      }
      
      if (mounted) {
        setState(() {
          _isInWishlist = !_isInWishlist;
          _isTogglingWishlist = false;
        });
        
        widget.onWishlistToggle?.call();
      }
    } catch (e) {
      _haptics.error();
      if (mounted) {
        setState(() => _isTogglingWishlist = false);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _handleTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Hero(
          tag: 'marketplace_item_${widget.item.id}',
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  context.surfaceColor.withValues(alpha: 0.15),
                  context.surfaceColor.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: widget.isTrending
                    ? context.errorColor.withValues(alpha: 0.4)
                    : context.dividerColor.withValues(alpha: 0.2),
                width: widget.isTrending ? 2.0 : 1.5,
              ),
              boxShadow: widget.isTrending
                  ? [
                      BoxShadow(
                        color: context.errorColor.withValues(alpha: 0.2),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Preview section (if enabled)
                    if (widget.showPreview) _buildPreviewSection(),

                    // Content section
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 12),
                          _buildTitle(),
                          const SizedBox(height: 8),
                          _buildDescription(),
                          const SizedBox(height: 12),
                          _buildFooter(),
                          if (widget.showActions) ...[
                            const SizedBox(height: 12),
                            _buildActionButtons(),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewSection() {
    if (widget.item.isDeck &&
        widget.item.previewCards != null &&
        widget.item.previewCards!.isNotEmpty) {
      return _buildDeckPreview();
    } else {
      return _buildDefaultPreview();
    }
  }

  Widget _buildDeckPreview() {
    final previewCards = widget.item.previewCards ?? [];

    if (previewCards.isEmpty) {
      return _buildDefaultPreview();
    }

    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.successColor.withValues(alpha: 0.2),
            AppTheme.successColor.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Preview cards stack (up to 3 cards)
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Stack(
                children: [
                  if (previewCards.length > 2)
                    Transform.translate(
                      offset: const Offset(16, 16),
                      child: Transform.rotate(
                        angle: 0.05,
                        child: _buildPreviewCard(previewCards[2], 0.6),
                      ),
                    ),
                  if (previewCards.length > 1)
                    Transform.translate(
                      offset: const Offset(8, 8),
                      child: Transform.rotate(
                        angle: 0.02,
                        child: _buildPreviewCard(previewCards[1], 0.8),
                      ),
                    ),
                  if (previewCards.isNotEmpty)
                    _buildPreviewCard(previewCards[0], 1.0),
                ],
              ),
            ),
          ),

          // Card count overlay
          if (widget.item.cardCount != null)
            Positioned(
              bottom: 12,
              right: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.style, size: 14, color: context.textPrimary),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.item.cardCount} cards',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(FlashcardPreview card, double opacity) {
    return Opacity(
      opacity: opacity,
      child: Container(
        decoration: BoxDecoration(
          color: context.surfaceColor.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppTheme.successColor.withValues(alpha: 0.3),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              card.front.length > 60
                  ? '${card.front.substring(0, 60)}...'
                  : card.front,
              style: TextStyle(
                color: context.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultPreview() {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: widget.item.isNote
              ? [
                  context.infoColor.withValues(alpha: 0.2),
                  context.infoColor.withValues(alpha: 0.1),
                ]
              : [
                  AppTheme.successColor.withValues(alpha: 0.2),
                  AppTheme.successColor.withValues(alpha: 0.1),
                ],
        ),
      ),
      child: Center(
        child: Icon(
          widget.item.isNote ? Icons.description : Icons.style,
          size: 80,
          color: widget.item.isNote
              ? context.infoColor.withValues(alpha: 0.3)
              : AppTheme.successColor.withValues(alpha: 0.3),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        // Type badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: widget.item.isNote
                ? context.infoColor.withValues(alpha: 0.2)
                : AppTheme.successColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.item.isNote
                  ? context.infoColor.withValues(alpha: 0.5)
                  : AppTheme.successColor.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.item.isNote ? '📄' : '🎴',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(width: 4),
              Text(
                widget.item.typeDisplayName.toUpperCase(),
                style: TextStyle(
                  color: widget.item.isNote
                      ? context.infoColor
                      : AppTheme.successColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),

        // Quality badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            gradient: _getQualityGradient(),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _getQualityBorderColor(),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getQualityIcon(),
                size: 12,
                color: _getQualityTextColor(),
              ),
              const SizedBox(width: 4),
              Text(
                widget.item.qualityBadge,
                style: TextStyle(
                  color: _getQualityTextColor(),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),

        // Trending indicator
        if (widget.isTrending) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: context.errorColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: context.errorColor.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: const Text(
              '🔥',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],

        const Spacer(),

        // Price
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.warningColor.withValues(alpha: 0.3),
                context.warningColor.withValues(alpha: 0.2),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: context.warningColor.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.monetization_on,
                  size: 14, color: context.warningColor),
              const SizedBox(width: 4),
              Text(
                '${widget.item.priceLP}',
                style: TextStyle(
                  color: context.warningColor,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTitle() {
    return Text(
      widget.item.title,
      style: TextStyle(
        color: context.textPrimary,
        fontSize: 19,
        fontWeight: FontWeight.bold,
        height: 1.3,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildDescription() {
    return Text(
      widget.item.description,
      style: TextStyle(
        color: context.textSecondary,
        fontSize: 14,
        height: 1.4,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildFooter() {
    return Row(
      children: [
        // Subject
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: context.surfaceColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.book, size: 14, color: context.iconSecondary),
              const SizedBox(width: 4),
              Text(
                widget.item.subject,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 12),

        // Unlocks
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_open, size: 14, color: context.iconSecondary),
            const SizedBox(width: 4),
            Text(
              '${widget.item.unlockCount}',
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),

        const SizedBox(width: 12),

        // Rating
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, size: 14, color: context.warningColor),
            const SizedBox(width: 4),
            Text(
              widget.item.avgRating > 0
                  ? widget.item.avgRating.toStringAsFixed(1)
                  : 'New',
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),

        const Spacer(),

        // Creator indicator - tappable to view profile
        GestureDetector(
          onTap: () {
            _haptics.lightImpact();
            Navigator.pushNamed(
              context,
              AppRouter.creatorProfileRoute,
              arguments: {
                'creatorId': widget.item.creatorId,
                'currentUserId': FirebaseAuth.instance.currentUser?.uid,
              },
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person, size: 14, color: context.iconSecondary),
                const SizedBox(width: 4),
                Text(
                  widget.item.creatorName,
                  style: TextStyle(
                    color: context.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right, size: 14, color: context.iconSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        // Wishlist button
        Expanded(
          child: GestureDetector(
            onTap: _isTogglingWishlist ? null : _handleWishlistToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: _isInWishlist
                    ? context.errorColor.withValues(alpha: 0.2)
                    : context.surfaceColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isInWishlist
                      ? context.errorColor.withValues(alpha: 0.5)
                      : context.dividerColor.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isTogglingWishlist)
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(
                          _isInWishlist ? context.errorColor : context.textSecondary,
                        ),
                      ),
                    )
                  else
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        _isInWishlist ? Icons.favorite : Icons.favorite_border,
                        key: ValueKey(_isInWishlist),
                        size: 18,
                        color: _isInWishlist ? context.errorColor : context.textSecondary,
                      ),
                    ),
                  const SizedBox(width: 6),
                  Text(
                    _isInWishlist ? 'Saved' : 'Wishlist',
                    style: TextStyle(
                      color: _isInWishlist ? context.errorColor : context.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Add to cart button
        Expanded(
          flex: 2,
          child: GestureDetector(
            onTap: (_isAddingToCart || _isInCart) ? null : _handleAddToCart,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                gradient: _isInCart
                    ? LinearGradient(
                        colors: [
                          AppTheme.successColor.withValues(alpha: 0.3),
                          AppTheme.successColor.withValues(alpha: 0.2),
                        ],
                      )
                    : LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withValues(alpha: 0.8),
                          AppTheme.primaryColor.withValues(alpha: 0.6),
                        ],
                      ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isInCart
                      ? AppTheme.successColor.withValues(alpha: 0.5)
                      : AppTheme.primaryColor.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                boxShadow: _isInCart
                    ? null
                    : [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isAddingToCart)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    )
                  else
                    Icon(
                      _isInCart ? Icons.check_circle : Icons.add_shopping_cart,
                      size: 18,
                      color: _isInCart ? AppTheme.successColor : Colors.white,
                    ),
                  const SizedBox(width: 8),
                  Text(
                    _isInCart ? 'In Cart' : 'Add to Cart',
                    style: TextStyle(
                      color: _isInCart ? AppTheme.successColor : Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (!_isInCart && !_isAddingToCart) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${widget.item.priceLP} LP',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  LinearGradient _getQualityGradient() {
    final badge = widget.item.qualityBadge;
    if (badge == 'Gold') {
      return LinearGradient(
        colors: [
          const Color(0xFFFFD700).withValues(alpha: 0.3),
          const Color(0xFFFFD700).withValues(alpha: 0.2),
        ],
      );
    } else if (badge == 'Silver') {
      return LinearGradient(
        colors: [
          const Color(0xFFC0C0C0).withValues(alpha: 0.3),
          const Color(0xFFC0C0C0).withValues(alpha: 0.2),
        ],
      );
    } else if (badge == 'Bronze') {
      return LinearGradient(
        colors: [
          const Color(0xFFCD7F32).withValues(alpha: 0.3),
          const Color(0xFFCD7F32).withValues(alpha: 0.2),
        ],
      );
    } else {
      return LinearGradient(
        colors: [
          context.surfaceColor.withValues(alpha: 0.3),
          context.surfaceColor.withValues(alpha: 0.2),
        ],
      );
    }
  }

  Color _getQualityBorderColor() {
    final badge = widget.item.qualityBadge;
    if (badge == 'Gold') {
      return const Color(0xFFFFD700).withValues(alpha: 0.5);
    } else if (badge == 'Silver') {
      return const Color(0xFFC0C0C0).withValues(alpha: 0.5);
    } else if (badge == 'Bronze') {
      return const Color(0xFFCD7F32).withValues(alpha: 0.5);
    } else {
      return context.dividerColor.withValues(alpha: 0.3);
    }
  }

  Color _getQualityTextColor() {
    final badge = widget.item.qualityBadge;
    if (badge == 'Gold') {
      return const Color(0xFFFFD700);
    } else if (badge == 'Silver') {
      return const Color(0xFFC0C0C0);
    } else if (badge == 'Bronze') {
      return const Color(0xFFCD7F32);
    } else {
      return context.textSecondary;
    }
  }

  IconData _getQualityIcon() {
    final badge = widget.item.qualityBadge;
    if (badge == 'Gold') {
      return Icons.workspace_premium;
    } else if (badge == 'Silver') {
      return Icons.stars;
    } else if (badge == 'Bronze') {
      return Icons.star;
    } else {
      return Icons.check_circle_outline;
    }
  }
}
