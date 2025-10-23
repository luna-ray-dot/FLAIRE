import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/advanced_reports_generation_service.dart';
import '../../services/data_export_integration_service.dart';
import '../../services/automated_insights_service.dart';
import '../../services/parent_teacher_dashboard_service.dart';
import '../../utils/logger.dart';

/// Report Builder Widget
/// Allows users to create custom reports with template selection
class ReportBuilderWidget extends StatefulWidget {
  final String userId;
  final Function(GeneratedReport)? onReportGenerated;

  const ReportBuilderWidget({
    super.key,
    required this.userId,
    this.onReportGenerated,
  });

  @override
  State<ReportBuilderWidget> createState() => _ReportBuilderWidgetState();
}

class _ReportBuilderWidgetState extends State<ReportBuilderWidget> {
  final AdvancedReportsGenerationService _reportsService =
      AdvancedReportsGenerationService();

  String? _selectedTemplateId;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();
  String? _selectedSubject;
  List<String> _selectedSections = [];
  bool _isGenerating = false;

  List<ReportTemplate> _templates = [];

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    try {
      await _reportsService.initialize();
      final templates = _reportsService.getAvailableTemplates();
      setState(() {
        _templates = templates;
        if (templates.isNotEmpty) {
          _selectedTemplateId = templates.first.id;
          _selectedSections = List.from(templates.first.sections);
        }
      });
    } catch (e) {
      Logger.error('Error loading templates: $e');
    }
  }

  Future<void> _generateReport() async {
    if (_selectedTemplateId == null) return;

    setState(() => _isGenerating = true);

    try {
      final report = await _reportsService.generateCustomReport(
        userId: widget.userId,
        templateId: _selectedTemplateId!,
        startDate: _startDate,
        endDate: _endDate,
        subject: _selectedSubject,
        customSections: _selectedSections,
      );

      widget.onReportGenerated?.call(report);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report generated successfully!')),
        );
      }
    } catch (e) {
      Logger.error('Error generating report: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating report: $e')),
        );
      }
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Build Custom Report',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // Template selection
            DropdownButtonFormField<String>(
              value: _selectedTemplateId,
              decoration: const InputDecoration(
                labelText: 'Report Template',
                border: OutlineInputBorder(),
              ),
              items: _templates
                  .map((template) => DropdownMenuItem(
                        value: template.id,
                        child: Text(template.name),
                      ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedTemplateId = value;
                  final template = _templates.firstWhere((t) => t.id == value);
                  _selectedSections = List.from(template.sections);
                });
              },
            ),
            const SizedBox(height: 16),

            // Date range selection
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    title: const Text('Start Date'),
                    subtitle:
                        Text(DateFormat('MMM dd, yyyy').format(_startDate)),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (date != null) {
                        setState(() => _startDate = date);
                      }
                    },
                  ),
                ),
                Expanded(
                  child: ListTile(
                    title: const Text('End Date'),
                    subtitle: Text(DateFormat('MMM dd, yyyy').format(_endDate)),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _endDate,
                        firstDate: _startDate,
                        lastDate: DateTime.now(),
                      );
                      if (date != null) {
                        setState(() => _endDate = date);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Generate button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isGenerating ? null : _generateReport,
                icon: _isGenerating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.create),
                label:
                    Text(_isGenerating ? 'Generating...' : 'Generate Report'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Export Format Chooser Widget
/// Allows selection of export format (PDF, CSV, JSON)
class ExportFormatChooser extends StatelessWidget {
  final GeneratedReport report;
  final Function(String format)? onExportComplete;

  const ExportFormatChooser({
    super.key,
    required this.report,
    this.onExportComplete,
  });

  Future<void> _exportAs(BuildContext context, String format) async {
    final exportService = DataExportIntegrationService();
    await exportService.initialize();

    try {
      switch (format) {
        case 'JSON':
          final file = await exportService.exportReportAsJSON(report: report);
          await exportService.shareExportedFile(file, 'Report Export');
          await exportService.logExport(
            userId: report.userId,
            exportType: 'report',
            format: 'JSON',
            fileSize: await file.length(),
          );
          break;
        case 'CSV':
          final file = await exportService.exportReportAsCSV(report: report);
          await exportService.shareExportedFile(file, 'Report Export');
          await exportService.logExport(
            userId: report.userId,
            exportType: 'report',
            format: 'CSV',
            fileSize: await file.length(),
          );
          break;
      }

      onExportComplete?.call(format);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported as $format successfully!')),
        );
      }
    } catch (e) {
      Logger.error('Error exporting report: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error exporting: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Export Report',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _exportAs(context, 'JSON'),
                    icon: const Icon(Icons.code),
                    label: const Text('JSON'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _exportAs(context, 'CSV'),
                    icon: const Icon(Icons.table_chart),
                    label: const Text('CSV'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Report Preview Widget
/// Shows a preview of the generated report
class ReportPreviewWidget extends StatelessWidget {
  final GeneratedReport report;

  const ReportPreviewWidget({
    super.key,
    required this.report,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  report.templateName,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                Chip(
                  label: Text(
                      DateFormat('MMM dd, yyyy').format(report.generatedAt)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Period: ${DateFormat('MMM dd').format(report.startDate)} - ${DateFormat('MMM dd, yyyy').format(report.endDate)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            ...report.sections.map((section) {
              final sectionData = report.data[section];
              return _buildSection(section, sectionData);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String section, dynamic data) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _formatSectionName(section),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (data is Map)
            ...data.entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(left: 16.0, bottom: 4.0),
                  child: Text('${_formatKey(entry.key)}: ${entry.value}'),
                )),
        ],
      ),
    );
  }

  String _formatSectionName(String section) {
    return section
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  String _formatKey(String key) {
    return key
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

/// Export History Widget
/// Shows past exports with details
class ExportHistoryWidget extends StatefulWidget {
  final String userId;

  const ExportHistoryWidget({
    super.key,
    required this.userId,
  });

  @override
  State<ExportHistoryWidget> createState() => _ExportHistoryWidgetState();
}

class _ExportHistoryWidgetState extends State<ExportHistoryWidget> {
  final DataExportIntegrationService _exportService =
      DataExportIntegrationService();

  List<Map<String, dynamic>> _exports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExportHistory();
  }

  Future<void> _loadExportHistory() async {
    try {
      await _exportService.initialize();
      final exports = await _exportService.getExportHistory(widget.userId);
      setState(() {
        _exports = exports;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading export history: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Export History',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (_exports.isEmpty)
              const Text('No exports yet')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _exports.length,
                itemBuilder: (context, index) {
                  final export = _exports[index];
                  return ListTile(
                    leading: Icon(_getFormatIcon(export['format'] as String)),
                    title: Text(export['exportType'] as String),
                    subtitle: Text(
                      '${export['format']} • ${_formatFileSize(export['fileSize'] as int)}',
                    ),
                    trailing: Text(
                      _formatDate(export['exportedAt']),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  IconData _getFormatIcon(String format) {
    switch (format) {
      case 'PDF':
        return Icons.picture_as_pdf;
      case 'CSV':
        return Icons.table_chart;
      case 'JSON':
        return Icons.code;
      default:
        return Icons.insert_drive_file;
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return 'Unknown';
    // Handle both Timestamp and DateTime
    final date = timestamp is DateTime ? timestamp : DateTime.now();
    return DateFormat('MMM dd, yyyy').format(date);
  }
}

/// Insight Schedule Manager Widget
/// Manages automated insight schedules
class InsightScheduleManager extends StatefulWidget {
  final String userId;

  const InsightScheduleManager({
    super.key,
    required this.userId,
  });

  @override
  State<InsightScheduleManager> createState() => _InsightScheduleManagerState();
}

class _InsightScheduleManagerState extends State<InsightScheduleManager> {
  final AutomatedInsightsService _insightsService = AutomatedInsightsService();

  List<InsightSchedule> _schedules = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSchedules();
  }

  Future<void> _loadSchedules() async {
    try {
      await _insightsService.initialize();
      final schedules = await _insightsService.getUserSchedules(widget.userId);
      setState(() {
        _schedules = schedules;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading schedules: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleSchedule(InsightSchedule schedule) async {
    try {
      await _insightsService.updateSchedule(
        schedule.id,
        active: !schedule.active,
      );
      await _loadSchedules();
    } catch (e) {
      Logger.error('Error toggling schedule: $e');
    }
  }

  Future<void> _createSchedule(String type, String frequency) async {
    try {
      await _insightsService.createSchedule(
        userId: widget.userId,
        type: type,
        frequency: frequency,
      );
      await _loadSchedules();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Schedule created successfully!')),
        );
      }
    } catch (e) {
      Logger.error('Error creating schedule: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating schedule: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Automated Insights',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _showCreateScheduleDialog(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_schedules.isEmpty)
              const Text('No scheduled insights')
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _schedules.length,
                itemBuilder: (context, index) {
                  final schedule = _schedules[index];
                  return SwitchListTile(
                    title: Text(_formatScheduleType(schedule.type)),
                    subtitle: Text('Frequency: ${schedule.frequency}'),
                    value: schedule.active,
                    onChanged: (_) => _toggleSchedule(schedule),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showCreateScheduleDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Insight Schedule'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Weekly Summary'),
              onTap: () {
                Navigator.pop(context);
                _createSchedule('weekly_summary', 'weekly');
              },
            ),
            ListTile(
              title: const Text('Monthly Report'),
              onTap: () {
                Navigator.pop(context);
                _createSchedule('monthly_report', 'monthly');
              },
            ),
            ListTile(
              title: const Text('Performance Alerts'),
              onTap: () {
                Navigator.pop(context);
                _createSchedule('performance_alert', 'daily');
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatScheduleType(String type) {
    return type
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }
}

/// Observer Dashboard Widget
/// Shows student progress for parent/teacher observers
class ObserverDashboardWidget extends StatefulWidget {
  final String observerId;
  final String studentId;

  const ObserverDashboardWidget({
    super.key,
    required this.observerId,
    required this.studentId,
  });

  @override
  State<ObserverDashboardWidget> createState() =>
      _ObserverDashboardWidgetState();
}

class _ObserverDashboardWidgetState extends State<ObserverDashboardWidget> {
  final ParentTeacherDashboardService _dashboardService =
      ParentTeacherDashboardService();

  Map<String, dynamic> _dashboardData = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      await _dashboardService.initialize();
      final data = await _dashboardService.getObserverDashboardData(
        observerId: widget.observerId,
        studentId: widget.studentId,
      );
      setState(() {
        _dashboardData = data;
        _isLoading = false;
      });
    } catch (e) {
      Logger.error('Error loading observer dashboard: $e');
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      child: Column(
        children: [
          if (_dashboardData['progress'] != null)
            _buildProgressCard(
                _dashboardData['progress'] as Map<String, dynamic>),
          if (_dashboardData['studyTime'] != null)
            _buildStudyTimeCard(
                _dashboardData['studyTime'] as Map<String, dynamic>),
          if (_dashboardData['performance'] != null)
            _buildPerformanceCard(
                _dashboardData['performance'] as Map<String, dynamic>),
          if (_dashboardData['achievements'] != null)
            _buildAchievementsCard(_dashboardData['achievements'] as List),
        ],
      ),
    );
  }

  Widget _buildProgressCard(Map<String, dynamic> progress) {
    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Progress Overview',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text('Recent Sessions'),
              trailing: Text('${progress['recentSessions']}'),
            ),
            ListTile(
              leading: const Icon(Icons.flag),
              title: const Text('Active Goals'),
              trailing: Text('${progress['activeGoals']}'),
            ),
            ListTile(
              leading: const Icon(Icons.show_chart),
              title: const Text('Study Days (Week)'),
              trailing: Text('${progress['weeklyStudyDays']}'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudyTimeCard(Map<String, dynamic> studyTime) {
    final totalMinutes = studyTime['weeklyTotal'] as int;
    final hours = totalMinutes ~/ 60;
    final minutes = totalMinutes % 60;

    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Study Time (This Week)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Total Time'),
              trailing: Text('${hours}h ${minutes}m'),
            ),
            ListTile(
              leading: const Icon(Icons.trending_up),
              title: const Text('Daily Average'),
              trailing: Text(
                '${(studyTime['dailyAverage'] as double).toStringAsFixed(0)} min',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceCard(Map<String, dynamic> performance) {
    final accuracy = (performance['weeklyAccuracy'] as double) * 100;

    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Performance',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Weekly Accuracy'),
              trailing: Text('${accuracy.toStringAsFixed(1)}%'),
            ),
            ListTile(
              leading: const Icon(Icons.timeline),
              title: const Text('Trend'),
              trailing: Text(performance['trend'] as String),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementsCard(List achievements) {
    return Card(
      margin: const EdgeInsets.all(8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent Achievements',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (achievements.isEmpty)
              const Text('No recent achievements')
            else
              ...achievements.take(5).map((achievement) => ListTile(
                    leading:
                        const Icon(Icons.emoji_events, color: Colors.amber),
                    title:
                        Text(achievement['name'] as String? ?? 'Achievement'),
                    subtitle: Text(
                      _formatAchievementDate(achievement['earnedAt']),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  String _formatAchievementDate(dynamic timestamp) {
    if (timestamp == null) return 'Recently';
    final date = timestamp is DateTime ? timestamp : DateTime.now();
    return DateFormat('MMM dd').format(date);
  }
}
