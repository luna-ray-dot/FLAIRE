import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../../models/analytics/performance_report.dart';
import '../../services/reports/report_generation_service.dart';
import '../../services/auth_service.dart';
import '../../utils/logger.dart';
import 'report_generation_screen.dart';
import 'report_preview_screen.dart';

/// Screen displaying user's performance report history
class ReportHistoryScreen extends StatefulWidget {
  const ReportHistoryScreen({super.key});

  @override
  State<ReportHistoryScreen> createState() => _ReportHistoryScreenState();
}

class _ReportHistoryScreenState extends State<ReportHistoryScreen> {
  final ReportGenerationService _reportService = ReportGenerationService();
  List<PerformanceReport> _reports = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _filterType =
      'all'; // all, weekly, monthly, subject_specific, semester

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final authService = Provider.of<AuthService>(context, listen: false);
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final reports = await _reportService.getUserReports(userId);

      if (!mounted) return;

      setState(() {
        _reports = reports;
        _isLoading = false;
      });

      Logger.info('Loaded ${reports.length} reports');
    } catch (e) {
      Logger.error('Error loading reports: ${e.toString()}');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load reports: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  List<PerformanceReport> get _filteredReports {
    if (_filterType == 'all') return _reports;
    return _reports.where((r) => r.reportType == _filterType).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📄 Performance Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadReports,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
            tooltip: 'Filter',
          ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToGenerateReport,
        icon: const Icon(Icons.add),
        label: const Text('Generate Report'),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text('Loading reports...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Error Loading Reports',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadReports,
              icon: Icon(Icons.refresh),
              label: Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (_filteredReports.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.description_outlined,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              _filterType == 'all'
                  ? 'No Reports Yet'
                  : 'No ${_getFilterTypeName()} Reports',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Generate your first performance report',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _navigateToGenerateReport,
              icon: Icon(Icons.add),
              label: Text('Generate Report'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReports,
      child: Column(
        children: [
          if (_filterType != 'all')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Row(
                children: [
                  Icon(
                    Icons.filter_list,
                    size: 16,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Showing ${_getFilterTypeName()} reports',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => setState(() => _filterType = 'all'),
                    child: Text('Clear Filter'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _filteredReports.length,
              itemBuilder: (context, index) {
                return _buildReportCard(_filteredReports[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportCard(PerformanceReport report) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openReport(report),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getStatusColor(report.status).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getReportTypeIcon(report.reportType),
                      color: _getStatusColor(report.status),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                report.title,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              report.statusIcon,
                              style: TextStyle(fontSize: 16),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          report.reportTypeDisplay,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildInfoChip(
                    icon: Icons.grade,
                    label: report.performanceGrade,
                    color: _getGradeColor(report.performanceGrade),
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip(
                    icon: Icons.trending_up,
                    label: '${report.overallScore.toStringAsFixed(1)}%',
                    color: Colors.blue,
                  ),
                  const SizedBox(width: 8),
                  _buildInfoChip(
                    icon: Icons.calendar_today,
                    label: _formatDate(report.generatedAt),
                    color: Colors.grey,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                report.periodDescription,
                style: theme.textTheme.bodySmall,
              ),
              if (report.fileSizeBytes != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.insert_drive_file,
                        size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      report.fileSizeDisplay,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: report.status == 'ready'
                          ? () => _openReport(report)
                          : null,
                      icon: Icon(Icons.visibility, size: 18),
                      label: Text('View'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: report.status == 'ready'
                          ? () => _shareReport(report)
                          : null,
                      icon: Icon(Icons.share, size: 18),
                      label: Text('Share'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(Icons.more_vert),
                    onPressed: () => _showReportOptions(report),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Filter Reports'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFilterOption('All Reports', 'all'),
            _buildFilterOption('Weekly Reports', 'weekly'),
            _buildFilterOption('Monthly Reports', 'monthly'),
            _buildFilterOption('Subject Reports', 'subject_specific'),
            _buildFilterOption('Semester Reports', 'semester'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterOption(String label, String value) {
    return RadioListTile<String>(
      title: Text(label),
      value: value,
      groupValue: _filterType,
      onChanged: (newValue) {
        setState(() => _filterType = newValue!);
        Navigator.pop(context);
      },
    );
  }

  void _showReportOptions(PerformanceReport report) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.visibility),
              title: Text('View Report'),
              enabled: report.status == 'ready',
              onTap: () {
                Navigator.pop(context);
                _openReport(report);
              },
            ),
            ListTile(
              leading: Icon(Icons.share),
              title: Text('Share Report'),
              enabled: report.status == 'ready',
              onTap: () {
                Navigator.pop(context);
                _shareReport(report);
              },
            ),
            ListTile(
              leading: Icon(Icons.download),
              title: Text('Download Report'),
              enabled: report.status == 'ready',
              onTap: () {
                Navigator.pop(context);
                _downloadReport(report);
              },
            ),
            ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Report Details'),
              onTap: () {
                Navigator.pop(context);
                _showReportDetails(report);
              },
            ),
            Divider(),
            ListTile(
              leading: Icon(Icons.delete, color: Colors.red),
              title: Text('Delete Report', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteReport(report);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openReport(PerformanceReport report) {
    if (report.status != 'ready') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report is still generating...')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReportPreviewScreen(report: report),
      ),
    );
  }

  Future<void> _shareReport(PerformanceReport report) async {
    if (report.localPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report file not found')),
      );
      return;
    }

    try {
      final file = XFile(report.localPath!);
      await Share.shareXFiles(
        [file],
        subject: report.title,
        text: 'My ${report.reportTypeDisplay} - ${report.periodDescription}',
      );
      Logger.info('Report shared: ${report.id}');
    } catch (e) {
      Logger.error('Error sharing report: ${e.toString()}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to share report')),
      );
    }
  }

  Future<void> _downloadReport(PerformanceReport report) async {
    // In a real app, this would save to Downloads folder
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Report saved to: ${report.localPath}'),
        duration: Duration(seconds: 3),
      ),
    );
  }

  void _showReportDetails(PerformanceReport report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Report Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Title', report.title),
              _buildDetailRow('Type', report.reportTypeDisplay),
              _buildDetailRow('Period', report.periodDescription),
              _buildDetailRow('Generated', _formatDateTime(report.generatedAt)),
              _buildDetailRow('Status', report.status.toUpperCase()),
              _buildDetailRow('Grade', report.performanceGrade),
              _buildDetailRow('Overall Score',
                  '${report.overallScore.toStringAsFixed(1)}%'),
              _buildDetailRow('Trend', report.trend),
              _buildDetailRow('Total Exams', '${report.totalExams}'),
              _buildDetailRow(
                  'Study Hours', '${report.studyHours.toStringAsFixed(1)}'),
              if (report.fileSizeBytes != null)
                _buildDetailRow('File Size', report.fileSizeDisplay),
              if (report.accessCount > 0)
                _buildDetailRow('Times Accessed', '${report.accessCount}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _confirmDeleteReport(PerformanceReport report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Report?'),
        content: Text(
          'Are you sure you want to delete "${report.title}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteReport(report);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteReport(PerformanceReport report) async {
    try {
      await _reportService.deleteReport(report.id);

      // Delete local file if exists
      if (report.localPath != null) {
        final file = File(report.localPath!);
        if (await file.exists()) {
          await file.delete();
        }
      }

      if (!mounted) return;

      setState(() {
        _reports.removeWhere((r) => r.id == report.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report deleted')),
      );

      Logger.info('Report deleted: ${report.id}');
    } catch (e) {
      Logger.error('Error deleting report: ${e.toString()}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete report')),
      );
    }
  }

  void _navigateToGenerateReport() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ReportGenerationScreen(),
      ),
    ).then((_) => _loadReports()); // Refresh after returning
  }

  // Helper methods
  Color _getStatusColor(String status) {
    switch (status) {
      case 'ready':
        return Colors.green;
      case 'generating':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Color _getGradeColor(String grade) {
    if (grade.startsWith('A')) return Colors.green;
    if (grade.startsWith('B')) return Colors.blue;
    if (grade.startsWith('C')) return Colors.orange;
    return Colors.red;
  }

  IconData _getReportTypeIcon(String type) {
    switch (type) {
      case 'weekly':
        return Icons.calendar_view_week;
      case 'monthly':
        return Icons.calendar_month;
      case 'subject_specific':
        return Icons.subject;
      case 'semester':
        return Icons.school;
      default:
        return Icons.description;
    }
  }

  String _getFilterTypeName() {
    switch (_filterType) {
      case 'weekly':
        return 'Weekly';
      case 'monthly':
        return 'Monthly';
      case 'subject_specific':
        return 'Subject';
      case 'semester':
        return 'Semester';
      default:
        return 'All';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
