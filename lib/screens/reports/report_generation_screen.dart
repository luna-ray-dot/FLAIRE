import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/analytics/performance_report.dart';
import '../../services/reports/report_generation_service.dart';
import '../../services/auth_service.dart';
import '../../utils/logger.dart';

/// Screen for generating new performance reports
class ReportGenerationScreen extends StatefulWidget {
  const ReportGenerationScreen({super.key});

  @override
  State<ReportGenerationScreen> createState() => _ReportGenerationScreenState();
}

class _ReportGenerationScreenState extends State<ReportGenerationScreen> {
  final ReportGenerationService _reportService = ReportGenerationService();

  String _reportType = 'weekly';
  DateTime _periodStart = DateTime.now().subtract(Duration(days: 7));
  DateTime _periodEnd = DateTime.now();
  String? _selectedSubject;
  bool _includeCharts = true;
  bool _includeRecommendations = true;
  bool _generateAISummary = true;
  bool _isGenerating = false;

  final List<String> _subjects = [
    'Mathematics',
    'Physics',
    'Chemistry',
    'Biology',
    'English',
    'History',
    'Computer Science',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('📄 Generate Report'),
      ),
      body: _isGenerating ? _buildGeneratingView() : _buildConfigurationView(),
      bottomNavigationBar: _isGenerating
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: _generateReport,
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    'Generate Report',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildConfigurationView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Report Type'),
          _buildReportTypeSelector(),
          const SizedBox(height: 24),
          _buildSectionTitle('Time Period'),
          _buildDateRangePicker(),
          const SizedBox(height: 24),
          if (_reportType == 'subject_specific') ...[
            _buildSectionTitle('Subject'),
            _buildSubjectSelector(),
            const SizedBox(height: 24),
          ],
          _buildSectionTitle('Report Options'),
          _buildReportOptions(),
          const SizedBox(height: 24),
          _buildSummaryCard(),
        ],
      ),
    );
  }

  Widget _buildGeneratingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 100,
            height: 100,
            child: CircularProgressIndicator(strokeWidth: 6),
          ),
          const SizedBox(height: 24),
          Text(
            'Generating Report...',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'This may take a moment',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: LinearProgressIndicator(),
          ),
          const SizedBox(height: 24),
          Text(
            '✨ AI is analyzing your performance...',
            style: TextStyle(
              fontSize: 14,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
    );
  }

  Widget _buildReportTypeSelector() {
    return Card(
      child: Column(
        children: [
          RadioListTile<String>(
            title: Row(
              children: [
                Icon(Icons.calendar_view_week, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Weekly Report'),
                      Text(
                        'Last 7 days performance',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            value: 'weekly',
            groupValue: _reportType,
            onChanged: (value) {
              setState(() {
                _reportType = value!;
                _updateDefaultPeriod();
              });
            },
          ),
          Divider(height: 1),
          RadioListTile<String>(
            title: Row(
              children: [
                Icon(Icons.calendar_month, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Monthly Report'),
                      Text(
                        'Last 30 days performance',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            value: 'monthly',
            groupValue: _reportType,
            onChanged: (value) {
              setState(() {
                _reportType = value!;
                _updateDefaultPeriod();
              });
            },
          ),
          Divider(height: 1),
          RadioListTile<String>(
            title: Row(
              children: [
                Icon(Icons.subject, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Subject-Specific'),
                      Text(
                        'Focus on one subject',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            value: 'subject_specific',
            groupValue: _reportType,
            onChanged: (value) {
              setState(() {
                _reportType = value!;
                _updateDefaultPeriod();
              });
            },
          ),
          Divider(height: 1),
          RadioListTile<String>(
            title: Row(
              children: [
                Icon(Icons.school, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Semester Report'),
                      Text(
                        'Complete semester overview',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            value: 'semester',
            groupValue: _reportType,
            onChanged: (value) {
              setState(() {
                _reportType = value!;
                _updateDefaultPeriod();
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangePicker() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            InkWell(
              onTap: () => _selectDate(context, true),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Start Date',
                  prefixIcon: Icon(Icons.calendar_today),
                  border: OutlineInputBorder(),
                ),
                child: Text(_formatDate(_periodStart)),
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () => _selectDate(context, false),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'End Date',
                  prefixIcon: Icon(Icons.calendar_today),
                  border: OutlineInputBorder(),
                ),
                child: Text(_formatDate(_periodEnd)),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Period: ${_periodEnd.difference(_periodStart).inDays} days',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DropdownButtonFormField<String>(
          decoration: InputDecoration(
            labelText: 'Select Subject',
            prefixIcon: Icon(Icons.subject),
            border: OutlineInputBorder(),
          ),
          value: _selectedSubject,
          items: _subjects.map((subject) {
            return DropdownMenuItem(
              value: subject,
              child: Text(subject),
            );
          }).toList(),
          onChanged: (value) {
            setState(() => _selectedSubject = value);
          },
          hint: Text('Choose a subject'),
        ),
      ),
    );
  }

  Widget _buildReportOptions() {
    return Card(
      child: Column(
        children: [
          SwitchListTile(
            title: Text('Include Charts'),
            subtitle: Text('Visual performance charts and graphs'),
            value: _includeCharts,
            onChanged: (value) => setState(() => _includeCharts = value),
            secondary: Icon(Icons.bar_chart),
          ),
          Divider(height: 1),
          SwitchListTile(
            title: Text('Include Recommendations'),
            subtitle: Text('Personalized study recommendations'),
            value: _includeRecommendations,
            onChanged: (value) =>
                setState(() => _includeRecommendations = value),
            secondary: Icon(Icons.lightbulb_outline),
          ),
          Divider(height: 1),
          SwitchListTile(
            title: Row(
              children: [
                Text('Generate AI Summary'),
                const SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '✨ AI',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            subtitle: Text('Claude AI-powered executive summary'),
            value: _generateAISummary,
            onChanged: (value) => setState(() => _generateAISummary = value),
            secondary: Icon(Icons.psychology),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Report Summary',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildSummaryRow('Type', _getReportTypeName()),
            _buildSummaryRow('Period',
                '${_formatDate(_periodStart)} - ${_formatDate(_periodEnd)}'),
            if (_reportType == 'subject_specific')
              _buildSummaryRow('Subject', _selectedSubject ?? 'Not selected'),
            _buildSummaryRow('Charts', _includeCharts ? 'Yes' : 'No'),
            _buildSummaryRow(
                'Recommendations', _includeRecommendations ? 'Yes' : 'No'),
            _buildSummaryRow('AI Summary', _generateAISummary ? 'Yes ✨' : 'No'),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 130,
            child: Text(
              '$label:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _periodStart : _periodEnd,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _periodStart = picked;
          // Ensure end date is after start date
          if (_periodEnd.isBefore(_periodStart)) {
            _periodEnd = _periodStart.add(Duration(days: 7));
          }
        } else {
          _periodEnd = picked;
          // Ensure start date is before end date
          if (_periodStart.isAfter(_periodEnd)) {
            _periodStart = _periodEnd.subtract(Duration(days: 7));
          }
        }
      });
    }
  }

  void _updateDefaultPeriod() {
    final now = DateTime.now();
    switch (_reportType) {
      case 'weekly':
        _periodStart = now.subtract(Duration(days: 7));
        _periodEnd = now;
        break;
      case 'monthly':
        _periodStart = now.subtract(Duration(days: 30));
        _periodEnd = now;
        break;
      case 'semester':
        _periodStart = now.subtract(Duration(days: 120));
        _periodEnd = now;
        break;
      default:
        _periodStart = now.subtract(Duration(days: 30));
        _periodEnd = now;
    }
  }

  Future<void> _generateReport() async {
    // Validation
    if (_reportType == 'subject_specific' && _selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select a subject')),
      );
      return;
    }

    if (_periodEnd.isBefore(_periodStart)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('End date must be after start date')),
      );
      return;
    }

    try {
      setState(() => _isGenerating = true);

      final authService = Provider.of<AuthService>(context, listen: false);
      final userId = authService.currentUser?.uid;

      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final request = ReportGenerationRequest(
        userId: userId,
        reportType: _reportType,
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        subject: _selectedSubject,
        includeCharts: _includeCharts,
        includeRecommendations: _includeRecommendations,
        generateAISummary: _generateAISummary,
      );

      final report = await _reportService.generateReport(request);

      if (!mounted) return;

      Logger.info('Report generated successfully: ${report.id}');

      // Show success dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 28),
              const SizedBox(width: 12),
              Text('Report Generated!'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  'Your ${_getReportTypeName()} has been successfully generated.'),
              const SizedBox(height: 16),
              Text(
                'Grade: ${report.performanceGrade}',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                'Score: ${report.overallScore.toStringAsFixed(1)}%',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close generation screen
              },
              child: Text('Done'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Close generation screen
                // Navigate to report preview would be here
              },
              child: Text('View Report'),
            ),
          ],
        ),
      );
    } catch (e) {
      Logger.error('Error generating report: ${e.toString()}');
      if (!mounted) return;

      setState(() => _isGenerating = false);

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.red, size: 28),
              const SizedBox(width: 12),
              Text('Generation Failed'),
            ],
          ),
          content: Text(
            'Failed to generate report: ${e.toString()}\n\nPlease try again.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  String _getReportTypeName() {
    switch (_reportType) {
      case 'weekly':
        return 'Weekly Report';
      case 'monthly':
        return 'Monthly Report';
      case 'subject_specific':
        return 'Subject Report';
      case 'semester':
        return 'Semester Report';
      default:
        return 'Performance Report';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
