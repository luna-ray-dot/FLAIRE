import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/usage_analytics.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_dashboard_integration_service.dart';
import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';
import 'widgets/overview_cards.dart';
import 'widgets/usage_trend_chart.dart';
import 'widgets/model_distribution_chart.dart';
import 'widgets/top_conversations_list.dart';

/// Main analytics dashboard screen
class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen>
    with SingleTickerProviderStateMixin {
  final AnalyticsService _analyticsService = AnalyticsService();
  // ignore: unused_field - Reserved for future dashboard integration features
  final AnalyticsDashboardIntegrationService _dashboardIntegrationService =
      AnalyticsDashboardIntegrationService();
  late TabController _tabController;

  AnalyticsPeriod _selectedPeriod = AnalyticsPeriod.month;
  UsageAnalytics? _analytics;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) {
        setState(() {
          _error = 'User not authenticated';
          _isLoading = false;
        });
        return;
      }

      final analytics = await _analyticsService.getUserAnalytics(
        userId: userId,
        startDate: _selectedPeriod.startDate,
        endDate: _selectedPeriod.endDate,
      );

      setState(() {
        _analytics = analytics;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading analytics: $e');
      setState(() {
        _error = 'Failed to load analytics: $e';
        _isLoading = false;
      });
    }
  }

  void _onPeriodChanged(AnalyticsPeriod? period) {
    if (period != null && period != _selectedPeriod) {
      setState(() {
        _selectedPeriod = period;
      });
      _loadAnalytics();
    }
  }

  Future<void> _exportCSV() async {
    if (_analytics == null) return;

    try {
      final csv = await _analyticsService.exportToCSV(_analytics!);

      if (mounted) {
        // Show save dialog with options
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.file_download, color: Color(0xFF6366F1)),
                SizedBox(width: 8),
                Text('Export Analytics'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your analytics data is ready to export.'),
                const SizedBox(height: 16),
                Text(
                  'Period: ${_selectedPeriod.label}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Conversations: ${_analytics!.conversationCount}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Messages: ${_analytics!.messageCount}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Total Tokens: ${_analytics!.totalTokens}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Total Cost: \$${_analytics!.totalCost.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copy to Clipboard'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: csv));
                  if (context.mounted) {
                    Navigator.pop(context, true);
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
                  Navigator.pop(context, true);

                  // Save to temporary file and share
                  final tempDir = await getTemporaryDirectory();
                  final timestamp = DateTime.now().millisecondsSinceEpoch;
                  final filename =
                      'flaire_analytics_${_selectedPeriod.label.toLowerCase()}_$timestamp.csv';
                  final file = File('${tempDir.path}/$filename');
                  await file.writeAsString(csv);

                  if (context.mounted) {
                    await Share.shareXFiles(
                      [XFile(file.path)],
                      text:
                          'FLAIRE Analytics Export - ${_selectedPeriod.label}',
                    );
                  }
                },
              ),
            ],
          ),
        );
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usage Analytics'),
        actions: [
          // Period selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: DropdownButton<AnalyticsPeriod>(
              value: _selectedPeriod,
              onChanged: _onPeriodChanged,
              dropdownColor: theme.appBarTheme.backgroundColor,
              underline: const SizedBox.shrink(),
              icon: const Icon(Icons.calendar_today, size: 20),
              items: AnalyticsPeriod.values.map((period) {
                return DropdownMenuItem(
                  value: period,
                  child: Text(
                    period.label,
                    style: const TextStyle(fontSize: 14),
                  ),
                );
              }).toList(),
            ),
          ),
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _loadAnalytics,
            tooltip: 'Refresh',
          ),
          // Export button
          IconButton(
            icon: const Icon(Icons.file_download),
            onPressed: _analytics == null ? null : _exportCSV,
            tooltip: 'Export CSV',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.show_chart), text: 'Trends'),
            Tab(icon: Icon(Icons.chat), text: 'Conversations'),
          ],
        ),
      ),
      body: _buildBody(theme),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Error Loading Analytics',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _error!,
              style: theme.textTheme.bodyMedium,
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

    if (_analytics == null) {
      return const Center(
        child: Text('No analytics data available'),
      );
    }

    return TabBarView(
      controller: _tabController,
      children: [
        _buildOverviewTab(),
        _buildTrendsTab(),
        _buildConversationsTab(),
      ],
    );
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Summary cards
            OverviewCards(analytics: _analytics!),

            const SizedBox(height: 24),

            // Model distribution
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Usage by Model',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 250,
                      child: ModelDistributionChart(analytics: _analytics!),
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

  Widget _buildTrendsTab() {
    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Usage Trends',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 300,
                      child: UsageTrendChart(analytics: _analytics!),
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

  Widget _buildConversationsTab() {
    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopConversationsList(analytics: _analytics!),
          ],
        ),
      ),
    );
  }
}
