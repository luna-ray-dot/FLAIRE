# 🎨 BUNDLE DISCOUNT - UI INTEGRATION EXAMPLES

Quick reference guide for implementing Bundle Discount UI features.

---

## 🛒 SHOPPING CART - Bundle Preview Banner

**Location**: `lib/widgets/marketplace/shopping_cart.dart`

```dart
import 'package:flutter/material.dart';
import '../../services/marketplace/marketplace_service.dart';

class ShoppingCart extends StatefulWidget {
  final List<String> cartItemIds;
  
  @override
  _ShoppingCartState createState() => _ShoppingCartState();
}

class _ShoppingCartState extends State<ShoppingCart> {
  final MarketplaceService _marketplaceService = MarketplaceService();
  
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Bundle discount banner
        _buildBundleDiscountBanner(),
        
        // Cart items
        ...widget.cartItemIds.map((id) => CartItemCard(itemId: id)),
        
        // Checkout button
        _buildCheckoutButton(),
      ],
    );
  }
  
  /// 🌟 Bundle Discount Banner
  Widget _buildBundleDiscountBanner() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _marketplaceService.getBundlePreview(widget.cartItemIds),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return SizedBox.shrink();
        }
        
        final preview = snapshot.data!;
        
        // No bundle available
        if (!preview['hasBundles']) {
          return SizedBox.shrink();
        }
        
        // Show bundle savings banner
        return Container(
          margin: EdgeInsets.all(16),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green[700]!, Colors.green[500]!],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withOpacity(0.3),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Icon
              Icon(
                Icons.local_offer,
                color: Colors.white,
                size: 32,
              ),
              SizedBox(width: 12),
              
              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preview['bundleTitle'],
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Save ${preview['discount']} LP (${preview['savingsPercent']}% off)',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                    
                    // Ending soon badge
                    if (preview['isEndingSoon'])
                      Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Icon(Icons.access_time, color: Colors.orange, size: 14),
                            SizedBox(width: 4),
                            Text(
                              'Ending Soon!',
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              
              // Arrow
              Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
            ],
          ),
        );
      },
    );
  }
  
  /// Checkout button
  Widget _buildCheckoutButton() {
    return ElevatedButton(
      onPressed: _handleCheckout,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        padding: EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      ),
      child: Text('Checkout', style: TextStyle(fontSize: 18)),
    );
  }
  
  /// Handle checkout with bundle discount
  Future<void> _handleCheckout() async {
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(child: CircularProgressIndicator()),
      );
      
      // Purchase with auto bundle detection
      final result = await _marketplaceService.purchaseItemsWithBundleDiscount(
        buyerId: currentUserId,
        itemIds: widget.cartItemIds,
        bundleId: null, // Auto-detect best bundle
      );
      
      // Close loading
      Navigator.pop(context);
      
      // Show success
      if (result['bundleApplied']) {
        _showSuccessDialog(
          'Purchase Complete!',
          'You saved ${result['savings']} LP with ${result['bundleTitle']}! 🎉',
        );
      } else {
        _showSuccessDialog('Purchase Complete!', 'Items purchased successfully');
      }
      
      // Clear cart and navigate
      // TODO: Clear cart
      Navigator.pushReplacementNamed(context, '/my-items');
      
    } catch (e) {
      Navigator.pop(context); // Close loading
      _showErrorDialog('Purchase Failed', e.toString());
    }
  }
}
```

---

## 📦 MARKETPLACE ITEM CARD - Bundle Badge

**Location**: `lib/widgets/marketplace/marketplace_item_card.dart`

```dart
import 'package:flutter/material.dart';
import '../../services/marketplace/marketplace_service.dart';

class MarketplaceItemCard extends StatelessWidget {
  final String itemId;
  final MarketplaceService _marketplaceService = MarketplaceService();
  
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Item card content
        Card(
          child: Column(
            children: [
              // Image, title, price, etc.
            ],
          ),
        ),
        
        // Bundle available badge
        _buildBundleBadge(),
      ],
    );
  }
  
  /// 🌟 Bundle Available Badge
  Widget _buildBundleBadge() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _marketplaceService.getEligibleBundles([itemId]),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return SizedBox.shrink();
        }
        
        final bestBundle = snapshot.data!.first;
        
        return Positioned(
          top: 8,
          right: 8,
          child: GestureDetector(
            onTap: () => _showBundleDetails(context, bestBundle),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.local_offer, color: Colors.white, size: 14),
                  SizedBox(width: 4),
                  Text(
                    'Save ${bestBundle['savingsPercent']}%',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
  
  void _showBundleDetails(BuildContext context, Map<String, dynamic> bundle) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(bundle['bundleTitle']),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(bundle['bundleDescription']),
            SizedBox(height: 16),
            Text('Original: ${bundle['originalTotal']} LP'),
            Text('Bundle Price: ${bundle['finalTotal']} LP'),
            Text('You Save: ${bundle['discount']} LP (${bundle['savingsPercent']}%)'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to bundle detail or add to cart
            },
            child: Text('View Bundle'),
          ),
        ],
      ),
    );
  }
}
```

---

## 🎯 BUNDLE DETAIL SCREEN

**Location**: `lib/screens/marketplace/bundle_detail_screen.dart`

```dart
import 'package:flutter/material.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/bundle_discount_service.dart';
import '../../models/marketplace/bundle_discount.dart';

class BundleDetailScreen extends StatefulWidget {
  final String bundleId;
  
  BundleDetailScreen({required this.bundleId});
  
  @override
  _BundleDetailScreenState createState() => _BundleDetailScreenState();
}

class _BundleDetailScreenState extends State<BundleDetailScreen> {
  final BundleDiscountService _bundleService = BundleDiscountService();
  final MarketplaceService _marketplaceService = MarketplaceService();
  
  BundleDiscount? _bundle;
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _loadBundle();
  }
  
  Future<void> _loadBundle() async {
    try {
      final bundle = await _bundleService.getBundleById(widget.bundleId);
      setState(() {
        _bundle = bundle;
        _isLoading = false;
      });
      
      // Track view
      await _bundleService.trackBundleView(widget.bundleId);
    } catch (e) {
      setState(() => _isLoading = false);
      // Show error
    }
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text('Bundle Details')),
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    if (_bundle == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Bundle Details')),
        body: Center(child: Text('Bundle not found')),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: Text(_bundle!.title),
        actions: [
          IconButton(
            icon: Icon(Icons.share),
            onPressed: _shareBundle,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bundle image
            if (_bundle!.imageUrl != null)
              Image.network(
                _bundle!.imageUrl!,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
              ),
            
            // Bundle info
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title
                  Text(
                    _bundle!.title,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  
                  // Description
                  Text(
                    _bundle!.description,
                    style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                  ),
                  SizedBox(height: 16),
                  
                  // Pricing card
                  Card(
                    color: Colors.green[50],
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Original Price:'),
                              Text(
                                '${_bundle!.originalTotalLP} LP',
                                style: TextStyle(
                                  decoration: TextDecoration.lineThrough,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Bundle Price:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                '${_bundle!.bundlePriceLP} LP',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 24,
                                  color: Colors.green,
                                ),
                              ),
                            ],
                          ),
                          Divider(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'You Save:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                              Text(
                                '${_bundle!.originalTotalLP - _bundle!.bundlePriceLP} LP (${_bundle!.savingsPercent}%)',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // Badges
                  SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_bundle!.isNew)
                        Chip(
                          label: Text('NEW'),
                          backgroundColor: Colors.blue,
                          labelStyle: TextStyle(color: Colors.white),
                        ),
                      if (_bundle!.isEndingSoon)
                        Chip(
                          label: Text('ENDING SOON'),
                          backgroundColor: Colors.orange,
                          labelStyle: TextStyle(color: Colors.white),
                        ),
                      if (_bundle!.isFeatured)
                        Chip(
                          label: Text('FEATURED'),
                          backgroundColor: Colors.purple,
                          labelStyle: TextStyle(color: Colors.white),
                        ),
                    ],
                  ),
                  
                  // Items in bundle
                  SizedBox(height: 24),
                  Text(
                    'Included Items (${_bundle!.itemIds.length})',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  
                  // TODO: List items
                  Text('${_bundle!.itemIds.length} items included'),
                  
                  // Stats
                  if (_bundle!.purchaseCount > 0) ...[
                    SizedBox(height: 24),
                    Text(
                      'Bundle Stats',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 8),
                    Text('${_bundle!.purchaseCount} purchases'),
                    if (_bundle!.avgRating > 0)
                      Row(
                        children: [
                          Icon(Icons.star, color: Colors.amber, size: 16),
                          SizedBox(width: 4),
                          Text('${_bundle!.avgRating.toStringAsFixed(1)} (${_bundle!.ratingCount} reviews)'),
                        ],
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      
      // Purchase button
      bottomNavigationBar: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _handlePurchase,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            padding: EdgeInsets.symmetric(vertical: 16),
          ),
          child: Text(
            'Buy Bundle - ${_bundle!.bundlePriceLP} LP',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
  
  Future<void> _handlePurchase() async {
    // Track cart add
    await _bundleService.trackCartAdd(widget.bundleId);
    
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => Center(child: CircularProgressIndicator()),
      );
      
      // Purchase bundle
      final result = await _marketplaceService.purchaseItemsWithBundleDiscount(
        buyerId: currentUserId,
        itemIds: _bundle!.itemIds,
        bundleId: widget.bundleId,
      );
      
      // Close loading
      Navigator.pop(context);
      
      // Show success
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Purchase Complete! 🎉'),
          content: Text('You saved ${result['savings']} LP!'),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pushReplacementNamed(context, '/my-items');
              },
              child: Text('View My Items'),
            ),
          ],
        ),
      );
    } catch (e) {
      Navigator.pop(context); // Close loading
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Purchase Failed'),
          content: Text(e.toString()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK'),
            ),
          ],
        ),
      );
    }
  }
  
  void _shareBundle() {
    // TODO: Implement sharing
  }
}
```

---

## 📚 MORE EXAMPLES

See the full integration documentation:
- `✅_BUNDLE_MARKETPLACE_INTEGRATION_COMPLETE.md` - Complete API reference
- `✅_BUNDLE_DISCOUNTS_PROGRESS.md` - Implementation progress

---

## 🎯 QUICK REFERENCE

### Get Bundle Preview (for cart)
```dart
final preview = await marketplaceService.getBundlePreview(cartItemIds);
if (preview['hasBundles']) {
  // Show banner with preview['bundleTitle'], preview['discount']
}
```

### Purchase with Bundle
```dart
final result = await marketplaceService.purchaseItemsWithBundleDiscount(
  buyerId: userId,
  itemIds: itemIds,
  bundleId: null, // Auto-detect
);
```

### Find All Eligible Bundles
```dart
final bundles = await marketplaceService.getEligibleBundles(itemIds);
// Returns sorted by discount (highest first)
```

---

*UI Examples Created: December 19, 2025*  
*Ready for implementation in Tasks 4-6* 🚀
