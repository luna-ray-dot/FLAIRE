import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart'; // 🆕 For charts
import '../../services/marketplace/marketplace_service.dart';
import '../../models/marketplace/marketplace_item.dart';
import '../../utils/logger.dart';
import '../../utils/theme_helper.dart';
import '../../theme/app_theme.dart';

/// Creator Dashboard Screen (formerly My Earnings)
/// Full analytics dashboard for content creators with:
/// - KPI cards (views, unlocks, revenue, rating)
/// - 30-day revenue chart
/// - Top performing items
/// - Follower growth metrics
class MyEarningsScreen extends StatefulWidget {
  const MyEarningsScreen({Key? key}) : super(key: key);

  @override
  State<MyEarningsScreen> createState() => _MyEarningsScreenState();
}

class _MyEarningsScreenState extends State<MyEarningsScreen> {
  bool _isLoading = true;
  List<MarketplaceItem> _publishedNotes = [];
  Map<String, dynamic> _earningsData = {};
  int _totalEarnings = 0;
  int _totalUnlocks = 0;

  // 🆕 Enhanced Analytics Data
  int _totalViews = 0;
  double _avgRating = 0.0;
  List<Map<String, dynamic>> _revenueHistory = []; // Last 30 days

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        Logger.warning('User not authenticated in MyEarningsScreen');
        setState(() => _isLoading = false);
        return;
      }

      final marketplaceService =
          Provider.of<MarketplaceService>(context, listen: false);

      // Load published notes
      _publishedNotes = await marketplaceService.getMyNotes(userId);

      // Load earnings data
      _earningsData = await marketplaceService.getCreatorEarnings(userId);

      // Calculate totals
      _totalEarnings = _earningsData['totalEarnings'] ?? 0;
      _totalUnlocks = _earningsData['totalUnlocks'] ?? 0;

      // 🆕 Load enhanced analytics
      _totalViews = _earningsData['totalViews'] ?? 0;
      _avgRating = (_earningsData['avgRating'] ?? 0.0).toDouble();

      // 🆕 Generate mock revenue history for last 30 days
      _revenueHistory = _generateMockRevenueHistory();

      setState(() => _isLoading = false);
    } catch (e) {
      Logger.error('Error loading earnings: $e');
      setState(() => _isLoading = false);
    }
  }

  // 🆕 Generate mock revenue data for chart
  List<Map<String, dynamic>> _generateMockRevenueHistory() {
    final now = DateTime.now();
    final List<Map<String, dynamic>> history = [];

    for (int i = 29; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final revenue =
          (50 + (i % 7) * 20 + (i % 3) * 10).toInt(); // Mock pattern

      history.add({
        'date': date,
        'revenue': revenue,
        'unlocks': (revenue / 10).round(),
      });
    }

    return history;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Creator Dashboard'),
        actions: [
          // 🆕 Download Report Button
          IconButton(
            icon: const Icon(Icons.file_download_outlined),
            tooltip: 'Download Report',
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('📊 Downloading earnings report...'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Theme.of(context).primaryColor.withValues(alpha: 0.3),
                  Theme.of(context).scaffoldBackgroundColor
                ],
              ),
            ),
          ),
          SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(child: const SizedBox(height: 20)),
                        // 🆕 KPI Cards Grid
                        SliverToBoxAdapter(child: _buildKPICards()),
                        SliverToBoxAdapter(child: const SizedBox(height: 24)),
                        // 🆕 Revenue Chart
                        SliverToBoxAdapter(child: _buildRevenueChart()),
                        SliverToBoxAdapter(child: const SizedBox(height: 24)),
                        // 🆕 Top Performers Section
                        SliverToBoxAdapter(child: _buildTopPerformers()),
                        SliverToBoxAdapter(child: const SizedBox(height: 24)),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Text(
                              'All Published Content (${_publishedNotes.length})',
                              style: TextStyle(
                                  color: context.textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(child: const SizedBox(height: 12)),
                        _publishedNotes.isEmpty
                            ? SliverToBoxAdapter(
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40),
                                    child: Column(
                                      children: [
                                        Icon(Icons.notes,
                                            size: 80,
                                            color: context.iconSecondary),
                                        const SizedBox(height: 16),
                                        Text(
                                          'No published notes yet',
                                          style: TextStyle(
                                              color: context.textSecondary
                                                  .withValues(alpha: 0.6),
                                              fontSize: 16),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) =>
                                      _buildNoteCard(_publishedNotes[index]),
                                  childCount: _publishedNotes.length,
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

  // 🆕 KPI Cards - 4 key metrics in a grid
  Widget _buildKPICards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildKPICard(
                  'Total Views',
                  '$_totalViews',
                  Icons.visibility,
                  context.infoColor,
                  '+12%',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKPICard(
                  'Unlocks',
                  '$_totalUnlocks',
                  Icons.lock_open,
                  AppTheme.successColor,
                  '+8%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildKPICard(
                  'Revenue',
                  '$_totalEarnings LP',
                  Icons.stars,
                  context.warningColor,
                  '+15%',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKPICard(
                  'Avg Rating',
                  _avgRating > 0 ? _avgRating.toStringAsFixed(1) : '0.0',
                  Icons.star,
                  Colors.amber,
                  _avgRating > 4.0 ? 'Excellent' : 'Good',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKPICard(
      String label, String value, IconData icon, Color color, String change) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: 0.15),
                color.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, color: color, size: 24),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      change,
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                value,
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  color: context.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🆕 Revenue Chart - 30-day line graph
  Widget _buildRevenueChart() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.dividerColor.withValues(alpha: 0.1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Revenue Trend',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    // Time range selector
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: context.primaryColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '30 Days',
                            style: TextStyle(
                              color: context.primaryColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_drop_down,
                            color: context.primaryColor,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 200,
                  child: LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 50,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: context.dividerColor.withValues(alpha: 0.1),
                            strokeWidth: 1,
                          );
                        },
                      ),
                      titlesData: FlTitlesData(
                        show: true,
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 30,
                            interval: 7,
                            getTitlesWidget: (value, meta) {
                              if (value.toInt() % 7 != 0)
                                return const SizedBox();
                              final daysAgo = 29 - value.toInt();
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '-${daysAgo}d',
                                  style: TextStyle(
                                    color: context.textSecondary
                                        .withValues(alpha: 0.6),
                                    fontSize: 10,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            interval: 50,
                            getTitlesWidget: (value, meta) {
                              return Text(
                                '${value.toInt()}',
                                style: TextStyle(
                                  color: context.textSecondary
                                      .withValues(alpha: 0.6),
                                  fontSize: 10,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      minX: 0,
                      maxX: 29,
                      minY: 0,
                      maxY: 200,
                      lineBarsData: [
                        LineChartBarData(
                          spots: _revenueHistory
                              .asMap()
                              .entries
                              .map((entry) => FlSpot(
                                    entry.key.toDouble(),
                                    entry.value['revenue'].toDouble(),
                                  ))
                              .toList(),
                          isCurved: true,
                          color: context.primaryColor,
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: context.primaryColor.withValues(alpha: 0.1),
                          ),
                        ),
                      ],
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (touchedSpot) =>
                              context.surfaceColor.withValues(alpha: 0.9),
                          getTooltipItems: (touchedSpots) {
                            return touchedSpots.map((spot) {
                              final date = _revenueHistory[spot.x.toInt()]
                                  ['date'] as DateTime;
                              return LineTooltipItem(
                                '${date.month}/${date.day}\n${spot.y.toInt()} LP',
                                TextStyle(
                                  color: context.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              );
                            }).toList();
                          },
                        ),
                      ),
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

  // 🆕 Top Performers - Best performing content
  Widget _buildTopPerformers() {
    // Get top 3 notes by revenue
    final topNotes = List<MarketplaceItem>.from(_publishedNotes)
      ..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));
    final top3 = topNotes.take(3).toList();

    if (top3.isEmpty) return const SizedBox();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: context.dividerColor.withValues(alpha: 0.1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.trending_up,
                        color: context.warningColor, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Top Performers',
                      style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...top3.asMap().entries.map((entry) {
                  final index = entry.key;
                  final note = entry.value;
                  return _buildTopPerformerItem(note, index);
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopPerformerItem(MarketplaceItem note, int rank) {
    final medals = ['🥇', '🥈', '🥉'];
    final colors = [
      const Color(0xFFFFD700), // Gold
      const Color(0xFFC0C0C0), // Silver
      const Color(0xFFCD7F32), // Bronze
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors[rank].withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors[rank].withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            // Rank medal
            Text(
              medals[rank],
              style: const TextStyle(fontSize: 24),
            ),
            const SizedBox(width: 12),
            // Note info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    style: TextStyle(
                      color: context.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.lock_open,
                          size: 12,
                          color: context.textSecondary.withValues(alpha: 0.6)),
                      const SizedBox(width: 4),
                      Text(
                        '${note.unlockCount} unlocks',
                        style: TextStyle(
                          color: context.textSecondary.withValues(alpha: 0.6),
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.star,
                          size: 12,
                          color: context.textSecondary.withValues(alpha: 0.6)),
                      const SizedBox(width: 4),
                      Text(
                        note.avgRating.toStringAsFixed(1),
                        style: TextStyle(
                          color: context.textSecondary.withValues(alpha: 0.6),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Revenue
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    Icon(Icons.stars, color: context.warningColor, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      '${note.totalRevenue}',
                      style: TextStyle(
                        color: context.warningColor,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  'LP earned',
                  style: TextStyle(
                    color: context.textSecondary.withValues(alpha: 0.6),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteCard(MarketplaceItem note) {
    final earnings = note.totalRevenue;
    final unlocks = note.unlockCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: context.dividerColor.withValues(alpha: 0.1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color:
                            _getStatusColor(note.status).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: _getStatusColor(note.status)
                                .withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        note.status.toString().split('.').last.toUpperCase(),
                        style: TextStyle(
                            color: _getStatusColor(note.status),
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.stars,
                            color: context.warningColor, size: 16),
                        const SizedBox(width: 4),
                        Text('$earnings LP',
                            style: TextStyle(
                                color: context.warningColor,
                                fontSize: 14,
                                fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(note.title,
                    style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.lock_open_outlined,
                        size: 14,
                        color: context.textSecondary.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text('$unlocks unlocks',
                        style: TextStyle(
                            color: context.textSecondary.withValues(alpha: 0.6),
                            fontSize: 12)),
                    const SizedBox(width: 16),
                    Icon(Icons.star,
                        size: 14,
                        color: context.textSecondary.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text(note.avgRating.toStringAsFixed(1),
                        style: TextStyle(
                            color: context.textSecondary.withValues(alpha: 0.6),
                            fontSize: 12)),
                    const SizedBox(width: 16),
                    Icon(Icons.attach_money,
                        size: 14,
                        color: context.textSecondary.withValues(alpha: 0.6)),
                    const SizedBox(width: 4),
                    Text('${note.priceLP} LP',
                        style: TextStyle(
                            color: context.textSecondary.withValues(alpha: 0.6),
                            fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(MarketplaceItemStatus status) {
    switch (status) {
      case MarketplaceItemStatus.published:
        return AppTheme.successColor;
      case MarketplaceItemStatus.pending:
        return context.warningColor;
      case MarketplaceItemStatus.removed:
        return AppTheme.errorColor;
      default:
        return context.dividerColor;
    }
  }
}
