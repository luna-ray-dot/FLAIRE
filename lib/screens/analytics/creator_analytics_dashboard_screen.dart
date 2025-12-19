// Creator Analytics Dashboard Screen
// Main dashboard with tabbed navigation for comprehensive analytics

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../../models/analytics/analytics_models.dart';
import '../../models/analytics/marketplace_analytics_models.dart';
import '../../services/analytics/marketplace_analytics_service.dart';
import '../../services/analytics/analytics_export_service.dart';
import '../../utils/logger.dart';
import '../../widgets/analytics/analytics_metric_card.dart';
import '../../widgets/analytics/charts/charts.dart';
import 'creator_revenue_analytics_screen.dart';
import 'creator_performance_analytics_screen.dart';
import 'creator_insights_screen.dart';

class CreatorAnalyticsDashboardScreen extends StatefulWidget {
  const CreatorAnalyticsDashboardScreen({Key? key}) : super(key: key);

  @override
  State<CreatorAnalyticsDashboardScreen> createState() =>
      _CreatorAnalyticsDashboardScreenState();
}

class _CreatorAnalyticsDashboardScreenState
    extends State<CreatorAnalyticsDashboardScreen>
    with SingleTickerProviderStateMixin {
  final _analyticsService = MarketplaceAnalyticsService();
  late final AnalyticsExportService _exportService;
  late TabController _tabController;

  AnalyticsDateRange _selectedDateRange = AnalyticsDateRange.last30Days();
  bool _isLoading = true;
  String? _error;

  CreatorRevenueAnalytics? _revenueAnalytics;
  CreatorEngagementAnalytics? _engagementAnalytics;
  Map<DateTime, int>? _previousPeriodEnrollments;

  @override
  void initState() {
    super.initState();
    _exportService = AnalyticsExportService(_analyticsService);
    _tabController = TabController(length: 4, vsync: this);
    _loadAnalytics();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalytics() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final results = await Future.wait([
        _analyticsService.getCreatorRevenueAnalytics(
          creatorId: user.uid,
          dateRange: _selectedDateRange,
        ),
        _analyticsService.getCreatorEngagementAnalytics(
          creatorId: user.uid,
          dateRange: _selectedDateRange,
        ),
        _analyticsService.getPreviousPeriodEnrollments(
          creatorId: user.uid,
          currentPeriod: _selectedDateRange,
        ),
      ]);

      setState(() {
        _revenueAnalytics = results[0] as CreatorRevenueAnalytics;
        _engagementAnalytics = results[1] as CreatorEngagementAnalytics;
        _previousPeriodEnrollments = results[2] as Map<DateTime, int>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _onDateRangeChanged(AnalyticsDateRange newRange) {
    setState(() {
      _selectedDateRange = newRange;
    });
    _loadAnalytics();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          _buildDateRangeSelector(),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAnalytics,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.file_download),
            onPressed: _showExportOptions,
            tooltip: 'Export',
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.attach_money), text: 'Revenue'),
            Tab(icon: Icon(Icons.trending_up), text: 'Performance'),
            Tab(icon: Icon(Icons.lightbulb), text: 'Insights'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOverviewTab(),
                    CreatorRevenueAnalyticsScreen(
                      analytics: _revenueAnalytics!,
                      onDateRangeChanged: _onDateRangeChanged,
                    ),
                    CreatorPerformanceAnalyticsScreen(
                      analytics: _engagementAnalytics!,
                      onDateRangeChanged: _onDateRangeChanged,
                      previousPeriodEnrollments: _previousPeriodEnrollments,
                    ),
                    CreatorInsightsScreen(
                      revenueAnalytics: _revenueAnalytics!,
                      engagementAnalytics: _engagementAnalytics!,
                    ),
                  ],
                ),
    );
  }

  Widget _buildOverviewTab() {
    if (_revenueAnalytics == null || _engagementAnalytics == null) {
      return const Center(child: Text('No data available'));
    }

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date range info
            _buildDateRangeInfo(),
            const SizedBox(height: 24),

            // Key metrics grid
            _buildKeyMetricsGrid(),
            const SizedBox(height: 24),

            // Revenue trend chart
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: RevenueLineChart(
                  data: _buildRevenueTrendData(),
                  title: 'Revenue Trend',
                  height: 300,
                  showGrid: true,
                  showTooltips: true,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Quick insights
            _buildQuickInsights(),
            const SizedBox(height: 24),

            // Recent trends
            Text(
              'Recent Trends',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _buildRecentTrends(),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRangeInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Current Period',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDateRange(_selectedDateRange),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ),
            Text(
              '${_selectedDateRange.durationInDays} days',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildKeyMetricsGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        AnalyticsMetricCard(
          title: 'Total Revenue',
          value: '\$${_revenueAnalytics!.totalRevenue.toStringAsFixed(2)}',
          trend: _revenueAnalytics!.revenueTrend,
          icon: Icons.attach_money,
          color: Colors.green,
        ),
        AnalyticsMetricCard(
          title: 'Total Students',
          value: '${_engagementAnalytics!.totalStudents}',
          trend: _engagementAnalytics!.studentsTrend,
          icon: Icons.people,
          color: Colors.blue,
        ),
        AnalyticsMetricCard(
          title: 'Course Sales',
          value: '${_revenueAnalytics!.totalTransactions}',
          trend: _revenueAnalytics!.transactionTrend,
          icon: Icons.shopping_cart,
          color: Colors.orange,
        ),
        AnalyticsMetricCard(
          title: 'Avg Rating',
          value: _engagementAnalytics!.averageRating.toStringAsFixed(1),
          trend: _engagementAnalytics!.ratingTrend,
          icon: Icons.star,
          color: Colors.amber,
        ),
      ],
    );
  }

  Widget _buildQuickInsights() {
    final insights = <Map<String, dynamic>>[];

    // Revenue insight
    if (_revenueAnalytics!.revenueTrend.isTrendingUp) {
      insights.add({
        'icon': Icons.trending_up,
        'color': Colors.green,
        'title': 'Revenue Growing',
        'description':
            'Your revenue increased by ${_revenueAnalytics!.revenueTrend.formattedChange}',
      });
    }

    // Student growth
    if (_engagementAnalytics!.studentsTrend.isTrendingUp) {
      insights.add({
        'icon': Icons.people_alt,
        'color': Colors.blue,
        'title': 'Student Growth',
        'description':
            'You gained ${(_engagementAnalytics!.studentsTrend.currentValue - _engagementAnalytics!.studentsTrend.previousValue).toInt()} new students',
      });
    }

    // Top performer
    if (_revenueAnalytics!.topCourses.isNotEmpty) {
      final topCourse = _revenueAnalytics!.topCourses.first;
      insights.add({
        'icon': Icons.emoji_events,
        'color': Colors.amber,
        'title': 'Top Performer',
        'description': '${topCourse.title} is your best seller',
      });
    }

    if (insights.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Insights',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 16),
        ...insights.map((insight) => _buildInsightCard(insight)),
      ],
    );
  }

  Widget _buildInsightCard(Map<String, dynamic> insight) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: (insight['color'] as Color).withValues(alpha: 0.1),
          child: Icon(
            insight['icon'] as IconData,
            color: insight['color'] as Color,
          ),
        ),
        title: Text(
          insight['title'] as String,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(insight['description'] as String),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          // Navigate to relevant detail screen
        },
      ),
    );
  }

  Widget _buildRecentTrends() {
    return Column(
      children: [
        _buildTrendItem(
          'Revenue Trend',
          _revenueAnalytics!.revenueTrend,
          Icons.attach_money,
          Colors.green,
        ),
        const SizedBox(height: 12),
        _buildTrendItem(
          'Student Growth',
          _engagementAnalytics!.studentsTrend,
          Icons.people,
          Colors.blue,
        ),
        const SizedBox(height: 12),
        _buildTrendItem(
          'Engagement',
          _engagementAnalytics!.engagementTrend,
          Icons.visibility,
          Colors.purple,
        ),
      ],
    );
  }

  Widget _buildTrendItem(
    String label,
    MetricWithTrend trend,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    trend.formattedCurrent,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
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
                      trend.isTrendingUp
                          ? Icons.arrow_upward
                          : trend.isTrendingDown
                              ? Icons.arrow_downward
                              : Icons.arrow_forward,
                      color: trend.isTrendingUp
                          ? Colors.green
                          : trend.isTrendingDown
                              ? Colors.red
                              : Colors.grey,
                      size: 20,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      trend.formattedChange,
                      style: TextStyle(
                        color: trend.isTrendingUp
                            ? Colors.green
                            : trend.isTrendingDown
                                ? Colors.red
                                : Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'vs previous period',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRangeSelector() {
    return PopupMenuButton<String>(
      icon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.calendar_today, size: 20),
          const SizedBox(width: 4),
          Text(
            _getDateRangeLabel(),
            style: const TextStyle(fontSize: 14),
          ),
          const Icon(Icons.arrow_drop_down, size: 20),
        ],
      ),
      onSelected: (value) {
        AnalyticsDateRange? newRange;
        switch (value) {
          case 'today':
            newRange = AnalyticsDateRange.today();
            break;
          case 'yesterday':
            newRange = AnalyticsDateRange.yesterday();
            break;
          case '7days':
            newRange = AnalyticsDateRange.last7Days();
            break;
          case '30days':
            newRange = AnalyticsDateRange.last30Days();
            break;
          case '90days':
            newRange = AnalyticsDateRange.last90Days();
            break;
          case 'thisMonth':
            newRange = AnalyticsDateRange.thisMonth();
            break;
          case 'lastMonth':
            newRange = AnalyticsDateRange.lastMonth();
            break;
          case 'thisYear':
            newRange = AnalyticsDateRange.thisYear();
            break;
        }
        if (newRange != null) {
          _onDateRangeChanged(newRange);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'today', child: Text('Today')),
        const PopupMenuItem(value: 'yesterday', child: Text('Yesterday')),
        const PopupMenuDivider(),
        const PopupMenuItem(value: '7days', child: Text('Last 7 Days')),
        const PopupMenuItem(value: '30days', child: Text('Last 30 Days')),
        const PopupMenuItem(value: '90days', child: Text('Last 90 Days')),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'thisMonth', child: Text('This Month')),
        const PopupMenuItem(value: 'lastMonth', child: Text('Last Month')),
        const PopupMenuItem(value: 'thisYear', child: Text('This Year')),
      ],
    );
  }

  String _getDateRangeLabel() {
    final days = _selectedDateRange.durationInDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days == 7) return 'Last 7 Days';
    if (days == 30) return 'Last 30 Days';
    if (days == 90) return 'Last 90 Days';
    return '$days Days';
  }

  String _formatDateRange(AnalyticsDateRange range) {
    final formatter = MaterialLocalizations.of(context);
    return '${formatter.formatShortDate(range.start)} - ${formatter.formatShortDate(range.end)}';
  }

  void _showExportOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Export as PDF'),
              onTap: () {
                Navigator.pop(context);
                _exportAsPDF();
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart),
              title: const Text('Export as CSV'),
              onTap: () {
                Navigator.pop(context);
                _exportAsCSV();
              },
            ),
            ListTile(
              leading: const Icon(Icons.email),
              title: const Text('Email Report'),
              onTap: () {
                Navigator.pop(context);
                _emailReport();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportAsPDF() async {
    if (_revenueAnalytics == null && _engagementAnalytics == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No analytics data available to export'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Generate PDF report
      final pdfData = await _exportService.generatePDFReport(
        userId: userId,
        startDate: _selectedDateRange.start,
        endDate: _selectedDateRange.end,
      );

      setState(() => _isLoading = false);

      if (mounted) {
        // Show PDF export dialog with preview and share options
        await _showPDFExportDialog(pdfData);
      }
    } catch (e) {
      Logger.error('Error exporting PDF: $e');
      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showPDFExportDialog(Uint8List pdfData) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'creator_analytics_${timestamp}.pdf';

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.picture_as_pdf, color: Colors.red),
            SizedBox(width: 8),
            Text('PDF Export Ready'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your creator analytics report has been generated!'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.description, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          fileName,
                          style: Theme.of(dialogContext).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Period: ${_selectedDateRange.start.day}/${_selectedDateRange.start.month}/${_selectedDateRange.start.year} - ${_selectedDateRange.end.day}/${_selectedDateRange.end.month}/${_selectedDateRange.end.year}',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  Text(
                    'Size: ${(pdfData.lengthInBytes / 1024).toStringAsFixed(1)} KB',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.preview),
            label: const Text('Preview'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              try {
                await _exportService.previewPDF(context, pdfData);
              } catch (e) {
                Logger.error('Error previewing PDF: $e');
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to preview PDF: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.share),
            label: const Text('Share'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await _exportService.sharePDFReport(pdfData, fileName);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ PDF shared successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                Logger.error('Error sharing PDF: $e');
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to share PDF: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _exportAsCSV() async {
    if (_revenueAnalytics == null && _engagementAnalytics == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No analytics data available to export'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      String csvContent = '';

      // Export revenue analytics if available
      if (_revenueAnalytics != null) {
        final revenueCsv = await _exportService.exportRevenueToCSV(
          userId: userId,
          startDate: _selectedDateRange.start,
          endDate: _selectedDateRange.end,
        );
        csvContent += revenueCsv;
      }

      // Export engagement analytics if available
      if (_engagementAnalytics != null) {
        final engagementCsv = await _exportService.exportEngagementToCSV(
          userId: userId,
          startDate: _selectedDateRange.start,
          endDate: _selectedDateRange.end,
        );
        if (csvContent.isNotEmpty) {
          csvContent += '\n\n';
        }
        csvContent += engagementCsv;
      }

      if (mounted) {
        // Show CSV export dialog
        await _showCSVExportDialog(csvContent);
      }
    } catch (e) {
      Logger.error('Error exporting CSV: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export CSV: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _showCSVExportDialog(String csvContent) async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName = 'creator_analytics_${timestamp}.csv';

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.table_chart, color: Color(0xFF6366F1)),
            SizedBox(width: 8),
            Text('CSV Export Ready'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
                'Your creator analytics data has been exported to CSV format.'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.description, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          fileName,
                          style: Theme.of(dialogContext).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Period: ${_selectedDateRange.start.day}/${_selectedDateRange.start.month}/${_selectedDateRange.start.year} - ${_selectedDateRange.end.day}/${_selectedDateRange.end.month}/${_selectedDateRange.end.year}',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                  Text(
                    'Size: ${(csvContent.length / 1024).toStringAsFixed(1)} KB',
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.copy),
            label: const Text('Copy'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csvContent));
              if (context.mounted) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ CSV copied to clipboard'),
                    backgroundColor: Colors.green,
                  ),
                );
              }
            },
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.share),
            label: const Text('Share'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await _exportService.shareCSVReport(csvContent, fileName);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ CSV shared successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                Logger.error('Error sharing CSV: $e');
                if (context.mounted) {
                  // Fallback: Save to file and share using share_plus
                  try {
                    final tempDir = await getTemporaryDirectory();
                    final file = File('${tempDir.path}/$fileName');
                    await file.writeAsString(csvContent);

                    await Share.shareXFiles(
                      [XFile(file.path)],
                      text: 'Creator Analytics Export',
                    );

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('✅ CSV shared successfully'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (fallbackError) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to share CSV: $fallbackError'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _emailReport() async {
    if (_revenueAnalytics == null && _engagementAnalytics == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No analytics data available to email'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Ask for email address
    final TextEditingController emailController = TextEditingController(
      text: FirebaseAuth.instance.currentUser?.email ?? '',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.email, color: Color(0xFF6366F1)),
            SizedBox(width: 8),
            Text('Email Report'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Enter the email address to send the analytics report to:'),
            const SizedBox(height: 16),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                hintText: 'your.email@example.com',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.send),
            label: const Text('Send'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (emailController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter an email address'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              Navigator.pop(dialogContext, true);
            },
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      emailController.dispose();
      return;
    }

    final recipientEmail = emailController.text.trim();
    emailController.dispose();

    setState(() => _isLoading = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Prepare email with complete analytics report
      await _exportService.prepareEmailWithReport(
        context: context,
        userId: userId,
        startDate: _selectedDateRange.start,
        endDate: _selectedDateRange.end,
        recipientEmail: recipientEmail,
      );

      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                '✅ Email prepared with analytics report. Please check your email app.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      Logger.error('Error preparing email: $e');
      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to prepare email: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            'Failed to load analytics',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Unknown error',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadAnalytics,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // Helper method for chart data transformation

  List<TimeSeriesDataPoint> _buildRevenueTrendData() {
    // Use real revenue time series data if available
    if (_revenueAnalytics == null) {
      return [];
    }

    final analytics = _revenueAnalytics!;

    // Check if we have real time series data
    if (analytics.revenueTimeSeries.isNotEmpty) {
      return analytics.revenueTimeSeries;
    }

    // Fallback: generate simulated data if no real data available
    final days = _selectedDateRange.durationInDays;
    final now = DateTime.now();
    final data = <TimeSeriesDataPoint>[];

    // Calculate daily average revenue
    final totalRevenue = analytics.totalRevenue;
    final dailyAverage = totalRevenue / days;

    // Generate time series with realistic variation
    for (int i = days - 1; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      // Add some variation: ±30% around average, with slight growth trend
      final variation = (i / days) * 0.3; // Growth trend
      final randomFactor = 0.7 + (i % 3) * 0.1; // Some noise
      final value = dailyAverage * randomFactor * (1 + variation);

      data.add(TimeSeriesDataPoint(
        timestamp: date,
        value: value,
      ));
    }

    return data;
  }
}
