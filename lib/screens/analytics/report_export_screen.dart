import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../services/report_export_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui/glass_card.dart';
import '../../providers/gradient_theme_provider.dart';
import 'package:provider/provider.dart';
import '../../utils/logger.dart';

/// Report Export Screen
/// Allows users to export study reports in PDF/CSV formats
/// Features: Weekly/Monthly/Custom reports, Email sharing, Link generation
class ReportExportScreen extends StatefulWidget {
  const ReportExportScreen({super.key});

  @override
  State<ReportExportScreen> createState() => _ReportExportScreenState();
}

class _ReportExportScreenState extends State<ReportExportScreen>
    with SingleTickerProviderStateMixin {
  final ReportExportService _exportService = ReportExportService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Report configuration
  String _selectedReportType = 'weekly'; // weekly, monthly, custom
  String _selectedFormat = 'pdf'; // pdf, csv
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();

  // UI state
  bool _isGenerating = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.getGradientForType(GradientType.analytics),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppTheme.spacingM),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildReportTypeSelector(),
                      const SizedBox(height: AppTheme.spacingM),
                      _buildDateRangePicker(),
                      const SizedBox(height: AppTheme.spacingM),
                      _buildFormatSelector(),
                      const SizedBox(height: AppTheme.spacingM),
                      _buildActionButtons(),
                      const SizedBox(height: AppTheme.spacingL),
                      _buildQuickExportOptions(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: AppTheme.spacingS),
          Expanded(
            child: AppTheme.gradientText(
              'Export Reports',
              style: AppTheme.headline2.copyWith(color: Colors.white),
            ),
          ),
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: 1.0 + (_pulseController.value * 0.15),
                child: Container(
                  padding: const EdgeInsets.all(AppTheme.spacingS),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.file_download,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReportTypeSelector() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.assessment, color: AppTheme.primaryColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Report Type',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Wrap(
            spacing: AppTheme.spacingS,
            runSpacing: AppTheme.spacingS,
            children: [
              _buildReportTypeChip('weekly', 'Weekly', Icons.view_week),
              _buildReportTypeChip('monthly', 'Monthly', Icons.calendar_month),
              _buildReportTypeChip('custom', 'Custom Range', Icons.date_range),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportTypeChip(String type, String label, IconData icon) {
    final isSelected = _selectedReportType == type;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedReportType = type;

          // Auto-adjust dates based on type
          final now = DateTime.now();
          if (type == 'weekly') {
            _startDate = now.subtract(const Duration(days: 7));
            _endDate = now;
          } else if (type == 'monthly') {
            _startDate = DateTime(now.year, now.month, 1);
            _endDate = DateTime(now.year, now.month + 1, 0);
          }
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spacingM,
          vertical: AppTheme.spacingS,
        ),
        decoration: BoxDecoration(
          gradient: isSelected
              ? AppTheme.primaryGradient
              : LinearGradient(
                  colors: [
                    Colors.grey.shade200,
                    Colors.grey.shade300,
                  ],
                ),
          borderRadius: BorderRadius.circular(AppTheme.radiusXL),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : AppTheme.textSecondary,
              size: 20,
            ),
            const SizedBox(width: AppTheme.spacingS),
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                color: isSelected ? Colors.white : AppTheme.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRangePicker() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.date_range, color: AppTheme.secondaryColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Date Range',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildDateField(
                  'Start Date',
                  _startDate,
                  (date) => setState(() => _startDate = date),
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _buildDateField(
                  'End Date',
                  _endDate,
                  (date) => setState(() => _endDate = date),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateField(
    String label,
    DateTime date,
    Function(DateTime) onDateSelected,
  ) {
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: const ColorScheme.light(
                  primary: AppTheme.primaryColor,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: Colors.black,
                ),
              ),
              child: child!,
            );
          },
        );

        if (picked != null) {
          onDateSelected(picked);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: AppTheme.borderColor.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppTheme.caption.copyWith(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: AppTheme.spacingXS),
            Row(
              children: [
                const Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: AppTheme.spacingS),
                Text(
                  DateFormat('MMM dd, yyyy').format(date),
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatSelector() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.description, color: AppTheme.accentColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Export Format',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                  child: _buildFormatChip('pdf', 'PDF', Icons.picture_as_pdf)),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                  child: _buildFormatChip('csv', 'CSV', Icons.table_chart)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormatChip(String format, String label, IconData icon) {
    final isSelected = _selectedFormat == format;

    return GestureDetector(
      onTap: () => setState(() => _selectedFormat = format),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          gradient: isSelected
              ? AppTheme.successGradient
              : LinearGradient(
                  colors: [
                    Colors.grey.shade200,
                    Colors.grey.shade300,
                  ],
                ),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.successColor.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : AppTheme.textSecondary,
              size: 32,
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              label,
              style: AppTheme.bodyMedium.copyWith(
                color: isSelected ? Colors.white : AppTheme.textPrimary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        // Generate & Share Button
        Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: AppTheme.primaryGradient,
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: _isGenerating ? null : _generateAndShare,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
            ),
            child: _isGenerating
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.file_download, color: Colors.white),
                      const SizedBox(width: AppTheme.spacingS),
                      Text(
                        'Generate & Share',
                        style: AppTheme.labelLarge.copyWith(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: AppTheme.spacingM),

        // Email Report Button
        OutlinedButton.icon(
          onPressed: _isGenerating ? null : _emailReport,
          icon: const Icon(Icons.email, color: AppTheme.primaryColor),
          label: Text(
            'Email Report',
            style: AppTheme.labelLarge.copyWith(
              color: AppTheme.primaryColor,
            ),
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            side: const BorderSide(color: AppTheme.primaryColor, width: 2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickExportOptions() {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flash_on, color: AppTheme.warningColor),
              const SizedBox(width: AppTheme.spacingS),
              Text(
                'Quick Export',
                style: AppTheme.headline4.copyWith(color: AppTheme.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingM),
          _buildQuickExportButton(
            'Last 7 Days',
            Icons.calendar_view_week,
            () => _quickExport(7),
          ),
          const SizedBox(height: AppTheme.spacingS),
          _buildQuickExportButton(
            'Last 30 Days',
            Icons.calendar_view_month,
            () => _quickExport(30),
          ),
          const SizedBox(height: AppTheme.spacingS),
          _buildQuickExportButton(
            'This Month',
            Icons.calendar_month,
            _quickExportThisMonth,
          ),
        ],
      ),
    );
  }

  Widget _buildQuickExportButton(
    String label,
    IconData icon,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: _isGenerating ? null : onTap,
      borderRadius: BorderRadius.circular(AppTheme.radiusM),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: AppTheme.borderColor.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingS),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppTheme.primaryColor, size: 20),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: Text(
                label,
                style: AppTheme.bodyMedium.copyWith(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  // === REAL DATA IMPLEMENTATION ===

  /// Fetch real analytics data from Firestore
  Future<Map<String, dynamic>> _fetchAnalyticsData(
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Fetch study sessions
      final sessionsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('study_sessions')
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      // Fetch flashcard reviews
      final flashcardsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('flashcard_reviews')
          .where('reviewedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('reviewedAt', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      // Fetch exam results
      final examsSnapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('exam_results')
          .where('completedAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('completedAt',
              isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      // Calculate total study hours
      double totalStudyHours = 0;
      int totalSessions = sessionsSnapshot.docs.length;
      Map<String, double> subjectHours = {};

      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final duration = (data['duration'] as num?)?.toDouble() ?? 0;
        totalStudyHours += duration / 60; // Convert minutes to hours

        final subject = data['subject'] as String? ?? 'Unknown';
        subjectHours[subject] = (subjectHours[subject] ?? 0) + (duration / 60);
      }

      // Calculate flashcard stats
      int totalFlashcardsReviewed = flashcardsSnapshot.docs.length;
      int masteredCount = flashcardsSnapshot.docs
          .where((doc) => (doc.data()['level'] as num?) == 5)
          .length;

      // Calculate exam stats
      double totalExamScore = 0;
      int examCount = examsSnapshot.docs.length;

      for (var doc in examsSnapshot.docs) {
        final data = doc.data();
        final score = (data['score'] as num?)?.toDouble() ?? 0;
        totalExamScore += score;
      }

      double avgExamScore = examCount > 0 ? totalExamScore / examCount : 0;

      // Calculate daily breakdown
      Map<String, double> dailyStudyHours = {};
      for (var doc in sessionsSnapshot.docs) {
        final data = doc.data();
        final timestamp = (data['startTime'] as Timestamp?)?.toDate();
        if (timestamp != null) {
          final dateKey = DateFormat('yyyy-MM-dd').format(timestamp);
          final duration = (data['duration'] as num?)?.toDouble() ?? 0;
          dailyStudyHours[dateKey] =
              (dailyStudyHours[dateKey] ?? 0) + (duration / 60);
        }
      }

      // Compile report data
      return {
        'studyHours': totalStudyHours,
        'sessions': totalSessions,
        'avgScore': avgExamScore,
        'flashcardsReviewed': totalFlashcardsReviewed,
        'flashcardsMastered': masteredCount,
        'examsCompleted': examCount,
        'subjectBreakdown': subjectHours,
        'dailyBreakdown': dailyStudyHours,
        'startDate': DateFormat('MMM dd, yyyy').format(startDate),
        'endDate': DateFormat('MMM dd, yyyy').format(endDate),
        'generatedAt': DateFormat('MMM dd, yyyy HH:mm').format(DateTime.now()),
      };
    } catch (e) {
      Logger.error('Error fetching analytics data: $e');
      rethrow;
    }
  }

  /// Generate and share report
  Future<void> _generateAndShare() async {
    setState(() => _isGenerating = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        _showSnackBar('Please login to export reports', isError: true);
        return;
      }

      // Fetch real data
      final reportData = await _fetchAnalyticsData(_startDate, _endDate);

      // Generate report based on format
      final reportFile = _selectedFormat == 'pdf'
          ? (_selectedReportType == 'monthly'
              ? await _exportService.exportMonthlyReportToPDF(
                  reportData: reportData,
                  userId: userId,
                  monthStart: _startDate,
                  monthEnd: _endDate,
                )
              : await _exportService.exportWeeklyReportToPDF(
                  reportData: reportData,
                  userId: userId,
                  weekStart: _startDate,
                  weekEnd: _endDate,
                ))
          : await _exportService.exportReportToCSV(
              reportData: reportData,
              reportType: _selectedReportType,
              startDate: _startDate,
              endDate: _endDate,
            );

      // Share the report
      await _exportService.shareReport(
        reportFile: reportFile,
        reportType: _selectedReportType,
        subject:
            'FLAIRE Study Report - ${DateFormat('MMM dd').format(_startDate)} to ${DateFormat('MMM dd').format(_endDate)}',
        body: 'Here is your study report from FLAIRE.',
      );

      _showSnackBar('Report generated and shared successfully!');
    } catch (e) {
      Logger.error('Error generating report: $e');
      _showSnackBar('Failed to generate report: ${e.toString()}',
          isError: true);
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  /// Email report to specified recipients
  Future<void> _emailReport() async {
    // Show dialog to get email addresses
    final emailController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Email Report'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Enter email addresses (comma-separated):'),
            const SizedBox(height: AppTheme.spacingM),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                hintText: 'email1@example.com, email2@example.com',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );

    if (confirmed != true || emailController.text.trim().isEmpty) {
      return;
    }

    setState(() => _isGenerating = true);

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        _showSnackBar('Please login to email reports', isError: true);
        return;
      }

      // Parse email addresses
      final emails = emailController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      if (emails.isEmpty) {
        _showSnackBar('Please enter at least one email address', isError: true);
        return;
      }

      // Fetch real data
      final reportData = await _fetchAnalyticsData(_startDate, _endDate);

      // Generate report
      final reportFile = _selectedFormat == 'pdf'
          ? (_selectedReportType == 'monthly'
              ? await _exportService.exportMonthlyReportToPDF(
                  reportData: reportData,
                  userId: userId,
                  monthStart: _startDate,
                  monthEnd: _endDate,
                )
              : await _exportService.exportWeeklyReportToPDF(
                  reportData: reportData,
                  userId: userId,
                  weekStart: _startDate,
                  weekEnd: _endDate,
                ))
          : await _exportService.exportReportToCSV(
              reportData: reportData,
              reportType: _selectedReportType,
              startDate: _startDate,
              endDate: _endDate,
            );

      // Email the report
      await _exportService.emailReport(
        reportFile: reportFile,
        recipients: emails,
        reportType: _selectedReportType,
        customMessage:
            'Please find attached your FLAIRE study report for ${DateFormat('MMM dd').format(_startDate)} to ${DateFormat('MMM dd').format(_endDate)}.',
      );

      _showSnackBar('Report sent to ${emails.length} recipient(s)!');
    } catch (e) {
      Logger.error('Error emailing report: $e');
      _showSnackBar('Failed to email report: ${e.toString()}', isError: true);
    } finally {
      setState(() => _isGenerating = false);
    }
  }

  /// Quick export for last N days
  Future<void> _quickExport(int days) async {
    setState(() {
      _selectedReportType = 'custom';
      _startDate = DateTime.now().subtract(Duration(days: days));
      _endDate = DateTime.now();
    });

    await _generateAndShare();
  }

  /// Quick export for this month
  Future<void> _quickExportThisMonth() async {
    final now = DateTime.now();
    setState(() {
      _selectedReportType = 'monthly';
      _startDate = DateTime(now.year, now.month, 1);
      _endDate = DateTime(now.year, now.month + 1, 0);
    });

    await _generateAndShare();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: AppTheme.spacingS),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? AppTheme.errorColor : AppTheme.successColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
        ),
      ),
    );
  }
}
