import 'package:flutter/material.dart';
import '../../services/advanced_reports_generation_service.dart';

class AdvancedReportsGenerationScreen extends StatefulWidget {
  const AdvancedReportsGenerationScreen({Key? key}) : super(key: key);

  @override
  State<AdvancedReportsGenerationScreen> createState() =>
      _AdvancedReportsGenerationScreenState();
}

class _AdvancedReportsGenerationScreenState
    extends State<AdvancedReportsGenerationScreen> {
  late final AdvancedReportsGenerationService _reportsService;

  String selectedReportType = 'weekly_summary';
  DateTimeRange? dateRange;
  bool isGenerating = false;
  GeneratedReport? generatedReport;

  @override
  void initState() {
    super.initState();
    _reportsService = AdvancedReportsGenerationService();
    _reportsService.initialize();
    // Set default date range to last 30 days
    dateRange = DateTimeRange(
      start: DateTime.now().subtract(const Duration(days: 30)),
      end: DateTime.now(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelp(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            _buildHeaderCard(),
            const SizedBox(height: 24),

            // Report Type Selection
            _buildReportTypeSelector(),
            const SizedBox(height: 24),

            // Date Range Picker
            _buildDateRangePicker(),
            const SizedBox(height: 24),

            // Export Format Selector
            _buildExportFormatSelector(),
            const SizedBox(height: 24),

            // Generate Button
            _buildGenerateButton(),
            const SizedBox(height: 32),

            // Report Preview
            if (generatedReport != null) _buildReportPreview(),

            // Recent Reports List
            if (generatedReport == null) _buildRecentReports(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Card(
      elevation: 2,
      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI-Powered Reports',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Generate comprehensive analytics and insights',
                    style: TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportTypeSelector() {
    final reportTypes = [
      {
        'id': 'weekly_summary',
        'title': 'Weekly Summary',
        'description': 'Overview of your past week with key metrics',
        'icon': Icons.calendar_view_week,
      },
      {
        'id': 'monthly_progress',
        'title': 'Monthly Progress',
        'description': 'Detailed monthly analytics and trends',
        'icon': Icons.calendar_month,
      },
      {
        'id': 'subject_analysis',
        'title': 'Subject Deep Dive',
        'description': 'In-depth analysis of specific subjects',
        'icon': Icons.school,
      },
      {
        'id': 'custom',
        'title': 'Custom Report',
        'description': 'Build your own custom report',
        'icon': Icons.tune,
      },
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Report Type',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...reportTypes.map((type) => _buildReportTypeOption(
                  id: type['id'] as String,
                  title: type['title'] as String,
                  description: type['description'] as String,
                  icon: type['icon'] as IconData,
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildReportTypeOption({
    required String id,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final isSelected = selectedReportType == id;

    return InkWell(
      onTap: () {
        setState(() => selectedReportType = id);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).primaryColor.withValues(alpha: 0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).primaryColor
                : Colors.grey.withValues(alpha: 0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
              size: 28,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: isSelected ? Theme.of(context).primaryColor : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? Theme.of(context).primaryColor
                    : Colors.transparent,
                border: Border.all(
                  color:
                      isSelected ? Theme.of(context).primaryColor : Colors.grey,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRangePicker() {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.date_range),
        title: const Text('Date Range'),
        subtitle: Text(
          dateRange == null
              ? 'All Time'
              : '${_formatDate(dateRange!.start)} - ${_formatDate(dateRange!.end)}',
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () async {
          final range = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2020),
            lastDate: DateTime.now(),
            initialDateRange: dateRange,
          );
          if (range != null) {
            setState(() => dateRange = range);
          }
        },
      ),
    );
  }

  Widget _buildExportFormatSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Export Format',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.picture_as_pdf, size: 16),
                      SizedBox(width: 4),
                      Text('PDF'),
                    ],
                  ),
                  selected: true,
                  onSelected: (_) {},
                ),
                ChoiceChip(
                  label: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.table_chart, size: 16),
                      SizedBox(width: 4),
                      Text('Excel'),
                    ],
                  ),
                  selected: false,
                  onSelected: (_) {},
                ),
                ChoiceChip(
                  label: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.insert_drive_file, size: 16),
                      SizedBox(width: 4),
                      Text('CSV'),
                    ],
                  ),
                  selected: false,
                  onSelected: (_) {},
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenerateButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: isGenerating ? null : _generateReport,
        icon: isGenerating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : const Icon(Icons.auto_awesome),
        label: Text(
          isGenerating ? 'Generating Report...' : 'Generate Report',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
          elevation: 2,
        ),
      ),
    );
  }

  Widget _buildReportPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Report Preview',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.download),
                      onPressed: () => _downloadReport(),
                      tooltip: 'Download',
                    ),
                    IconButton(
                      icon: const Icon(Icons.share),
                      onPressed: () => _shareReport(),
                      tooltip: 'Share',
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        setState(() => generatedReport = null);
                      },
                      tooltip: 'Close',
                    ),
                  ],
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 12),

            // Report Header
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getReportTitle(),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Generated on ${_formatDate(DateTime.now())}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Report Stats
            _buildReportStats(),
            const SizedBox(height: 16),

            // Report Insights
            _buildReportInsights(),
          ],
        ),
      ),
    );
  }

  Widget _buildReportStats() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
              'Total Study Time', '42.5 hrs', Icons.timer, Colors.blue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard('Sessions', '28', Icons.event, Colors.green),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
              'Avg. Score', '87%', Icons.trending_up, Colors.orange),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildReportInsights() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Key Insights',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        _buildInsightItem(
          '📈 Strong Performance',
          'Your scores improved by 12% this period',
          Colors.green,
        ),
        _buildInsightItem(
          '⏰ Optimal Study Time',
          'You study most effectively between 9-11 AM',
          Colors.blue,
        ),
        _buildInsightItem(
          '💡 Recommendation',
          'Consider spending more time on Mathematics',
          Colors.orange,
        ),
      ],
    );
  }

  Widget _buildInsightItem(String title, String description, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentReports() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Reports',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 3,
          itemBuilder: (context, index) => _buildRecentReportCard(index),
        ),
      ],
    );
  }

  Widget _buildRecentReportCard(int index) {
    final dates = [
      DateTime.now().subtract(Duration(days: index * 7)),
      DateTime.now().subtract(Duration(days: index * 7 + 7)),
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.picture_as_pdf, color: Colors.red, size: 24),
        ),
        title: Text('${_getReportTitle()} Report'),
        subtitle: Text('${_formatDate(dates[1])} - ${_formatDate(dates[0])}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.visibility, size: 20),
              onPressed: () {
                // View report logic
              },
            ),
            IconButton(
              icon: const Icon(Icons.download, size: 20),
              onPressed: () {
                // Download report logic
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateReport() async {
    setState(() => isGenerating = true);
    try {
      // Simulate report generation
      await Future.delayed(const Duration(seconds: 2));

      // Create a mock generated report
      setState(() {
        generatedReport = GeneratedReport(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          type: selectedReportType,
          startDate: dateRange!.start,
          endDate: dateRange!.end,
          generatedAt: DateTime.now(),
        );
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Report generated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isGenerating = false);
      }
    }
  }

  void _downloadReport() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Downloading report...')),
    );
  }

  void _shareReport() {
    if (generatedReport == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please generate a report first')),
      );
      return;
    }

    try {
      // Create a shareable text summary of the report
      final reportTitle = _getReportTitle();
      final dateRangeText =
          '${_formatDate(generatedReport!.startDate)} - ${_formatDate(generatedReport!.endDate)}';

      final summary = StringBuffer();
      summary.writeln('📊 $reportTitle');
      summary.writeln('📅 $dateRangeText');
      summary.writeln('🆔 ID: ${generatedReport!.id}');
      summary.writeln('\n' + '─' * 40 + '\n');

      // Report details (GeneratedReport has no 'data' map)
      summary.writeln('📋 Report Details:\n');
      summary.writeln('• Type: ${generatedReport!.type}');
      summary
          .writeln('• Start Date: ${_formatDate(generatedReport!.startDate)}');
      summary.writeln('• End Date: ${_formatDate(generatedReport!.endDate)}');

      summary.writeln('\n' + '─' * 40);
      summary.writeln('\nGenerated by FLAIRE - Your AI Study Companion');
      summary
          .writeln('Generated: ${_formatDate(generatedReport!.generatedAt)}');

      // Show report summary dialog
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('📊 Report Summary'),
          content: SingleChildScrollView(
            child: Text(summary.toString()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report summary ready!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share report: $e')),
      );
    }
  }

  String _getReportTitle() {
    switch (selectedReportType) {
      case 'weekly_summary':
        return 'Weekly Summary';
      case 'monthly_progress':
        return 'Monthly Progress';
      case 'subject_analysis':
        return 'Subject Analysis';
      case 'custom':
        return 'Custom';
      default:
        return 'Report';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Advanced Reports Help'),
        content: const Text(
          'Generate comprehensive reports about your study activities, '
          'performance, and receive AI-powered insights.\n\n'
          '• Weekly Summary: Overview of your past week\n'
          '• Monthly Progress: Detailed monthly analytics\n'
          '• Subject Deep Dive: Focus on specific subject\n'
          '• Performance Comparison: Compare different periods\n'
          '• Custom: Build your own custom report',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

// Model class for generated reports
class GeneratedReport {
  final String id;
  final String type;
  final DateTime startDate;
  final DateTime endDate;
  final DateTime generatedAt;

  GeneratedReport({
    required this.id,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.generatedAt,
  });
}
