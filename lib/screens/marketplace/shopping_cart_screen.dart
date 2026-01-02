import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/marketplace/shopping_cart_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../services/marketplace/promotional_code_service.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/haptics_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/marketplace/bundle_suggestion_banner.dart';
import 'bundle_detail_screen.dart';

/// Shopping Cart Screen
/// Multi-item cart with bulk discounts and checkout
class ShoppingCartScreen extends StatefulWidget {
  const ShoppingCartScreen({super.key});

  @override
  State<ShoppingCartScreen> createState() => _ShoppingCartScreenState();
}

class _ShoppingCartScreenState extends State<ShoppingCartScreen> {
  final ShoppingCartService _cartService = ShoppingCartService();
  final LPEconomyService _lpService = LPEconomyService();
  final PromotionalCodeService _promoService = PromotionalCodeService();
  final HapticsService _haptics = HapticsService();

  CartSummary? _summary;
  int _userBalance = 0;
  bool _isLoading = true;
  bool _isCheckingOut = false;
  Set<String> _selectedItems = {};
  bool _selectAll = true;
  Map<String, dynamic>? _bundlePreview;

  // Promo code state
  final _promoCodeController = TextEditingController();
  PromoCodeValidationResult? _appliedPromo;
  bool _isValidatingPromo = false;
  int _promoDiscount = 0;

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  Future<void> _loadCart() async {
    setState(() => _isLoading = true);
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      final summary = await _cartService.calculateCartSummary(userId);
      final wallet = await _lpService.getWallet(userId);
      final bundlePreview = await _cartService.getBundlePreview(userId);

      setState(() {
        _summary = summary;
        _userBalance = wallet.balance;
        _bundlePreview = bundlePreview;
        // Select all items by default
        _selectedItems = summary.items.map((item) => item.id).toSet();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Failed to load cart');
    }
  }

  Future<void> _removeItem(String itemId) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      _haptics.lightImpact();
      await _cartService.removeFromCart(userId: userId, itemId: itemId);
      _selectedItems.remove(itemId);
      await _loadCart();
      _showSuccess('Item removed from cart');
    } catch (e) {
      _showError('Failed to remove item');
    }
  }

  Future<void> _clearCart() async {
    final confirm = await _showConfirmDialog(
      'Clear Cart',
      'Are you sure you want to remove all items from your cart?',
    );
    if (!confirm) return;

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      _haptics.mediumImpact();
      await _cartService.clearCart(userId);
      await _loadCart();
      _showSuccess('Cart cleared');
    } catch (e) {
      _showError('Failed to clear cart');
    }
  }

  Future<void> _checkout() async {
    if (_selectedItems.isEmpty) {
      _showError('Please select items to checkout');
      return;
    }

    final selectedTotal = _calculateSelectedTotal();
    if (selectedTotal > _userBalance) {
      _showError('Insufficient LP balance');
      return;
    }

    final confirm = await _showConfirmDialog(
      'Confirm Purchase',
      'Purchase ${_selectedItems.length} items for $selectedTotal LP?',
    );
    if (!confirm) return;

    setState(() => _isCheckingOut = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      _haptics.mediumImpact();
      final result = await _cartService.checkout(userId);

      if (result.success) {
        _showSuccess(
            'Purchase complete! ${result.purchasedItems.length} items unlocked');
        await _loadCart();
      } else {
        _showError(result.errorMessage ?? 'Checkout failed');
      }
    } catch (e) {
      _showError('Checkout failed: $e');
    } finally {
      setState(() => _isCheckingOut = false);
    }
  }

  void _toggleItemSelection(String itemId) {
    _haptics.selectionClick();
    setState(() {
      if (_selectedItems.contains(itemId)) {
        _selectedItems.remove(itemId);
      } else {
        _selectedItems.add(itemId);
      }
      _selectAll =
          _summary?.items.every((i) => _selectedItems.contains(i.id)) ?? false;
    });
  }

  void _toggleSelectAll() {
    _haptics.selectionClick();
    setState(() {
      if (_selectAll) {
        _selectedItems.clear();
      } else {
        _selectedItems = _summary?.items.map((i) => i.id).toSet() ?? {};
      }
      _selectAll = !_selectAll;
    });
  }

  int _calculateSelectedTotal() {
    if (_summary == null) return 0;
    return _summary!.items
        .where((item) => _selectedItems.contains(item.id))
        .fold<int>(0, (sum, item) => sum + item.priceLP);
  }

  Future<bool> _showConfirmDialog(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: context.surfaceColor,
            title: Text(title, style: TextStyle(color: context.textPrimary)),
            content:
                Text(message, style: TextStyle(color: context.textSecondary)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel',
                    style: TextStyle(color: context.textSecondary)),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  // ============================================================================
  // PROMO CODE HANDLING
  // ============================================================================

  Widget _buildPromoCodeInput() {
    if (_appliedPromo != null && _appliedPromo!.isValid) {
      // Promo already applied
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _promoCodeController,
            decoration: InputDecoration(
              hintText: 'Enter promo code',
              hintStyle: TextStyle(color: context.textSecondary),
              prefixIcon: Icon(Icons.local_offer,
                  color: context.iconSecondary, size: 18),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: context.dividerColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: context.dividerColor),
              ),
            ),
            textCapitalization: TextCapitalization.characters,
            style: TextStyle(color: context.textPrimary, fontSize: 14),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: _isValidatingPromo ? null : _applyPromoCode,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.purple,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: _isValidatingPromo
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                )
              : const Text('Apply', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  Future<void> _applyPromoCode() async {
    final code = _promoCodeController.text.trim();
    if (code.isEmpty) {
      _showError('Please enter a promo code');
      return;
    }

    setState(() => _isValidatingPromo = true);
    _haptics.lightImpact();

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      // Calculate the current total
      final total = _summary?.total ?? 0;

      final result = await _promoService.validateCode(
        code: code,
        userId: userId,
        purchaseAmount: total,
      );

      if (result.isValid) {
        setState(() {
          _appliedPromo = result;
          _promoDiscount = result.discountAmount;
        });
        _showSuccess(
            '🎉 Promo code applied! You save ${result.discountAmount} LP');
      } else {
        _showError(result.errorMessage ?? 'Invalid promo code');
      }
    } catch (e) {
      _showError('Error validating code');
    } finally {
      setState(() => _isValidatingPromo = false);
    }
  }

  void _removePromoCode() {
    _haptics.lightImpact();
    setState(() {
      _appliedPromo = null;
      _promoDiscount = 0;
      _promoCodeController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Shopping Cart',
          style: TextStyle(
            color: context.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: context.iconPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_summary != null && _summary!.items.isNotEmpty)
            TextButton.icon(
              onPressed: _clearCart,
              icon: Icon(Icons.delete_sweep, color: context.errorColor),
              label: Text('Clear', style: TextStyle(color: context.errorColor)),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _summary == null || _summary!.items.isEmpty
              ? _buildEmptyCart()
              : _buildCartContent(),
      bottomNavigationBar: _summary != null && _summary!.items.isNotEmpty
          ? _buildCheckoutBar()
          : null,
    );
  }

  Widget _buildEmptyCart() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            size: 80,
            color: context.textTertiary,
          ),
          const SizedBox(height: 16),
          Text(
            'Your cart is empty',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Browse the marketplace to find great content!',
            style: TextStyle(
              color: context.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.storefront, color: Colors.white),
            label: const Text('Browse Marketplace',
                style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartContent() {
    return Column(
      children: [
        // Select All Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: context.surfaceColor,
          child: Row(
            children: [
              Checkbox(
                value: _selectAll,
                onChanged: (_) => _toggleSelectAll(),
                activeColor: AppTheme.primaryColor,
              ),
              Text(
                'Select All (${_summary!.items.length} items)',
                style: TextStyle(
                  color: context.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              if (_summary!.hasDiscount)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.successColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.local_offer,
                          size: 14, color: AppTheme.successColor),
                      const SizedBox(width: 4),
                      Text(
                        '${_summary!.bulkDiscountPercent}% Bulk Discount',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.successColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Bundle Suggestion Banner
        if (_bundlePreview != null)
          BundleSuggestionBanner(
            bundlePreview: _bundlePreview!,
            onApplyBundle: () {
              _haptics.mediumImpact();
              final bundleId = _bundlePreview!['bundleId'] as String?;
              if (bundleId != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        BundleDetailScreen(bundleId: bundleId),
                  ),
                );
              }
            },
            onViewDetails: () {
              _haptics.lightImpact();
              final bundleId = _bundlePreview!['bundleId'] as String?;
              if (bundleId != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        BundleDetailScreen(bundleId: bundleId),
                  ),
                );
              }
            },
          ),

        // Cart Items List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _summary!.items.length,
            itemBuilder: (context, index) {
              final item = _summary!.items[index];
              final isSelected = _selectedItems.contains(item.id);

              return Dismissible(
                key: Key(item.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  color: AppTheme.errorColor,
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
                onDismissed: (_) => _removeItem(item.id),
                child: Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  color: context.surfaceColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected
                          ? AppTheme.primaryColor.withValues(alpha: 0.5)
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(12),
                    leading: Checkbox(
                      value: isSelected,
                      onChanged: (_) => _toggleItemSelection(item.id),
                      activeColor: AppTheme.primaryColor,
                    ),
                    title: Row(
                      children: [
                        Icon(
                          item.type == MarketplaceItemType.deck
                              ? Icons.style
                              : Icons.description,
                          size: 20,
                          color: context.textSecondary,
                        ),
                        const SizedBox(width: 8),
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
                      ],
                    ),
                    subtitle: Text(
                      'by ${item.creatorName}',
                      style: TextStyle(color: context.textSecondary),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${item.priceLP} LP',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.accentColor,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: Icon(Icons.close, color: context.errorColor),
                          onPressed: () => _removeItem(item.id),
                          iconSize: 20,
                        ),
                      ],
                    ),
                    onTap: () => _toggleItemSelection(item.id),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCheckoutBar() {
    final selectedTotal = _calculateSelectedTotal();
    final hasEnoughBalance = selectedTotal <= _userBalance;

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
            // Price Summary
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Subtotal',
                  style: TextStyle(color: context.textSecondary),
                ),
                Text(
                  '${_summary!.subtotal} LP',
                  style: TextStyle(color: context.textPrimary),
                ),
              ],
            ),
            if (_summary!.hasDiscount) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Bulk Discount (${_summary!.bulkDiscountPercent}%)',
                    style: TextStyle(color: AppTheme.successColor),
                  ),
                  Text(
                    '-${_summary!.bulkDiscount} LP',
                    style: TextStyle(color: AppTheme.successColor),
                  ),
                ],
              ),
            ],
            // Promo code display
            if (_promoDiscount > 0 && _appliedPromo != null) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.local_offer,
                          size: 14, color: Colors.purple),
                      const SizedBox(width: 4),
                      Text(
                        'Promo: ${_appliedPromo!.promoCode?.code}',
                        style: const TextStyle(color: Colors.purple),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        '-$_promoDiscount LP',
                        style: const TextStyle(
                            color: Colors.purple, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: _removePromoCode,
                        child: const Icon(Icons.close,
                            size: 16, color: Colors.purple),
                      ),
                    ],
                  ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            // Promo code input
            _buildPromoCodeInput(),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: context.textPrimary,
                  ),
                ),
                Text(
                  '$selectedTotal LP',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.accentColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Your Balance',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.textSecondary,
                  ),
                ),
                Text(
                  '$_userBalance LP',
                  style: TextStyle(
                    fontSize: 12,
                    color: hasEnoughBalance
                        ? context.textSecondary
                        : AppTheme.errorColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Checkout Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isCheckingOut ||
                        !hasEnoughBalance ||
                        _selectedItems.isEmpty
                    ? null
                    : _checkout,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      hasEnoughBalance ? AppTheme.primaryColor : Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isCheckingOut
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        hasEnoughBalance
                            ? 'Checkout (${_selectedItems.length} items)'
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
