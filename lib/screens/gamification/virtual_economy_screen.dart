// ignore_for_file: duplicate_import
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/enhanced_gamification_service.dart';
import '../../models/gamification.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class VirtualEconomyScreen extends StatefulWidget {
  const VirtualEconomyScreen({super.key});

  @override
  State<VirtualEconomyScreen> createState() => _VirtualEconomyScreenState();
}

class _VirtualEconomyScreenState extends State<VirtualEconomyScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'all';
  String _selectedSortBy = 'price';

  @override
  void initState() {
    super.initState();
    _loadVirtualStore();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadVirtualStore() async {
    final service = context.read<EnhancedGamificationService>();
    await service.getVirtualStore();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Virtual Economy',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_balance_wallet),
            onPressed: _showWalletDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Frosted info banner (uses dart:ui ImageFilter.blur)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                child: Text(
                  'Track your progress and explore features.',
                  style: glassTextStyle(
                    ResponsiveTypography.body1(context),
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          _buildWalletSummary(),
          _buildSearchAndFilters(),
          Expanded(
            child: Consumer<EnhancedGamificationService>(
              builder: (context, service, child) {
                if (service.isLoading) {
                  return const LoadingWidget();
                }

                if (service.hasError) {
                  return ErrorDisplay(
                    message:
                        service.errorMessage ?? 'Failed to load virtual store',
                    onRetry: _loadVirtualStore,
                  );
                }

                final items = _filterAndSortItems(service.virtualStore);

                if (items.isEmpty) {
                  return _buildEmptyState();
                }

                return RefreshIndicator(
                  onRefresh: _loadVirtualStore,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _buildStoreItemCard(item);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletSummary() {
    return Consumer<EnhancedGamificationService>(
      builder: (context, service, child) {
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).primaryColor,
                Theme.of(context).primaryColor.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance_wallet,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Study Coins',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                    ),
                    Text(
                      '${service.userCoins}',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Daily Earnings',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                  ),
                  Text(
                    '+${service.dailyEarnings}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.green[200],
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search items...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
            ),
            onChanged: (value) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All Items')),
                    DropdownMenuItem(
                        value: 'cosmetics', child: Text('Cosmetics')),
                    DropdownMenuItem(
                        value: 'powerups', child: Text('Power-ups')),
                    DropdownMenuItem(value: 'themes', child: Text('Themes')),
                    DropdownMenuItem(value: 'badges', child: Text('Badges')),
                    DropdownMenuItem(
                        value: 'tools', child: Text('Study Tools')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedCategory = value ?? 'all';
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedSortBy,
                  decoration: const InputDecoration(
                    labelText: 'Sort By',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'price', child: Text('Price')),
                    DropdownMenuItem(value: 'name', child: Text('Name')),
                    DropdownMenuItem(
                        value: 'popularity', child: Text('Popularity')),
                    DropdownMenuItem(value: 'newest', child: Text('Newest')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedSortBy = value ?? 'price';
                    });
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.store_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Items Available',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Check back later for new items in the virtual store',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreItemCard(VirtualItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _getItemColor(item.category).withValues(alpha: 0.1),
                  ),
                  child: Icon(
                    _getItemIcon(item.category),
                    size: 40,
                    color: _getItemColor(item.category),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      Text(
                        item.description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _getItemColor(item.category)
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              item.category.toUpperCase(),
                              style: TextStyle(
                                color: _getItemColor(item.category),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_isLimited(item))
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'LIMITED',
                                style: TextStyle(
                                  color: Colors.red,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.monetization_on,
                          color: Colors.amber[600],
                          size: 20,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${item.price}',
                          style: ResponsiveTypography.headline2(context)
                              .copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed:
                          _isOwned(item) ? null : () => _purchaseItem(item),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: _isOwned(item)
                              ? Colors.grey
                              : Theme.of(context).primaryColor),
                      child: Text(
                        _isOwned(item) ? 'Owned' : 'Buy',
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (_effects(item).isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Effects:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _effects(item)
                    .map((effect) => Chip(
                          label: Text(
                            effect,
                            style: const TextStyle(fontSize: 12),
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: Colors.blue.withValues(alpha: 0.1),
                        ))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _isOwned(VirtualItem item) {
    // Placeholder: determine owned by price 0 or category rule
    return item.price == 0;
  }

  bool _isLimited(VirtualItem item) {
    // Placeholder: treat badges as limited
    return item.category.toLowerCase() == 'badges';
  }

  List<String> _effects(VirtualItem item) {
    // Placeholder: effects from description keywords
    final List<String> effects = [];
    if (item.category.toLowerCase() == 'powerups') {
      effects.add('XP Boost');
    }
    return effects;
  }

  void _showWalletDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Wallet'),
        content: Consumer<EnhancedGamificationService>(
          builder: (context, service, child) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildWalletInfo('Study Coins', '${service.userCoins}',
                    Icons.monetization_on, Colors.amber),
                const SizedBox(height: 16),
                _buildWalletInfo('Daily Earnings', '+${service.dailyEarnings}',
                    Icons.trending_up, Colors.green),
                const SizedBox(height: 16),
                _buildWalletInfo('Weekly Goal', '${service.weeklyGoal}',
                    Icons.flag, Colors.blue),
                const SizedBox(height: 16),
                _buildWalletInfo('Total Spent', '${service.totalSpent}',
                    Icons.shopping_cart, Colors.red),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletInfo(
      String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _purchaseItem(VirtualItem item) async {
    final service = context.read<EnhancedGamificationService>();

    if (service.userCoins < item.price) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough Study Coins!')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Purchase Item'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Are you sure you want to buy ${item.name}?'),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Price:'),
                Row(
                  children: [
                    Icon(Icons.monetization_on,
                        color: Colors.amber[600], size: 20),
                    const SizedBox(width: 4),
                    Text('${item.price}'),
                  ],
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Your Coins:'),
                Row(
                  children: [
                    Icon(Icons.monetization_on,
                        color: Colors.amber[600], size: 20),
                    const SizedBox(width: 4),
                    Text('${service.userCoins}'),
                  ],
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Remaining:'),
                Row(
                  children: [
                    Icon(Icons.monetization_on,
                        color: Colors.amber[600], size: 20),
                    const SizedBox(width: 4),
                    Text('${service.userCoins - item.price}'),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Purchase'),
          ),
        ],
      ),
    );

    if (confirmed ?? false) {
      try {
        await service.purchaseItem(item.id, item.price);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Successfully purchased ${item.name}!')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to purchase item: $e')),
          );
        }
      }
    }
  }

  List<VirtualItem> _filterAndSortItems(List<VirtualItem> items) {
    var filteredItems = items;

    // Filter by search query
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filteredItems = filteredItems
          .where((item) =>
              item.name.toLowerCase().contains(query) ||
              item.description.toLowerCase().contains(query))
          .toList();
    }

    // Filter by category
    if (_selectedCategory != 'all') {
      filteredItems = filteredItems
          .where((item) => item.category.toLowerCase() == _selectedCategory)
          .toList();
    }

    // Sort items
    switch (_selectedSortBy) {
      case 'price':
        filteredItems.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'name':
        filteredItems.sort((a, b) => a.name.compareTo(b.name));
        break;
      case 'popularity':
        filteredItems
            .sort((a, b) => b.purchaseCount.compareTo(a.purchaseCount));
        break;
      case 'newest':
        filteredItems.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
    }

    return filteredItems;
  }

  Color _getItemColor(String category) {
    switch (category.toLowerCase()) {
      case 'cosmetics':
        return Colors.pink;
      case 'powerups':
        return Colors.orange;
      case 'themes':
        return Colors.purple;
      case 'badges':
        return Colors.amber;
      case 'tools':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getItemIcon(String category) {
    switch (category.toLowerCase()) {
      case 'cosmetics':
        return Icons.palette;
      case 'powerups':
        return Icons.flash_on;
      case 'themes':
        return Icons.color_lens;
      case 'badges':
        return Icons.workspace_premium;
      case 'tools':
        return Icons.build;
      default:
        return Icons.shopping_bag;
    }
  }
}
