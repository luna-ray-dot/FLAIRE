import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/usage_analytics.dart';
import '../../services/analytics_service.dart';
import '../../services/analytics_dashboard_integration_service.dart';
import '../../services/analytics/analytics_export_service.dart';
import '../../services/analytics/analytics_insights_service.dart';
import '../../providers/auth_provider.dart';
import '../../utils/logger.dart';
import 'widgets/overview_cards.dart';
import 'widgets/usage_trend_chart.dart';
import 'widgets/model_distribution_chart.dart';
import 'widgets/top_conversations_list.dart';
import 'widgets/revenue_prediction_card.dart';
import 'widgets/goals_list_widget.dart';
import 'widgets/trend_insights_widget.dart';
import 'widgets/comparative_analytics_widget.dart';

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

  // Insights data
  RevenuePrediction? _revenuePrediction;
  List<CreatorGoal> _goals = [];
  List<TrendInsight> _insights = [];
  ComparativeAnalytics? _comparativeAnalytics;
  bool _isLoadingInsights = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAnalytics();
    _loadInsights();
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

  Future<void> _loadInsights() async {
    setState(() => _isLoadingInsights = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) {
        setState(() => _isLoadingInsights = false);
        return;
      }

      final insightsService = context.read<AnalyticsInsightsService>();

      // Load revenue prediction
      final prediction = await insightsService.predictRevenue(
        userId: userId,
        daysToPredict: 30,
      );

      // Load goals
      final goals = await insightsService.getGoals(userId);

      // Load trend insights
      final endDate = DateTime.now();
      final startDate = endDate.subtract(const Duration(days: 30));
      final insights = await insightsService.analyzeTrends(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      // Load comparative analytics
      final comparative = await insightsService.getComparativeAnalytics(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );

      setState(() {
        _revenuePrediction = prediction;
        _goals = goals;
        _insights = insights;
        _comparativeAnalytics = comparative;
        _isLoadingInsights = false;
      });
    } catch (e) {
      Logger.error('Error loading insights: $e');
      setState(() => _isLoadingInsights = false);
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
        await _showCSVExportDialog(csv);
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

  Future<void> _showCSVExportDialog(String csv) async {
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.table_chart, color: Color(0xFF6366F1)),
            SizedBox(width: 8),
            Text('Export CSV'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your analytics data is ready to export as CSV.'),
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
            label: const Text('Copy'),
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
                  text: 'FLAIRE Analytics Export - ${_selectedPeriod.label}',
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _exportPDF() async {
    if (_analytics == null) return;

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Get the analytics export service
      final exportService = context.read<AnalyticsExportService>();

      // Generate PDF report (returns Uint8List)
      final pdfData = await exportService.generatePDFReport(
        userId: userId,
        startDate: _selectedPeriod.startDate,
        endDate: _selectedPeriod.endDate,
      );

      setState(() => _isLoading = false);

      if (mounted) {
        // Show PDF export dialog with preview and share options
        await _showPDFExportDialog(pdfData, exportService);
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

  Future<void> _showPDFExportDialog(
    Uint8List pdfData,
    AnalyticsExportService exportService,
  ) async {
    // Generate filename
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final fileName =
        'flaire_analytics_${_selectedPeriod.label.toLowerCase()}_$timestamp.pdf';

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
            const Text(
                'Your analytics report has been generated successfully!'),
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
                    'Period: ${_selectedPeriod.label}',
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
                await exportService.previewPDF(context, pdfData);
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
                await exportService.sharePDFReport(pdfData, fileName);
              } catch (e) {
                Logger.error('Error sharing PDF: $e');
                // Fallback: Save to temp file and share
                try {
                  final tempDir = await getTemporaryDirectory();
                  final file = File('${tempDir.path}/$fileName');
                  await file.writeAsBytes(pdfData);

                  if (context.mounted) {
                    await Share.shareXFiles(
                      [XFile(file.path)],
                      text:
                          'FLAIRE Analytics Report - ${_selectedPeriod.label}',
                    );
                  }
                } catch (fallbackError) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to share PDF: $fallbackError'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showExportOptionsDialog() async {
    await showDialog(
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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Choose export format:'),
            const SizedBox(height: 16),
            // PDF Export Option
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListTile(
                leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
                title: const Text('PDF Report'),
                subtitle: const Text('Comprehensive visual report'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.pop(context);
                  _exportPDF();
                },
              ),
            ),
            const SizedBox(height: 12),
            // CSV Export Option
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListTile(
                leading:
                    const Icon(Icons.table_chart, color: Color(0xFF6366F1)),
                title: const Text('CSV Data'),
                subtitle: const Text('Raw data for analysis'),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {
                  Navigator.pop(context);
                  _exportCSV();
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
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
          // Export button with dropdown menu
          PopupMenuButton<String>(
            icon: const Icon(Icons.file_download),
            tooltip: 'Export Analytics',
            enabled: _analytics != null,
            onSelected: (value) {
              if (value == 'pdf') {
                _exportPDF();
              } else if (value == 'csv') {
                _exportCSV();
              } else if (value == 'both') {
                _showExportOptionsDialog();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'pdf',
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf, color: Colors.red, size: 20),
                    SizedBox(width: 12),
                    Text('Export as PDF'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'csv',
                child: Row(
                  children: [
                    Icon(Icons.table_chart, color: Color(0xFF6366F1), size: 20),
                    SizedBox(width: 12),
                    Text('Export as CSV'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'both',
                child: Row(
                  children: [
                    Icon(Icons.file_download,
                        color: Color(0xFF6366F1), size: 20),
                    SizedBox(width: 12),
                    Text('Choose Format...'),
                  ],
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.show_chart), text: 'Trends'),
            Tab(icon: Icon(Icons.lightbulb_outline), text: 'Insights'),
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
        _buildInsightsTab(),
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

  Widget _buildInsightsTab() {
    if (_isLoadingInsights) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInsights,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Revenue Prediction
            if (_revenuePrediction != null) ...[
              RevenuePredictionCard(prediction: _revenuePrediction!),
              const SizedBox(height: 16),
            ],

            // Goals
            GoalsListWidget(
              goals: _goals,
              onAddGoal: _showAddGoalDialog,
              onGoalTap: (goal) => _showGoalDetailsDialog(goal),
            ),
            const SizedBox(height: 16),

            // Comparative Analytics
            if (_comparativeAnalytics != null) ...[
              ComparativeAnalyticsWidget(analytics: _comparativeAnalytics!),
              const SizedBox(height: 16),
            ],

            // Trend Insights
            if (_insights.isNotEmpty) ...[
              TrendInsightsWidget(insights: _insights),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showAddGoalDialog() async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final targetController = TextEditingController();
    GoalType selectedType = GoalType.revenue;
    DateTime selectedDeadline = DateTime.now().add(const Duration(days: 30));

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.flag, color: Color(0xFF6366F1)),
              SizedBox(width: 8),
              Text('Create Goal'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Goal Title',
                    hintText: 'e.g., Reach 1000 LP revenue',
                    prefixIcon: Icon(Icons.title),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Description
                TextField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                    hintText: 'Add details about this goal...',
                    prefixIcon: Icon(Icons.description),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Goal Type
                DropdownButtonFormField<GoalType>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Goal Type',
                    prefixIcon: Icon(Icons.category),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: GoalType.revenue,
                      child: Row(
                        children: [
                          Icon(Icons.attach_money, size: 20),
                          SizedBox(width: 8),
                          Text('Revenue'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: GoalType.students,
                      child: Row(
                        children: [
                          Icon(Icons.people, size: 20),
                          SizedBox(width: 8),
                          Text('Students'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: GoalType.rating,
                      child: Row(
                        children: [
                          Icon(Icons.star, size: 20),
                          SizedBox(width: 8),
                          Text('Rating'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: GoalType.completionRate,
                      child: Row(
                        children: [
                          Icon(Icons.task_alt, size: 20),
                          SizedBox(width: 8),
                          Text('Completion Rate'),
                        ],
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedType = value);
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Target Value
                TextField(
                  controller: targetController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Target Value',
                    hintText: selectedType == GoalType.revenue
                        ? '1000.00'
                        : selectedType == GoalType.rating
                            ? '4.5'
                            : '100',
                    prefixIcon: Icon(
                      selectedType == GoalType.revenue
                          ? Icons.attach_money
                          : selectedType == GoalType.rating
                              ? Icons.star
                              : Icons.numbers,
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),

                // Deadline
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Deadline'),
                  subtitle: Text(
                    '${selectedDeadline.day}/${selectedDeadline.month}/${selectedDeadline.year}',
                  ),
                  trailing: const Icon(Icons.edit),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDeadline,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setState(() => selectedDeadline = picked);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                // Validate inputs
                if (titleController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a goal title'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final targetValue = double.tryParse(targetController.text);
                if (targetValue == null || targetValue <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid target value'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, true);
              },
              child: const Text('Create Goal'),
            ),
          ],
        ),
      ),
    );

    if (result == true && mounted) {
      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final userId = authProvider.user?.id;

        if (userId == null) {
          throw Exception('User not authenticated');
        }

        final insightsService = context.read<AnalyticsInsightsService>();

        await insightsService.createGoal(
          userId: userId,
          title: titleController.text.trim(),
          description: descriptionController.text.trim().isEmpty
              ? null
              : descriptionController.text.trim(),
          targetValue: double.parse(targetController.text),
          type: selectedType,
          deadline: selectedDeadline,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Goal created successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          _loadInsights(); // Refresh goals list
        }
      } catch (e) {
        Logger.error('Error creating goal: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to create goal: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }

    // Dispose controllers
    titleController.dispose();
    descriptionController.dispose();
    targetController.dispose();
  }

  Future<void> _showGoalDetailsDialog(CreatorGoal goal) async {
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(
              _getGoalIcon(goal.type),
              color: _getGoalColor(goal),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                goal.title,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status Badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getGoalColor(goal).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _getGoalColor(goal)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getStatusIcon(goal.status),
                      size: 16,
                      color: _getGoalColor(goal),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _getStatusLabel(goal.status),
                      style: TextStyle(
                        color: _getGoalColor(goal),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Description
              if (goal.description != null && goal.description!.isNotEmpty) ...[
                Text(
                  'Description',
                  style: Theme.of(dialogContext).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                Text(goal.description!),
                const SizedBox(height: 16),
              ],

              // Progress Bar
              Text(
                'Progress',
                style: Theme.of(dialogContext).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: goal.progress / 100,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation(_getGoalColor(goal)),
                minHeight: 8,
              ),
              const SizedBox(height: 4),
              Text(
                '${goal.progress.toStringAsFixed(1)}% complete',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),

              // Stats Grid
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    _buildStatRow(
                      'Current',
                      _formatGoalValue(goal.currentValue, goal.type),
                      dialogContext,
                    ),
                    const Divider(height: 16),
                    _buildStatRow(
                      'Target',
                      _formatGoalValue(goal.targetValue, goal.type),
                      dialogContext,
                    ),
                    const Divider(height: 16),
                    _buildStatRow(
                      'Remaining',
                      _formatGoalValue(
                          goal.targetValue - goal.currentValue, goal.type),
                      dialogContext,
                    ),
                    const Divider(height: 16),
                    _buildStatRow(
                      'Deadline',
                      '${goal.deadline.day}/${goal.deadline.month}/${goal.deadline.year}',
                      dialogContext,
                    ),
                    const Divider(height: 16),
                    _buildStatRow(
                      'Days Remaining',
                      goal.deadline
                          .difference(DateTime.now())
                          .inDays
                          .toString(),
                      dialogContext,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Created Date
              Text(
                'Created: ${goal.createdAt.day}/${goal.createdAt.month}/${goal.createdAt.year}',
                style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                      color: Colors.grey,
                    ),
              ),
            ],
          ),
        ),
        actions: [
          if (goal.isActive) ...[
            TextButton.icon(
              icon: const Icon(Icons.cancel),
              label: const Text('Cancel Goal'),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: dialogContext,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Cancel Goal?'),
                    content: const Text(
                        'Are you sure you want to cancel this goal? This action cannot be undone.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('No'),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Yes, Cancel'),
                      ),
                    ],
                  ),
                );

                if (confirm == true && context.mounted) {
                  try {
                    final insightsService =
                        context.read<AnalyticsInsightsService>();
                    await insightsService.updateGoalStatus(
                      goalId: goal.goalId,
                      status: GoalStatus.cancelled,
                    );

                    if (context.mounted) {
                      Navigator.pop(dialogContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Goal cancelled'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      _loadInsights();
                    }
                  } catch (e) {
                    Logger.error('Error cancelling goal: $e');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to cancel goal: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                }
              },
            ),
          ],
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }

  Color _getGoalColor(CreatorGoal goal) {
    if (goal.isCompleted) return Colors.green;
    if (goal.isExpired) return Colors.red;
    if (goal.progress >= 75) return Colors.blue;
    if (goal.progress >= 50) return Colors.orange;
    return Colors.grey;
  }

  IconData _getGoalIcon(GoalType type) {
    switch (type) {
      case GoalType.revenue:
        return Icons.attach_money;
      case GoalType.students:
        return Icons.people;
      case GoalType.rating:
        return Icons.star;
      case GoalType.completionRate:
        return Icons.task_alt;
    }
  }

  IconData _getStatusIcon(GoalStatus status) {
    switch (status) {
      case GoalStatus.active:
        return Icons.play_circle;
      case GoalStatus.completed:
        return Icons.check_circle;
      case GoalStatus.expired:
        return Icons.cancel;
      case GoalStatus.cancelled:
        return Icons.cancel;
    }
  }

  String _getStatusLabel(GoalStatus status) {
    switch (status) {
      case GoalStatus.active:
        return 'Active';
      case GoalStatus.completed:
        return 'Completed';
      case GoalStatus.expired:
        return 'Expired';
      case GoalStatus.cancelled:
        return 'Cancelled';
    }
  }

  String _formatGoalValue(double value, GoalType type) {
    switch (type) {
      case GoalType.revenue:
        return '\$${value.toStringAsFixed(2)}';
      case GoalType.rating:
        return value.toStringAsFixed(1);
      case GoalType.students:
        return value.toInt().toString();
      case GoalType.completionRate:
        return '${value.toStringAsFixed(1)}%';
    }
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
