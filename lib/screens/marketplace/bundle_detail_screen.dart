import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/marketplace/bundle_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/haptics_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import 'item_detail_screen.dart';

/// Bundle Detail Screen
/// Shows bundle contents and allows purchase
class BundleDetailScreen extends StatefulWidget {
  final String bundleId;

  const BundleDetailScreen({
    super.key,
    required this.bundleId,
  });

  @override
  State<BundleDetailScreen> createState() => _BundleDetailScreenState();
}

class _BundleDetailScreenState extends State<BundleDetailScreen> {
  final BundleService _bundleService = BundleService();
  final LPEconomyService _lpService = LPEconomyService();
  final HapticsService _haptics = HapticsService();

  MarketplaceBundle? _bundle;
  List<MarketplaceItem> _bundleItems = [];
  BundlePriceBreakdown? _priceBreakdown;
  BundleOwnershipStatus? _ownership;
  int _userBalance = 0;
  bool _isLoading = true;
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    _loadBundle();
  }

  Future<void> _loadBundle() async {
    setState(() => _isLoading = true);
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        return;
      }

      final bundle = await _bundleService.getBundle(widget.bundleId);
      if (bundle == null) {
        _showError('Bundle not found');
        if (mounted) {
          Navigator.pop(context);
        }
        return;
      }

      // Load bundle items
      final items = await _bundleService.getBundleItems(widget.bundleId);

      // Check ownership
      final ownership = await _bundleService.checkBundleOwnership(
        userId,
        widget.bundleId,
      );

      // Calculate effective price
      final priceBreakdown = await _bundleService.calculateEffectivePrice(
        userId,
        widget.bundleId,
      );

      // Get user balance
      final wallet = await _lpService.getWallet(userId);

      if (mounted) {
        setState(() {
          _bundle = bundle;
          _bundleItems = items;
          _ownership = ownership;
          _priceBreakdown = priceBreakdown;
          _userBalance = wallet.balance;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Failed to load bundle');
      }
    }
  }

  Future<void> _purchaseBundle() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      return;
    }

    if (_priceBreakdown == null || _priceBreakdown!.itemsToPurchase == 0) {
      _showError('You already own all items in this bundle');
      return;
    }

    if (_priceBreakdown!.effectivePrice > _userBalance) {
      _showError('Insufficient LP balance');
      return;
    }

    final confirm = await _showConfirmDialog(
      'Purchase Bundle',
      'Purchase "${_bundle!.title}" for ${_priceBreakdown!.effectivePrice} LP?',
    );
    if (!confirm) {
      return;
    }

    setState(() => _isPurchasing = true);

    try {
      _haptics.mediumImpact();
      final result = await _bundleService.purchaseBundle(
        userId: userId,
        bundleId: widget.bundleId,
      );

      if (result.success) {
        _showSuccess(
            '🎉 Bundle purchased! ${result.purchasedItems.length} items unlocked');
        await _loadBundle();
      } else {
        _showError(result.errorMessage ?? 'Purchase failed');
      }
    } catch (e) {
      _showError('Purchase failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isPurchasing = false);
      }
    }
  }

  Future<bool> _showConfirmDialog(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: context.surfaceColor,
            title: Text(title, style: TextStyle(color: context.textPrimary)),
            content:
                Text(message, style: TextStyle(color: context.textSecondary)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('Cancel',
                    style: TextStyle(color: context.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                ),
                child: const Text('Confirm',
                    style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  String _getBundleTypeName(BundleType type) {
    switch (type) {
      case BundleType.userCreated:
        return 'Community Bundle';
      case BundleType.editorsPick:
        return "Editor's Pick";
      case BundleType.seasonal:
        return 'Seasonal Bundle';
      case BundleType.subjectPack:
        return 'Subject Pack';
      case BundleType.beginnerPack:
        return 'Beginner Pack';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _bundle == null
              ? const Center(child: Text('Bundle not found'))
              : CustomScrollView(
                  slivers: [
                    _buildAppBar(),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildBundleHeader(),
                            const SizedBox(height: 24),
                            _buildPriceSection(),
                            const SizedBox(height: 24),
                            _buildItemsSection(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
      bottomNavigationBar: _bundle != null && _priceBreakdown != null
          ? _buildPurchaseBar()
          : null,
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: AppTheme.secondaryColor,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.pop(context),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.secondaryColor,
                AppTheme.secondaryColor.withValues(alpha: 0.7),
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 40),
                Icon(
                  Icons.inventory_2,
                  size: 64,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    _getBundleTypeName(_bundle!.type),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBundleHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title
        Text(
          _bundle!.title,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 8),

        // Curator
        Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: AppTheme.secondaryColor.withValues(alpha: 0.2),
              child: Text(
                _bundle!.curatorName[0].toUpperCase(),
                style: TextStyle(
                  color: AppTheme.secondaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Curated by ${_bundle!.curatorName}',
              style: TextStyle(
                color: context.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Description
        Text(
          _bundle!.description,
          style: TextStyle(
            color: context.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 16),

        // Stats Row
        Row(
          children: [
            _buildStatChip(Icons.library_books, '${_bundle!.itemCount} items'),
            const SizedBox(width: 12),
            _buildStatChip(
                Icons.shopping_bag, '${_bundle!.purchaseCount} purchases'),
            if (_bundle!.avgRating > 0) ...[
              const SizedBox(width: 12),
              _buildStatChip(Icons.star, _bundle!.avgRating.toStringAsFixed(1)),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildStatChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.dividerColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: context.textSecondary),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: context.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceSection() {
    if (_priceBreakdown == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.dividerColor),
      ),
      child: Column(
        children: [
          // Original Price
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Original Price',
                style: TextStyle(color: context.textSecondary),
              ),
              Text(
                '${_priceBreakdown!.originalPrice} LP',
                style: TextStyle(
                  color: context.textSecondary,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Bundle Discount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Bundle Discount (${_priceBreakdown!.discountPercent}%)',
                style: TextStyle(color: AppTheme.successColor),
              ),
              Text(
                '-${_priceBreakdown!.discountAmount} LP',
                style: TextStyle(color: AppTheme.successColor),
              ),
            ],
          ),

          // Already Owned
          if (_priceBreakdown!.hasOwnedItems) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Already Owned',
                  style: TextStyle(color: context.textTertiary),
                ),
                Text(
                  '-${_priceBreakdown!.alreadyOwnedValue} LP',
                  style: TextStyle(color: context.textTertiary),
                ),
              ],
            ),
          ],

          const Divider(height: 24),

          // Effective Price
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Price',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              Text(
                '${_priceBreakdown!.effectivePrice} LP',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.accentColor,
                ),
              ),
            ],
          ),

          // Savings
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.successColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.savings, size: 16, color: AppTheme.successColor),
                const SizedBox(width: 6),
                Text(
                  'You save ${_priceBreakdown!.totalSavings} LP!',
                  style: TextStyle(
                    color: AppTheme.successColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Items in Bundle (${_bundleItems.length})',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: context.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ..._bundleItems.map((item) => _buildItemTile(item)),
      ],
    );
  }

  Widget _buildItemTile(MarketplaceItem item) {
    final isOwned = _ownership?.ownedItemIds.contains(item.id) ?? false;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isOwned
              ? AppTheme.successColor.withValues(alpha: 0.3)
              : Colors.transparent,
          width: 2,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isOwned
                ? AppTheme.successColor.withValues(alpha: 0.2)
                : context.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            item.type == MarketplaceItemType.deck
                ? Icons.style
                : Icons.description,
            color: isOwned ? AppTheme.successColor : context.primaryColor,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                item.title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isOwned)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.successColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Owned',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.creatorName,
              style: TextStyle(
                color: context.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.star, size: 12, color: Colors.amber),
                const SizedBox(width: 2),
                Text(
                  item.avgRating.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 11,
                    color: context.textSecondary,
                  ),
                ),
                const Spacer(),
                Text(
                  '${item.priceLP} LP',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color:
                        isOwned ? context.textTertiary : AppTheme.accentColor,
                    decoration: isOwned ? TextDecoration.lineThrough : null,
                  ),
                ),
              ],
            ),
          ],
        ),
        onTap: () {
          _haptics.lightImpact();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ItemDetailScreen(
                item: item,
                userId: FirebaseAuth.instance.currentUser?.uid ?? '',
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPurchaseBar() {
    final canPurchase = _priceBreakdown != null &&
        _priceBreakdown!.itemsToPurchase > 0 &&
        _priceBreakdown!.effectivePrice <= _userBalance;

    final fullyOwned =
        _priceBreakdown != null && _priceBreakdown!.itemsToPurchase == 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Balance Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Your Balance',
                  style: TextStyle(color: context.textSecondary),
                ),
                Text(
                  '$_userBalance LP',
                  style: TextStyle(
                    color: canPurchase || fullyOwned
                        ? context.textPrimary
                        : AppTheme.errorColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Purchase Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed:
                    _isPurchasing || !canPurchase ? null : _purchaseBundle,
                style: ElevatedButton.styleFrom(
                  backgroundColor: fullyOwned
                      ? AppTheme.successColor
                      : canPurchase
                          ? AppTheme.secondaryColor
                          : Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isPurchasing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        fullyOwned
                            ? '✓ You Own All Items'
                            : canPurchase
                                ? 'Purchase Bundle (${_priceBreakdown!.effectivePrice} LP)'
                                : 'Insufficient Balance',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
