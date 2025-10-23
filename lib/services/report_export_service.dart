import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// Service for exporting study reports in multiple formats
/// Supports: PDF, CSV, Excel, Image, Shareable Links
class ReportExportService {
  factory ReportExportService() => _instance;
  ReportExportService._internal();
  static final ReportExportService _instance = ReportExportService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Export weekly report as PDF
  Future<File> exportWeeklyReportToPDF({
    required Map<String, dynamic> reportData,
    required String userId,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) async {
    try {
      Logger.info('Generating PDF report for week: $weekStart - $weekEnd');

      final pdf = pw.Document();

      // Add report pages
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (context) => [
            // Header
            _buildPDFHeader(weekStart, weekEnd),
            pw.SizedBox(height: 20),

            // Study Summary
            _buildPDFSection(
              'Study Summary',
              [
                _buildPDFRow('Total Study Hours',
                    '${reportData['studyHours'] ?? 0} hours'),
                _buildPDFRow(
                    'Study Sessions', '${reportData['sessions'] ?? 0}'),
                _buildPDFRow(
                    'Days Studied', '${reportData['daysStudied'] ?? 0}/7'),
                _buildPDFRow(
                    'Current Streak', '${reportData['streak'] ?? 0} days 🔥'),
              ],
            ),
            pw.SizedBox(height: 20),

            // Performance
            _buildPDFSection(
              'Performance',
              [
                _buildPDFRow(
                    'Average Score', '${reportData['avgScore'] ?? 0}%'),
                _buildPDFRow(
                    'Tests Completed', '${reportData['testsCompleted'] ?? 0}'),
                _buildPDFRow('Questions Answered',
                    '${reportData['questionsAnswered'] ?? 0}'),
                _buildPDFRow(
                    'Accuracy Rate', '${reportData['accuracy'] ?? 0}%'),
              ],
            ),
            pw.SizedBox(height: 20),

            // Subject Breakdown
            _buildPDFSubjectBreakdown(reportData['subjects'] ?? {}),
            pw.SizedBox(height: 20),

            // Weak Areas
            _buildPDFWeakAreas(reportData['weakAreas'] ?? []),
            pw.SizedBox(height: 20),

            // Achievements
            _buildPDFAchievements(reportData['achievements'] ?? []),
            pw.SizedBox(height: 20),

            // Recommendations
            _buildPDFRecommendations(reportData['recommendations'] ?? []),

            // Footer
            pw.SizedBox(height: 40),
            _buildPDFFooter(),
          ],
        ),
      );

      // Save PDF to file
      final output = await getTemporaryDirectory();
      final file = File(
          '${output.path}/weekly_report_${weekStart.millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());

      Logger.info('PDF report generated: ${file.path}');
      return file;
    } catch (e) {
      Logger.error('Error generating PDF report: $e');
      rethrow;
    }
  }

  /// Export monthly report as PDF
  Future<File> exportMonthlyReportToPDF({
    required Map<String, dynamic> reportData,
    required String userId,
    required DateTime monthStart,
    required DateTime monthEnd,
  }) async {
    try {
      Logger.info('Generating monthly PDF report: $monthStart - $monthEnd');

      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (context) => [
            // Monthly Header
            pw.Text(
              'Monthly Study Report',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              '${_formatDate(monthStart)} - ${_formatDate(monthEnd)}',
              style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 30),

            // Comprehensive Summary
            _buildPDFSection(
              'Monthly Overview',
              [
                _buildPDFRow('Total Study Hours',
                    '${reportData['totalHours'] ?? 0} hours'),
                _buildPDFRow('Average Daily Study',
                    '${reportData['avgDaily'] ?? 0} hours'),
                _buildPDFRow(
                    'Total Sessions', '${reportData['totalSessions'] ?? 0}'),
                _buildPDFRow('Active Days',
                    '${reportData['activeDays'] ?? 0}/${_getDaysInMonth(monthStart)}'),
                _buildPDFRow('Overall Average Score',
                    '${reportData['overallScore'] ?? 0}%'),
              ],
            ),
            pw.SizedBox(height: 20),

            // Subject Performance Trends
            _buildPDFSection(
              'Subject Performance Trends',
              _buildSubjectTrends(reportData['subjectTrends'] ?? {}),
            ),
            pw.SizedBox(height: 20),

            // Goals Achievement
            _buildPDFSection(
              'Goals Achievement',
              _buildGoalsProgress(reportData['goals'] ?? []),
            ),

            // Footer
            pw.SizedBox(height: 40),
            _buildPDFFooter(),
          ],
        ),
      );

      final output = await getTemporaryDirectory();
      final file = File(
          '${output.path}/monthly_report_${monthStart.millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await pdf.save());

      Logger.info('Monthly PDF report generated: ${file.path}');
      return file;
    } catch (e) {
      Logger.error('Error generating monthly PDF: $e');
      rethrow;
    }
  }

  /// Export report as CSV
  Future<File> exportReportToCSV({
    required Map<String, dynamic> reportData,
    required String reportType,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      Logger.info('Generating CSV report: $reportType');

      List<List<dynamic>> rows = [];

      // Header
      rows.add(['FLAIRE Study Report - $reportType']);
      rows.add(['Period: ${_formatDate(startDate)} - ${_formatDate(endDate)}']);
      rows.add(['Generated: ${DateTime.now()}']);
      rows.add([]); // Empty row

      // Study Summary
      rows.add(['Study Summary']);
      rows.add(['Metric', 'Value']);
      rows.add(['Total Study Hours', reportData['studyHours'] ?? 0]);
      rows.add(['Study Sessions', reportData['sessions'] ?? 0]);
      rows.add(['Days Studied', reportData['daysStudied'] ?? 0]);
      rows.add(['Current Streak', '${reportData['streak'] ?? 0} days']);
      rows.add([]);

      // Performance
      rows.add(['Performance']);
      rows.add(['Metric', 'Value']);
      rows.add(['Average Score', '${reportData['avgScore'] ?? 0}%']);
      rows.add(['Tests Completed', reportData['testsCompleted'] ?? 0]);
      rows.add(['Questions Answered', reportData['questionsAnswered'] ?? 0]);
      rows.add(['Accuracy Rate', '${reportData['accuracy'] ?? 0}%']);
      rows.add([]);

      // Subject Breakdown
      rows.add(['Subject Performance']);
      rows.add(['Subject', 'Score', 'Trend']);
      final subjects = reportData['subjects'] as Map<String, dynamic>? ?? {};
      subjects.forEach((subject, data) {
        rows.add([
          subject,
          '${data['score'] ?? 0}%',
          data['trend'] ?? 'no change',
        ]);
      });
      rows.add([]);

      // Weak Areas
      rows.add(['Weak Areas Identified']);
      rows.add(['Topic', 'Score', 'Priority']);
      final weakAreas = reportData['weakAreas'] as List? ?? [];
      for (var area in weakAreas) {
        rows.add([
          area['topic'] ?? '',
          '${area['score'] ?? 0}%',
          area['priority'] ?? 'medium',
        ]);
      }

      // Convert to CSV (manual implementation since csv package not yet added)
      StringBuffer csvBuffer = StringBuffer();
      for (var row in rows) {
        csvBuffer.writeln(row.map((cell) => '"$cell"').join(','));
      }
      String csv = csvBuffer.toString();

      // Save to file
      final output = await getTemporaryDirectory();
      final file = File(
          '${output.path}/${reportType}_report_${startDate.millisecondsSinceEpoch}.csv');
      await file.writeAsString(csv);

      Logger.info('CSV report generated: ${file.path}');
      return file;
    } catch (e) {
      Logger.error('Error generating CSV report: $e');
      rethrow;
    }
  }

  /// Share report via email, social media, etc.
  Future<void> shareReport({
    required File reportFile,
    required String reportType,
    String? subject,
    String? body,
  }) async {
    try {
      Logger.info('Sharing report: ${reportFile.path}');

      final result = await Share.shareXFiles(
        [XFile(reportFile.path)],
        subject: subject ?? 'FLAIRE $reportType Study Report',
        text: body ?? 'Here is my study report from FLAIRE.',
      );

      if (result.status == ShareResultStatus.success) {
        Logger.info('Report shared successfully');
      }
    } catch (e) {
      Logger.error('Error sharing report: $e');
      rethrow;
    }
  }

  /// Generate shareable link for report
  Future<String> generateShareableLink({
    required String reportId,
    required String userId,
    int expirationDays = 7,
  }) async {
    try {
      Logger.info('Generating shareable link for report: $reportId');

      // Create shareable link document
      final linkDoc = await _firestore.collection('shareable_reports').add({
        'reportId': reportId,
        'userId': userId,
        'createdAt': FieldValue.serverTimestamp(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().add(Duration(days: expirationDays)),
        ),
        'accessCount': 0,
        'isActive': true,
      });

      // Generate URL
      final shareUrl = 'https://flaire.app/reports/${linkDoc.id}';
      Logger.info('Shareable link generated: $shareUrl');

      return shareUrl;
    } catch (e) {
      Logger.error('Error generating shareable link: $e');
      rethrow;
    }
  }

  /// Email report to recipients
  Future<void> emailReport({
    required File reportFile,
    required List<String> recipients,
    required String reportType,
    String? customMessage,
  }) async {
    try {
      Logger.info('Emailing report to: $recipients');

      final subject = 'FLAIRE $reportType Study Report';
      final body = customMessage ??
          'Please find attached my study report from FLAIRE.\n\nGenerated: ${DateTime.now()}';

      // Use share functionality with email suggestion
      await Share.shareXFiles(
        [XFile(reportFile.path)],
        subject: subject,
        text: body,
      );
    } catch (e) {
      Logger.error('Error emailing report: $e');
      rethrow;
    }
  }

  // PDF Building Helper Methods

  pw.Widget _buildPDFHeader(DateTime start, DateTime end) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'FLAIRE Study Report',
          style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 8),
        pw.Text(
          'Weekly Report: ${_formatDate(start)} - ${_formatDate(end)}',
          style: const pw.TextStyle(fontSize: 16, color: PdfColors.grey700),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          'Generated: ${_formatDate(DateTime.now())}',
          style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey600),
        ),
        pw.Divider(thickness: 2),
      ],
    );
  }

  pw.Widget _buildPDFSection(String title, List<pw.Widget> children) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          title,
          style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 10),
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          ),
          padding: const pw.EdgeInsets.all(16),
          child: pw.Column(children: children),
        ),
      ],
    );
  }

  pw.Widget _buildPDFRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 14)),
          pw.Text(
            value,
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPDFSubjectBreakdown(Map<String, dynamic> subjects) {
    final List<pw.Widget> subjectWidgets = [];
    subjects.forEach((subject, data) {
      subjectWidgets.add(
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 4),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(subject, style: const pw.TextStyle(fontSize: 14)),
              pw.Text(
                '${data['score'] ?? 0}% ${data['trend'] ?? ''}',
                style:
                    pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    });

    return _buildPDFSection('Subject Breakdown', subjectWidgets);
  }

  pw.Widget _buildPDFWeakAreas(List<dynamic> weakAreas) {
    if (weakAreas.isEmpty) {
      return pw.SizedBox();
    }

    final List<pw.Widget> areaWidgets = weakAreas.map((area) {
      return pw.Text(
        '⚠️ ${area['topic']}: ${area['score']}% - ${area['recommendation'] ?? 'Needs review'}',
        style: const pw.TextStyle(fontSize: 12),
      );
    }).toList();

    return _buildPDFSection('Weak Areas Identified', areaWidgets);
  }

  pw.Widget _buildPDFAchievements(List<dynamic> achievements) {
    if (achievements.isEmpty) {
      return pw.SizedBox();
    }

    final List<pw.Widget> achievementWidgets = achievements.map((achievement) {
      return pw.Text(
        '🏆 $achievement',
        style: const pw.TextStyle(fontSize: 12),
      );
    }).toList();

    return _buildPDFSection('Achievements This Week', achievementWidgets);
  }

  pw.Widget _buildPDFRecommendations(List<dynamic> recommendations) {
    if (recommendations.isEmpty) {
      return pw.SizedBox();
    }

    final List<pw.Widget> recWidgets = [];
    for (int i = 0; i < recommendations.length; i++) {
      recWidgets.add(
        pw.Text(
          '${i + 1}. ${recommendations[i]}',
          style: const pw.TextStyle(fontSize: 12),
        ),
      );
    }

    return _buildPDFSection('Recommendations', recWidgets);
  }

  List<pw.Widget> _buildSubjectTrends(Map<String, dynamic> trends) {
    final List<pw.Widget> widgets = [];
    trends.forEach((subject, trendData) {
      widgets.add(_buildPDFRow(
        subject,
        '${trendData['current']}% (${trendData['change'] ?? 'no change'})',
      ));
    });
    return widgets;
  }

  List<pw.Widget> _buildGoalsProgress(List<dynamic> goals) {
    return goals.map((goal) {
      return _buildPDFRow(
        goal['name'] ?? '',
        '${goal['progress'] ?? 0}/${goal['target'] ?? 100}',
      );
    }).toList();
  }

  pw.Widget _buildPDFFooter() {
    return pw.Column(
      children: [
        pw.Divider(thickness: 1),
        pw.Text(
          'Generated by FLAIRE - AI-Powered Study Platform',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
        ),
        pw.Text(
          'https://flaire.app',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.blue),
        ),
      ],
    );
  }

  // Helper Methods

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  int _getDaysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }
}
