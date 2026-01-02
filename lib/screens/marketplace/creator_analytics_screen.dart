import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../models/marketplace/lp_transaction.dart';
import '../../services/marketplace/marketplace_service.dart';
import '../../services/marketplace/lp_economy_service.dart';
import '../../utils/haptics_service.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/marketplace/analytics_charts.dart';

/// Creator Analytics Dashboard
///
/// Comprehensive analytics view for content creators
class CreatorAnalyticsScreen extends StatefulWidget {
  final String creatorId;

  const CreatorAnalyticsScreen({
    super.key,
    required this.creatorId,
  });

  @override
  State<CreatorAnalyticsScreen> createState() => _CreatorAnalyticsScreenState();
}

class _CreatorAnalyticsScreenState extends State<CreatorAnalyticsScreen>
    with SingleTickerProviderStateMixin {
  final MarketplaceService _marketplaceService = MarketplaceService();
  final LPEconomyService _lpService = LPEconomyService();
  final HapticsService _haptics = HapticsService();

  late TabController _tabController;
  bool _isLoading = true;
  String _selectedPeriod = '7d';

  // Analytics data
  int _totalEarnings = 0;
  int _totalSales = 0;
  int _totalViews = 0;
  int _followerCount = 0;
  double _avgRating = 0.0;
  List<EarningsDataPoint> _earningsData = [];
  List<ItemPerformanceData> _itemPerformance = [];
  List<CategoryData> _categoryBreakdown = [];
  List<MarketplaceItem> _topItems = [];

  // Trends (% change from previous period)
  double _earningsTrend = 0;
  double _salesTrend = 0;
  double _viewsTrend = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      // Load creator stats
      final stats = await _marketplaceService.getCreatorStats(widget.creatorId);
      final earnings = await _lpService.getEarningsHistory(
        widget.creatorId,
        period: _selectedPeriod,
      );
      final items = await _marketplaceService.getCreatorItems(
        creatorId: widget.creatorId,
        limit: 100,
      );
      final categoryStats =
          await _marketplaceService.getCreatorCategoryStats(widget.creatorId);

      // Get follower count
      final followerCount = await _getFollowerCount();

      // Calculate trends by comparing with previous period
      final trends = await _calculateTrends(stats, items);

      // Build earnings chart data
      final earningsData = _buildEarningsData(earnings);

      // Build item performance data
      final itemPerformance = items.map((item) {
        return ItemPerformanceData(
          id: item.id,
          title: item.title,
          views: item.viewCount,
          purchases: item.unlockCount,
          rating: item.avgRating,
          earnings: item.priceLP * item.unlockCount,
        );
      }).toList()
        ..sort((a, b) => b.views.compareTo(a.views));

      // Build category breakdown
      final categoryData = categoryStats.entries.map((entry) {
        return CategoryData(
          name: entry.key,
          value: entry.value,
          color: _getCategoryColor(entry.key),
        );
      }).toList();

      if (mounted) {
        setState(() {
          _totalEarnings = stats.totalRevenue;
          _totalSales = stats.totalSales;
          _totalViews =
              items.fold<int>(0, (total, item) => total + item.viewCount);
          _followerCount = followerCount;
          _avgRating = stats.avgRating;
          _earningsTrend = trends['earningsTrend'] ?? 0.0;
          _salesTrend = trends['salesTrend'] ?? 0.0;
          _viewsTrend = trends['viewsTrend'] ?? 0.0;
          _earningsData = earningsData;
          _itemPerformance = itemPerformance.take(10).toList();
          _categoryBreakdown = categoryData;
          _topItems = items.take(5).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading analytics: $e')),
        );
      }
    }
  }

  /// Get follower count for the creator
  Future<int> _getFollowerCount() async {
    try {
      final firestore = FirebaseFirestore.instance;
      final snapshot = await firestore
          .collection('creator_follows')
          .where('creatorId', isEqualTo: widget.creatorId)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      return 0;
    }
  }

  /// Calculate trends by comparing current period with previous period
  Future<Map<String, double>> _calculateTrends(
      CreatorStats currentStats, List<MarketplaceItem> currentItems) async {
    try {
      // Get previous period stats
      final previousItems = await _marketplaceService.getCreatorItems(
        creatorId: widget.creatorId,
        limit: 100,
      );

      // Filter items published within previous period for views calculation
      int previousTotalViews = 0;
      int previousTotalSales = 0;
      int previousTotalRevenue = 0;

      for (final item in previousItems) {
        // For a proper trend, we'd need historical snapshots
        // For now, we'll estimate based on current data and time ratios
        final itemAge = DateTime.now().difference(item.publishedAt).inDays;
        if (itemAge > _getPeriodDays()) {
          // Estimate previous period metrics (simplified)
          final ratio = _getPeriodDays() / itemAge.toDouble();
          previousTotalViews += (item.viewCount * (1 - ratio)).toInt();
          previousTotalSales += (item.unlockCount * (1 - ratio)).toInt();
          previousTotalRevenue += (item.totalRevenue * (1 - ratio)).toInt();
        }
      }

      // Calculate percentage changes
      final earningsTrend = _calculatePercentageChange(
        previousTotalRevenue.toDouble(),
        currentStats.totalRevenue.toDouble(),
      );
      final salesTrend = _calculatePercentageChange(
        previousTotalSales.toDouble(),
        currentStats.totalSales.toDouble(),
      );
      final currentTotalViews =
          currentItems.fold<int>(0, (total, item) => total + item.viewCount);
      final viewsTrend = _calculatePercentageChange(
        previousTotalViews.toDouble(),
        currentTotalViews.toDouble(),
      );

      return {
        'earningsTrend': earningsTrend,
        'salesTrend': salesTrend,
        'viewsTrend': viewsTrend,
      };
    } catch (e) {
      return {
        'earningsTrend': 0.0,
        'salesTrend': 0.0,
        'viewsTrend': 0.0,
      };
    }
  }

  double _calculatePercentageChange(double oldValue, double newValue) {
    if (oldValue == 0) return newValue > 0 ? 100.0 : 0.0;
    return ((newValue - oldValue) / oldValue) * 100;
  }

  int _getPeriodDays() {
    switch (_selectedPeriod) {
      case '7d':
        return 7;
      case '30d':
        return 30;
      case '90d':
        return 90;
      case 'all':
        return 365; // Default to 1 year for "all time"
      default:
        return 7;
    }
  }

  List<EarningsDataPoint> _buildEarningsData(List<LPTransaction> earnings) {
    // Group by day and create data points
    final grouped = <String, double>{};
    for (final transaction in earnings) {
      final date = transaction.timestamp;
      final key = '${date.month}/${date.day}';
      grouped[key] = (grouped[key] ?? 0) + transaction.amount;
    }

    return grouped.entries.map((entry) {
      return EarningsDataPoint(
        label: entry.key,
        value: entry.value.toInt(),
        date: DateTime.now(), // Simplified
      );
    }).toList();
  }

  Color _getCategoryColor(String category) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
      Colors.amber,
      Colors.pink,
    ];
    return colors[category.hashCode % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          _buildSliverAppBar(),
        ],
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildOverviewTab(),
                  _buildItemsTab(),
                  _buildAudienceTab(),
                ],
              ),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: AppTheme.backgroundColor,
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            // Gradient background
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.accentColor.withValues(alpha: 0.3),
                    Colors.purple.withValues(alpha: 0.2),
                    AppTheme.backgroundColor,
                  ],
                ),
              ),
            ),
            // Content
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 50),
                    // Title
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.accentColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.analytics,
                            color: AppTheme.accentColor,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Creator Analytics',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Track your performance',
                              style: TextStyle(
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Spacer(),
                    // Period selector
                    _buildPeriodSelector(),
                    const SizedBox(height: 16),
                    // Summary stats
                    _buildSummaryStats(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottom: TabBar(
        controller: _tabController,
        indicatorColor: AppTheme.accentColor,
        labelColor: AppTheme.accentColor,
        unselectedLabelColor: context.textSecondary,
        tabs: const [
          Tab(text: 'Overview'),
          Tab(text: 'Items'),
          Tab(text: 'Audience'),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return Row(
      children: [
        _buildPeriodChip('7d', '7 Days'),
        const SizedBox(width: 8),
        _buildPeriodChip('30d', '30 Days'),
        const SizedBox(width: 8),
        _buildPeriodChip('90d', '90 Days'),
        const SizedBox(width: 8),
        _buildPeriodChip('all', 'All Time'),
      ],
    );
  }

  Widget _buildPeriodChip(String value, String label) {
    final isSelected = _selectedPeriod == value;
    return GestureDetector(
      onTap: () {
        _haptics.lightImpact();
        setState(() => _selectedPeriod = value);
        _loadData();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.accentColor.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? AppTheme.accentColor
                : Colors.white.withValues(alpha: 0.2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.accentColor : Colors.white70,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryStats() {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryStat(
            Icons.monetization_on,
            '$_totalEarnings',
            'LP Earned',
            AppTheme.accentColor,
          ),
        ),
        Expanded(
          child: _buildSummaryStat(
            Icons.shopping_bag,
            '$_totalSales',
            'Sales',
            Colors.green,
          ),
        ),
        Expanded(
          child: _buildSummaryStat(
            Icons.visibility,
            '$_totalViews',
            'Views',
            Colors.blue,
          ),
        ),
        Expanded(
          child: _buildSummaryStat(
            Icons.people,
            '$_followerCount',
            'Followers',
            Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryStat(
      IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Stat cards with trends
          Row(
            children: [
              Expanded(
                child: StatCardWithTrend(
                  title: 'Earnings',
                  value: '$_totalEarnings LP',
                  trend: _earningsTrend,
                  icon: Icons.monetization_on,
                  color: AppTheme.accentColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCardWithTrend(
                  title: 'Sales',
                  value: '$_totalSales',
                  trend: _salesTrend,
                  icon: Icons.shopping_bag,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCardWithTrend(
                  title: 'Views',
                  value: '$_totalViews',
                  trend: _viewsTrend,
                  icon: Icons.visibility,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCardWithTrend(
                  title: 'Avg Rating',
                  value: _avgRating.toStringAsFixed(1),
                  trend: 0,
                  icon: Icons.star,
                  color: Colors.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Earnings chart
          EarningsLineChart(
            data: _earningsData,
            title: 'Earnings Over Time',
          ),
          const SizedBox(height: 24),

          // Category breakdown
          CategoryDonutChart(
            categories: _categoryBreakdown,
            title: 'Sales by Subject',
          ),
        ],
      ),
    );
  }

  Widget _buildItemsTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Item performance chart
          ItemPerformanceChart(
            items: _itemPerformance,
            title: 'Item Performance',
          ),
          const SizedBox(height: 24),

          // Top items list
          _buildTopItemsSection(),
        ],
      ),
    );
  }

  Widget _buildTopItemsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.emoji_events, color: Colors.amber),
              SizedBox(width: 8),
              Text(
                'Top Performing Items',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_topItems.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No items yet',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                ),
              ),
            )
          else
            ...List.generate(_topItems.length, (index) {
              final item = _topItems[index];
              return _buildTopItemRow(index + 1, item);
            }),
        ],
      ),
    );
  }

  Widget _buildTopItemRow(int rank, MarketplaceItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Rank
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: rank <= 3
                  ? [Colors.amber, Colors.grey.shade400, Colors.brown][rank - 1]
                      .withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '#$rank',
                style: TextStyle(
                  color: rank <= 3
                      ? [
                          Colors.amber,
                          Colors.grey.shade400,
                          Colors.brown
                        ][rank - 1]
                      : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Item info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Icon(Icons.lock_open,
                        size: 12, color: context.iconSecondary),
                    const SizedBox(width: 4),
                    Text(
                      '${item.unlockCount} sales',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Icon(Icons.star, size: 12, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      item.avgRating.toStringAsFixed(1),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Earnings
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${item.priceLP * item.unlockCount} LP',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudienceTab() {
    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Follower stats
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.purple.withValues(alpha: 0.2),
                  Colors.blue.withValues(alpha: 0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.purple.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.3),
                    shape: BoxShape.circle,
                  ),
                  child:
                      const Icon(Icons.people, color: Colors.purple, size: 32),
                ),
                const SizedBox(width: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_followerCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Total Followers',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Engagement metrics
          _buildEngagementSection(),
        ],
      ),
    );
  }

  Widget _buildEngagementSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Engagement Metrics',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _buildEngagementRow(
            'View to Purchase Rate',
            _totalViews > 0 ? (_totalSales / _totalViews * 100) : 0,
            Colors.green,
          ),
          const SizedBox(height: 16),
          _buildEngagementRow(
            'Average Rating',
            _avgRating * 20, // Convert to percentage
            Colors.amber,
          ),
          const SizedBox(height: 16),
          _buildEngagementRow(
            'Follower Engagement',
            _followerCount > 0
                ? (_totalSales / _followerCount * 100).clamp(0, 100)
                : 0,
            Colors.purple,
          ),
        ],
      ),
    );
  }

  Widget _buildEngagementRow(String label, double percentage, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (percentage / 100).clamp(0.0, 1.0),
          backgroundColor: Colors.white.withValues(alpha: 0.1),
          valueColor: AlwaysStoppedAnimation<Color>(color),
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}
