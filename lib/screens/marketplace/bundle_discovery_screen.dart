import 'package:flutter/material.dart';
import '../../models/marketplace/bundle_discount.dart';
import '../../services/marketplace/bundle_discount_service.dart';
import '../../widgets/marketplace/bundle_card.dart';
import 'bundle_detail_screen.dart';

class BundleDiscoveryScreen extends StatefulWidget {
  const BundleDiscoveryScreen({super.key});

  @override
  State<BundleDiscoveryScreen> createState() => _BundleDiscoveryScreenState();
}

class _BundleDiscoveryScreenState extends State<BundleDiscoveryScreen>
    with SingleTickerProviderStateMixin {
  final BundleDiscountService _bundleService = BundleDiscountService();
  late TabController _tabController;

  String _sortBy = 'savings';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Bundle Deals'),
        actions: [
          IconButton(
              icon: Icon(Icons.shopping_cart_outlined),
              onPressed: () =>
                  Navigator.pushNamed(context, '/marketplace/cart')),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            Tab(text: 'All Bundles'),
            Tab(text: '⚡ Flash Sales'),
            Tab(text: '🔥 Best Deals'),
            Tab(text: '📈 Trending'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildFiltersBar(),
          Divider(height: 1),
          Expanded(child: _buildBundlesList()),
        ],
      ),
    );
  }

  Widget _buildFiltersBar() {
    return Container(
      padding: EdgeInsets.all(16),
      child: DropdownButtonFormField<String>(
        initialValue: _sortBy,
        decoration: InputDecoration(
          labelText: 'Sort By',
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        ),
        items: [
          DropdownMenuItem(value: 'savings', child: Text('Best Savings')),
          DropdownMenuItem(value: 'popularity', child: Text('Most Popular')),
          DropdownMenuItem(value: 'newest', child: Text('Newest')),
        ],
        onChanged: (value) => setState(() => _sortBy = value!),
      ),
    );
  }

  Widget _buildBundlesList() {
    return StreamBuilder<List<BundleDiscount>>(
      stream: _bundleService.getActiveBundles(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(child: Text('No bundles available'));
        }

        List<BundleDiscount> bundles = snapshot.data!;

        if (_tabController.index == 1) {
          bundles =
              bundles.where((b) => b.type == BundleType.flashSale).toList();
        } else if (_tabController.index == 2) {
          bundles.sort((a, b) => b.savingsPercent.compareTo(a.savingsPercent));
        } else if (_tabController.index == 3) {
          bundles.sort((a, b) => b.purchaseCount.compareTo(a.purchaseCount));
        }

        return GridView.builder(
          padding: EdgeInsets.all(16),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _getCrossAxisCount(context),
            childAspectRatio: 0.75,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: bundles.length,
          itemBuilder: (context, index) {
            final bundle = bundles[index];
            return BundleCard(
              bundle: bundle,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) =>
                          BundleDetailScreen(bundleId: bundle.id))),
              onAddToCart: () => _addToCart(bundle),
            );
          },
        );
      },
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 1200) return 4;
    if (width > 800) return 3;
    if (width > 600) return 2;
    return 1;
  }

  Future<void> _addToCart(BundleDiscount bundle) async {
    await _bundleService.trackCartAdd(bundle.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Bundle added to cart!'),
            backgroundColor: Colors.green),
      );
    }
  }
}
