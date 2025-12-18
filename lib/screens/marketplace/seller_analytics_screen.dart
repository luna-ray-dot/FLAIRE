import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';

/// 📊 Seller Analytics Screen
/// Shows seller's marketplace performance and earnings
class SellerAnalyticsScreen extends StatefulWidget {
  const SellerAnalyticsScreen({super.key});

  @override
  State<SellerAnalyticsScreen> createState() => _SellerAnalyticsScreenState();
}

class _SellerAnalyticsScreenState extends State<SellerAnalyticsScreen> {
  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final userId = authProvider.user?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seller Analytics'),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('escrow_transactions')
            .where('sellerId', isEqualTo: userId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading analytics: ${snapshot.error}',
                    style: TextStyle(color: Colors.grey[700]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final transactions = snapshot.data?.docs ?? [];

          if (transactions.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    color: Colors.grey[400],
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No sales yet',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Start selling to see your analytics',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ],
              ),
            );
          }

          return _buildAnalytics(userId, transactions);
        },
      ),
    );
  }

  Widget _buildAnalytics(String userId, List<DocumentSnapshot> transactions) {
    // Calculate metrics
    final totalSales = transactions.length;
    final releasedTransactions = transactions
        .where((t) => (t.data() as Map)['status'] == 'released')
        .toList();
    final heldTransactions = transactions
        .where((t) => (t.data() as Map)['status'] == 'held')
        .toList();
    final refundedTransactions = transactions
        .where((t) => (t.data() as Map)['status'] == 'refunded')
        .toList();

    final totalRevenue = releasedTransactions.fold<double>(
      0.0,
      (sum, t) => sum + ((t.data() as Map)['amount'] as num).toDouble(),
    );
    final pendingEscrow = heldTransactions.fold<double>(
      0.0,
      (sum, t) => sum + ((t.data() as Map)['amount'] as num).toDouble(),
    );
    final refundedAmount = refundedTransactions.fold<double>(
      0.0,
      (sum, t) => sum + ((t.data() as Map)['amount'] as num).toDouble(),
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatsGrid(
            totalSales,
            totalRevenue,
            pendingEscrow,
            refundedAmount,
          ),
          const SizedBox(height: 24),
          _buildRevenueChart(transactions),
          const SizedBox(height: 24),
          _buildItemTypeBreakdown(userId),
          const SizedBox(height: 24),
          _buildActiveListings(userId),
          const SizedBox(height: 24),
          _buildRecentTransactions(transactions),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(
    int totalSales,
    double totalRevenue,
    double pendingEscrow,
    double refundedAmount,
  ) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard(
          'Total Sales',
          totalSales.toString(),
          Icons.shopping_cart,
          Colors.blue,
        ),
        _buildStatCard(
          'Total Revenue',
          '\$${totalRevenue.toStringAsFixed(2)}',
          Icons.attach_money,
          Colors.green,
        ),
        _buildStatCard(
          'Pending Escrow',
          '\$${pendingEscrow.toStringAsFixed(2)}',
          Icons.lock_clock,
          Colors.orange,
        ),
        _buildStatCard(
          'Refunded',
          '\$${refundedAmount.toStringAsFixed(2)}',
          Icons.money_off,
          Colors.red,
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueChart(List<DocumentSnapshot> transactions) {
    // Group by month
    final Map<String, double> monthlyRevenue = {};
    final now = DateTime.now();

    for (var t in transactions) {
      final data = t.data() as Map<String, dynamic>;
      if (data['status'] == 'released') {
        final timestamp =
            (data['releasedAt'] ?? data['createdAt']) as Timestamp?;
        if (timestamp != null) {
          final date = timestamp.toDate();
          if (date.isAfter(now.subtract(const Duration(days: 180)))) {
            final key = '${date.year}-${date.month.toString().padLeft(2, '0')}';
            monthlyRevenue[key] =
                (monthlyRevenue[key] ?? 0) + (data['amount'] as num).toDouble();
          }
        }
      }
    }

    if (monthlyRevenue.isEmpty) {
      return const SizedBox.shrink();
    }

    final sortedKeys = monthlyRevenue.keys.toList()..sort();
    final spots = <FlSpot>[];
    for (var i = 0; i < sortedKeys.length; i++) {
      spots.add(FlSpot(i.toDouble(), monthlyRevenue[sortedKeys[i]]!));
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.show_chart, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  'Revenue Trend (Last 6 Months)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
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
                        color: Colors.grey[300]!,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '\$${value.toInt()}',
                            style: const TextStyle(fontSize: 10),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 &&
                              value.toInt() < sortedKeys.length) {
                            final key = sortedKeys[value.toInt()];
                            final parts = key.split('-');
                            return Text(
                              '${parts[1]}/${parts[0].substring(2)}',
                              style: const TextStyle(fontSize: 10),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: AppTheme.primaryColor,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemTypeBreakdown(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: userId)
          .where('status', isEqualTo: 'approved')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final items = snapshot.data!.docs;
        final Map<String, int> typeCount = {};

        for (var item in items) {
          final type = (item.data() as Map)['type'] as String? ?? 'other';
          typeCount[type] = (typeCount[type] ?? 0) + 1;
        }

        return Card(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.pie_chart, color: AppTheme.primaryColor),
                    SizedBox(width: 8),
                    Text(
                      'Items by Type',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 200,
                  child: PieChart(
                    PieChartData(
                      sections: _buildPieChartSections(typeCount),
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _buildLegend(typeCount),
              ],
            ),
          ),
        );
      },
    );
  }

  List<PieChartSectionData> _buildPieChartSections(Map<String, int> typeCount) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
    ];

    final entries = typeCount.entries.toList();
    return List.generate(entries.length, (index) {
      final entry = entries[index];
      final color = colors[index % colors.length];
      return PieChartSectionData(
        value: entry.value.toDouble(),
        title: '${entry.value}',
        color: color,
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    });
  }

  Widget _buildLegend(Map<String, int> typeCount) {
    final colors = [
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.red,
      Colors.teal,
    ];

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: typeCount.entries.toList().asMap().entries.map((entry) {
        final index = entry.key;
        final type = entry.value.key;
        final count = entry.value.value;
        final color = colors[index % colors.length];

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '${_formatTypeName(type)} ($count)',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        );
      }).toList(),
    );
  }

  String _formatTypeName(String type) {
    switch (type) {
      case 'flashcards':
        return 'Flashcards';
      case 'notes':
        return 'Notes';
      case 'past_papers':
        return 'Past Papers';
      case 'study_guide':
        return 'Study Guides';
      default:
        return type;
    }
  }

  Widget _buildActiveListings(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('marketplace_items')
          .where('creatorId', isEqualTo: userId)
          .where('status', isEqualTo: 'approved')
          .snapshots(),
      builder: (context, snapshot) {
        final count = snapshot.data?.docs.length ?? 0;

        return Card(
          elevation: 2,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.storefront,
                    color: AppTheme.primaryColor,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$count',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      Text(
                        'Active Listings',
                        style: TextStyle(
                          color: Colors.grey[700],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRecentTransactions(List<DocumentSnapshot> transactions) {
    final recentTransactions = transactions.take(5).toList();

    if (recentTransactions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.receipt_long, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  'Recent Transactions',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...recentTransactions.map((t) => _buildTransactionTile(t)),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionTile(DocumentSnapshot transaction) {
    final data = transaction.data() as Map<String, dynamic>;
    final amount = (data['amount'] as num).toDouble();
    final status = data['status'] as String;
    final itemId = data['itemId'] as String;
    final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

    Color statusColor;
    IconData statusIcon;
    switch (status) {
      case 'held':
        statusColor = Colors.orange;
        statusIcon = Icons.lock_clock;
        break;
      case 'released':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'refunded':
        statusColor = Colors.red;
        statusIcon = Icons.money_off;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.info;
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('marketplace_items')
          .doc(itemId)
          .get(),
      builder: (context, itemSnapshot) {
        final itemTitle =
            itemSnapshot.data?.get('title') as String? ?? 'Unknown Item';

        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(statusIcon, color: statusColor),
          title: Text(
            itemTitle,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            createdAt != null
                ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
                : 'Date unknown',
            style: const TextStyle(fontSize: 12),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '\$${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
