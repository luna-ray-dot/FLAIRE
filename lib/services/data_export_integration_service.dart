import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:csv/csv.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../utils/logger.dart';
import 'advanced_reports_generation_service.dart';

/// Data export integration service
/// Handles exporting study data in multiple formats (PDF, CSV, JSON)
class DataExportIntegrationService {
  factory DataExportIntegrationService() => _instance;
  DataExportIntegrationService._internal();
  static final DataExportIntegrationService _instance =
      DataExportIntegrationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AdvancedReportsGenerationService _reportsService =
      AdvancedReportsGenerationService();

  bool _isInitialized = false;

  /// Initialize service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await _reportsService.initialize();

      _isInitialized = true;
      Logger.info('Data export integration service initialized');
    } catch (e) {
      Logger.error('Error initializing data export service: $e');
      rethrow;
    }
  }

  /// Export report as JSON
  Future<File> exportReportAsJSON({
    required GeneratedReport report,
  }) async {
    try {
      Logger.info('Exporting report as JSON: ${report.id}');

      // Convert report to JSON
      final jsonData = jsonEncode({
        'report': report.toMap(),
        'exportedAt': DateTime.now().toIso8601String(),
        'format': 'JSON',
        'version': '1.0',
      });

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/report_${report.id}_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File(filePath);
      await file.writeAsString(jsonData);

      Logger.info('Report exported as JSON: $filePath');
      return file;
    } catch (e) {
      Logger.error('Error exporting report as JSON: $e');
      rethrow;
    }
  }

  /// Export report as CSV
  Future<File> exportReportAsCSV({
    required GeneratedReport report,
  }) async {
    try {
      Logger.info('Exporting report as CSV: ${report.id}');

      // Convert report data to CSV format
      final csvData = _convertReportToCSV(report);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/report_${report.id}_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(filePath);
      await file.writeAsString(csvData);

      Logger.info('Report exported as CSV: $filePath');
      return file;
    } catch (e) {
      Logger.error('Error exporting report as CSV: $e');
      rethrow;
    }
  }

  /// Export report as PDF
  Future<File> exportReportAsPDF({
    required GeneratedReport report,
  }) async {
    try {
      Logger.info('Exporting report as PDF: ${report.id}');

      // Create PDF document
      final pdf = pw.Document();

      // Add cover page
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Title
                pw.Header(
                  level: 0,
                  child: pw.Text(
                    report.templateName,
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 20),

                // Report metadata
                pw.Text('Report ID: ${report.id}'),
                pw.Text('Template: ${report.templateId}'),
                pw.Text('Generated: ${_formatDate(report.generatedAt)}'),
                pw.Text(
                    'Period: ${_formatDate(report.startDate)} - ${_formatDate(report.endDate)}'),
                if (report.subject != null)
                  pw.Text('Subject: ${report.subject}'),
                pw.SizedBox(height: 30),

                // Sections list
                pw.Text(
                  'Report Sections',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Divider(),
                pw.SizedBox(height: 10),

                // Add each section from sections list
                ...report.sections.map((section) {
                  final sectionData = report.data[section];
                  return pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        _formatSectionTitle(section),
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(
                        _formatSectionContent(sectionData),
                        style: pw.TextStyle(fontSize: 11),
                      ),
                      pw.SizedBox(height: 15),
                    ],
                  );
                }),
              ],
            );
          },
        ),
      );

      // Save PDF to file
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/report_${report.id}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File(filePath);
      await file.writeAsBytes(await pdf.save());

      Logger.info('Report exported as PDF: $filePath');
      return file;
    } catch (e) {
      Logger.error('Error exporting report as PDF: $e');
      rethrow;
    }
  }

  /// Export study sessions as CSV
  Future<File> exportStudySessionsAsCSV({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      Logger.info('Exporting study sessions as CSV');

      // Fetch study sessions
      final sessions = await _firestore
          .collection('study_sessions')
          .where('userId', isEqualTo: userId)
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .get();

      // Convert to CSV
      final rows = <List<dynamic>>[
        // Header row
        [
          'Date',
          'Subject',
          'Duration (minutes)',
          'Performance',
          'Topics Covered'
        ],
      ];

      for (final doc in sessions.docs) {
        final data = doc.data();
        rows.add([
          (data['startTime'] as Timestamp).toDate().toString(),
          data['subject'] ?? 'N/A',
          data['durationMinutes'] ?? 0,
          '${((data['performanceScore'] as num? ?? 0) * 100).toStringAsFixed(1)}%',
          (data['topics'] as List?)?.join(', ') ?? 'N/A',
        ]);
      }

      final csvData = const ListToCsvConverter().convert(rows);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/study_sessions_${DateTime.now().millisecondsSinceEpoch}.csv';
      final file = File(filePath);
      await file.writeAsString(csvData);

      Logger.info('Study sessions exported as CSV: $filePath');
      return file;
    } catch (e) {
      Logger.error('Error exporting study sessions as CSV: $e');
      rethrow;
    }
  }

  /// Export performance metrics as JSON
  Future<File> exportPerformanceMetricsAsJSON({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      Logger.info('Exporting performance metrics as JSON');

      // Collect performance data
      final data = {
        'userId': userId,
        'dateRange': {
          'start': startDate.toIso8601String(),
          'end': endDate.toIso8601String(),
        },
        'sessions': await _getSessionsData(userId, startDate, endDate),
        'battles': await _getBattlesData(userId, startDate, endDate),
        'flashcards': await _getFlashcardsData(userId, startDate, endDate),
        'achievements': await _getAchievementsData(userId, startDate, endDate),
        'exportedAt': DateTime.now().toIso8601String(),
      };

      final jsonData = jsonEncode(data);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/performance_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File(filePath);
      await file.writeAsString(jsonData);

      Logger.info('Performance metrics exported as JSON: $filePath');
      return file;
    } catch (e) {
      Logger.error('Error exporting performance metrics as JSON: $e');
      rethrow;
    }
  }

  /// Export all user data (comprehensive export)
  Future<File> exportAllUserData({
    required String userId,
  }) async {
    try {
      Logger.info('Exporting all user data for: $userId');

      final data = {
        'userId': userId,
        'exportedAt': DateTime.now().toIso8601String(),
        'profile': await _getUserProfile(userId),
        'studySessions': await _getAllStudySessions(userId),
        'battles': await _getAllBattles(userId),
        'flashcards': await _getAllFlashcards(userId),
        'achievements': await _getAllAchievements(userId),
        'studyPlans': await _getAllStudyPlans(userId),
        'reports': await _getAllReports(userId),
      };

      final jsonData = jsonEncode(data);

      // Save to file
      final directory = await getApplicationDocumentsDirectory();
      final filePath =
          '${directory.path}/all_data_${userId}_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File(filePath);
      await file.writeAsString(jsonData);

      Logger.info('All user data exported: $filePath');
      return file;
    } catch (e) {
      Logger.error('Error exporting all user data: $e');
      rethrow;
    }
  }

  /// Share exported file
  Future<void> shareExportedFile(File file, String title) async {
    try {
      Logger.info('Sharing file: ${file.path}');

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: title,
        text: 'Exported from FLAIRE Study Platform',
      );

      Logger.info('File shared successfully');
    } catch (e) {
      Logger.error('Error sharing file: $e');
      rethrow;
    }
  }

  /// Convert report to CSV format
  String _convertReportToCSV(GeneratedReport report) {
    final rows = <List<dynamic>>[
      // Header
      ['Report: ${report.templateName}'],
      ['Generated: ${report.generatedAt}'],
      ['Period: ${report.startDate} to ${report.endDate}'],
      [],
      ['Section', 'Key', 'Value'],
    ];

    // Add data rows
    report.data.forEach((section, sectionData) {
      if (sectionData is Map) {
        sectionData.forEach((key, value) {
          rows.add([section, key, value.toString()]);
        });
      } else {
        rows.add([section, 'data', sectionData.toString()]);
      }
    });

    return const ListToCsvConverter().convert(rows);
  }

  /// Get sessions data
  Future<List<Map<String, dynamic>>> _getSessionsData(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final sessions = await _firestore
        .collection('study_sessions')
        .where('userId', isEqualTo: userId)
        .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    return sessions.docs.map((doc) => doc.data()).toList();
  }

  /// Get battles data
  Future<List<Map<String, dynamic>>> _getBattlesData(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final battles = await _firestore
        .collection('battles')
        .where('participants', arrayContains: userId)
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    return battles.docs.map((doc) => doc.data()).toList();
  }

  /// Get flashcards data
  Future<List<Map<String, dynamic>>> _getFlashcardsData(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final flashcards = await _firestore
        .collection('flashcard_reviews')
        .where('userId', isEqualTo: userId)
        .where('reviewedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('reviewedAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    return flashcards.docs.map((doc) => doc.data()).toList();
  }

  /// Get achievements data
  Future<List<Map<String, dynamic>>> _getAchievementsData(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    final achievements = await _firestore
        .collection('achievements')
        .where('userId', isEqualTo: userId)
        .where('earnedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('earnedAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
        .get();

    return achievements.docs.map((doc) => doc.data()).toList();
  }

  /// Get user profile
  Future<Map<String, dynamic>> _getUserProfile(String userId) async {
    final doc = await _firestore.collection('users').doc(userId).get();
    return doc.data() ?? {};
  }

  /// Get all study sessions
  Future<List<Map<String, dynamic>>> _getAllStudySessions(String userId) async {
    final sessions = await _firestore
        .collection('study_sessions')
        .where('userId', isEqualTo: userId)
        .get();

    return sessions.docs.map((doc) => doc.data()).toList();
  }

  /// Get all battles
  Future<List<Map<String, dynamic>>> _getAllBattles(String userId) async {
    final battles = await _firestore
        .collection('battles')
        .where('participants', arrayContains: userId)
        .get();

    return battles.docs.map((doc) => doc.data()).toList();
  }

  /// Get all flashcards
  Future<List<Map<String, dynamic>>> _getAllFlashcards(String userId) async {
    final flashcards = await _firestore
        .collection('flashcard_reviews')
        .where('userId', isEqualTo: userId)
        .get();

    return flashcards.docs.map((doc) => doc.data()).toList();
  }

  /// Get all achievements
  Future<List<Map<String, dynamic>>> _getAllAchievements(String userId) async {
    final achievements = await _firestore
        .collection('achievements')
        .where('userId', isEqualTo: userId)
        .get();

    return achievements.docs.map((doc) => doc.data()).toList();
  }

  /// Get all study plans
  Future<List<Map<String, dynamic>>> _getAllStudyPlans(String userId) async {
    final plans = await _firestore
        .collection('study_plans')
        .where('userId', isEqualTo: userId)
        .get();

    return plans.docs.map((doc) => doc.data()).toList();
  }

  /// Get all reports
  Future<List<Map<String, dynamic>>> _getAllReports(String userId) async {
    final reports = await _firestore
        .collection('users')
        .doc(userId)
        .collection('generated_reports')
        .get();

    return reports.docs.map((doc) => doc.data()).toList();
  }

  /// Get export history
  Future<List<Map<String, dynamic>>> getExportHistory(String userId) async {
    try {
      final exports = await _firestore
          .collection('users')
          .doc(userId)
          .collection('exports')
          .orderBy('exportedAt', descending: true)
          .limit(50)
          .get();

      return exports.docs.map((doc) => doc.data()).toList();
    } catch (e) {
      Logger.error('Error getting export history: $e');
      return [];
    }
  }

  /// Log export activity
  Future<void> logExport({
    required String userId,
    required String exportType,
    required String format,
    required int fileSize,
  }) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('exports')
          .add({
        'userId': userId,
        'exportType': exportType,
        'format': format,
        'fileSize': fileSize,
        'exportedAt': FieldValue.serverTimestamp(),
      });

      Logger.info('Export logged: $exportType ($format)');
    } catch (e) {
      Logger.error('Error logging export: $e');
    }
  }

  /// Format date for PDF
  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Format section title for PDF
  String _formatSectionTitle(String key) {
    return key
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  /// Format section content for PDF
  String _formatSectionContent(dynamic content) {
    if (content is String) {
      return content;
    } else if (content is List) {
      return content.join('\n• ');
    } else if (content is Map) {
      return content.entries.map((e) => '${e.key}: ${e.value}').join('\n');
    }
    return content.toString();
  }
}
