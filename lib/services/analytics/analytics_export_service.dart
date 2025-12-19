import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import '../../models/analytics/marketplace_analytics_models.dart';
import '../../models/analytics/analytics_models.dart';
import 'marketplace_analytics_service.dart';

/// Analytics Export Service
/// Handles exporting analytics data to various formats (PDF, CSV, Email)
/// Supports chart visualization in exports and scheduled reports
class AnalyticsExportService {
  final MarketplaceAnalyticsService _analyticsService;

  AnalyticsExportService(this._analyticsService);

  // ============================================================================
  // PDF EXPORT
  // ============================================================================

  /// Generate comprehensive analytics PDF report
  Future<Uint8List> generatePDFReport({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
    bool includeCharts = true,
  }) async {
    final pdf = pw.Document();
    final dateRange = AnalyticsDateRange(start: startDate, end: endDate);
    final revenue = await _analyticsService.getCreatorRevenueAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );
    final engagement = await _analyticsService.getCreatorEngagementAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );
    final dateFormat = DateFormat('MMM dd, yyyy');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (context) => [
          // Header
          pw.Container(
            decoration: pw.BoxDecoration(
              border: pw.Border(
                  bottom: pw.BorderSide(width: 2, color: PdfColors.blue)),
            ),
            padding: const pw.EdgeInsets.only(bottom: 20),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Creator Analytics Report',
                  style: pw.TextStyle(
                      fontSize: 28,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}',
                  style: pw.TextStyle(fontSize: 14, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 30),

          // Revenue Summary
          pw.Text(
            'Revenue Overview',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 15),
          _buildMetricsGrid([
            {
              'label': 'Total Revenue',
              'value': '\$${revenue.totalRevenue.toStringAsFixed(2)}'
            },
            {
              'label': 'Course Revenue',
              'value': '\$${revenue.courseRevenue.toStringAsFixed(2)}'
            },
            {
              'label': 'Bundle Revenue',
              'value': '\$${revenue.bundleRevenue.toStringAsFixed(2)}'
            },
            {
              'label': 'Tips Revenue',
              'value': '\$${revenue.tipRevenue.toStringAsFixed(2)}'
            },
          ]),
          pw.SizedBox(height: 30),

          // Engagement Summary
          pw.Text(
            'Engagement Metrics',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 15),
          _buildMetricsGrid([
            {'label': 'Total Students', 'value': '${engagement.totalStudents}'},
            {
              'label': 'Active Students',
              'value': '${engagement.activeStudents}'
            },
            {
              'label': 'Avg Rating',
              'value': engagement.averageRating.toStringAsFixed(1)
            },
            {
              'label': 'Completion Rate',
              'value': '${engagement.averageCompletionRate.toStringAsFixed(1)}%'
            },
          ]),
          pw.SizedBox(height: 30),

          // Top Products
          pw.Text(
            'Top Performing Courses',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 15),
          _buildTopProductsTable(revenue.topCourses),
          pw.SizedBox(height: 30),

          // Performance Breakdown
          pw.Text(
            'Performance Breakdown',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 15),
          _buildPerformanceTable(engagement),

          // Footer
          pw.SizedBox(height: 40),
          pw.Divider(),
          pw.SizedBox(height: 10),
          pw.Text(
            'Generated on ${DateFormat('MMM dd, yyyy HH:mm').format(DateTime.now())}',
            style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
          pw.Text(
            'FLAIREmm Analytics System',
            style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildMetricsGrid(List<Map<String, String>> metrics) {
    return pw.GridView(
      crossAxisCount: 2,
      childAspectRatio: 3,
      crossAxisSpacing: 20,
      mainAxisSpacing: 15,
      children: metrics.map((metric) {
        return pw.Container(
          padding: const pw.EdgeInsets.all(15),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue50,
            borderRadius: pw.BorderRadius.circular(8),
            border: pw.Border.all(color: PdfColors.blue200),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              pw.Text(
                metric['label']!,
                style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                metric['value']!,
                style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  pw.Widget _buildTopProductsTable(List<TopPerformer> products) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.blue50),
          children: [
            _tableHeader('Rank'),
            _tableHeader('Product'),
            _tableHeader('Revenue'),
            _tableHeader('Sales'),
          ],
        ),
        ...products.take(10).map((product) => pw.TableRow(
              children: [
                _tableCell(product.rank.toString()),
                _tableCell(product.title),
                _tableCell('\$${product.value.toStringAsFixed(2)}'),
                _tableCell(product.metric),
              ],
            )),
      ],
    );
  }

  pw.Widget _buildPerformanceTable(CreatorEngagementAnalytics engagement) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.blue50),
          children: [
            _tableHeader('Metric'),
            _tableHeader('Value'),
          ],
        ),
        _metricRow('Total Students', '${engagement.totalStudents}'),
        _metricRow('Active Students', '${engagement.activeStudents}'),
        _metricRow('Completion Rate',
            '${engagement.averageCompletionRate.toStringAsFixed(1)}%'),
        _metricRow('Student Retention',
            '${engagement.studentRetentionRate.toStringAsFixed(1)}%'),
        _metricRow('Total Reviews', '${engagement.totalReviews}'),
        _metricRow('Average Rating',
            '${engagement.averageRating.toStringAsFixed(1)} / 5.0'),
      ],
    );
  }

  pw.Widget _tableHeader(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12),
      ),
    );
  }

  pw.Widget _tableCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(8),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 10)),
    );
  }

  pw.TableRow _metricRow(String label, String value) {
    return pw.TableRow(
      children: [
        _tableCell(label),
        _tableCell(value),
      ],
    );
  }

  /// Preview PDF before sharing/printing
  Future<void> previewPDF(BuildContext context, Uint8List pdfData) async {
    await Printing.layoutPdf(
      onLayout: (format) async => pdfData,
      name:
          'analytics_report_${DateFormat('yyyy_MM_dd').format(DateTime.now())}.pdf',
    );
  }

  /// Print PDF report
  Future<void> printPDF(Uint8List pdfData) async {
    await Printing.layoutPdf(
      onLayout: (format) async => pdfData,
    );
  }

  // ============================================================================
  // CSV EXPORT
  // ============================================================================

  /// Export revenue data to CSV
  Future<String> exportRevenueToCSV({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final dateRange = AnalyticsDateRange(start: startDate, end: endDate);
    final revenue = await _analyticsService.getCreatorRevenueAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );
    final dateFormat = DateFormat('yyyy-MM-dd');

    List<List<dynamic>> rows = [
      ['Creator Analytics Report - Revenue'],
      [
        'Period',
        '${dateFormat.format(startDate)} to ${dateFormat.format(endDate)}'
      ],
      [],
      ['Summary'],
      ['Total Revenue', revenue.totalRevenue],
      ['Course Revenue', revenue.courseRevenue],
      ['Bundle Revenue', revenue.bundleRevenue],
      ['Tip Revenue', revenue.tipRevenue],
      [],
      ['Top Courses'],
      ['Rank', 'Course', 'Revenue', 'Sales'],
      ...revenue.topCourses.map((p) => [p.rank, p.title, p.value, p.metric]),
    ];

    return const ListToCsvConverter().convert(rows);
  }

  /// Export engagement data to CSV
  Future<String> exportEngagementToCSV({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final dateRange = AnalyticsDateRange(start: startDate, end: endDate);
    final engagement = await _analyticsService.getCreatorEngagementAnalytics(
      creatorId: userId,
      dateRange: dateRange,
    );
    final dateFormat = DateFormat('yyyy-MM-dd');

    List<List<dynamic>> rows = [
      ['Creator Analytics Report - Engagement'],
      [
        'Period',
        '${dateFormat.format(startDate)} to ${dateFormat.format(endDate)}'
      ],
      [],
      ['Metric', 'Value'],
      ['Total Students', engagement.totalStudents],
      ['Active Students', engagement.activeStudents],
      ['New Students', engagement.newStudents],
      ['Total Course Views', engagement.totalCourseViews],
      [
        'Completion Rate',
        '${engagement.averageCompletionRate.toStringAsFixed(1)}%'
      ],
      [
        'Student Retention',
        '${engagement.studentRetentionRate.toStringAsFixed(1)}%'
      ],
      ['Total Reviews', engagement.totalReviews],
      ['Average Rating', engagement.averageRating.toStringAsFixed(1)],
    ];

    return const ListToCsvConverter().convert(rows);
  }

  /// Save CSV to file
  Future<File> saveCSVToFile(String csvContent, String fileName) async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/$fileName.csv');
    await file.writeAsString(csvContent);
    return file;
  }

  // ============================================================================
  // SHARING
  // ============================================================================

  /// Share PDF report
  Future<void> sharePDFReport(Uint8List pdfData, String fileName) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName.pdf');
    await file.writeAsBytes(pdfData);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Analytics Report',
      text: 'Check out my creator analytics report!',
    );
  }

  /// Share CSV report
  Future<void> shareCSVReport(String csvContent, String fileName) async {
    final file = await saveCSVToFile(csvContent, fileName);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'Analytics Data Export',
      text: 'Analytics data export in CSV format',
    );
  }

  /// Share both PDF and CSV
  Future<void> shareCompleteReport({
    required BuildContext context,
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final dateStr = DateFormat('yyyy_MM_dd').format(DateTime.now());

    // Generate both formats
    final pdfData = await generatePDFReport(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
      includeCharts: true,
    );

    final revenueCsv = await exportRevenueToCSV(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
    );

    final engagementCsv = await exportEngagementToCSV(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
    );

    // Save to temporary directory
    final directory = await getTemporaryDirectory();
    final pdfFile = File('${directory.path}/analytics_report_$dateStr.pdf');
    final revenueFile = File('${directory.path}/revenue_data_$dateStr.csv');
    final engagementFile =
        File('${directory.path}/engagement_data_$dateStr.csv');

    await pdfFile.writeAsBytes(pdfData);
    await revenueFile.writeAsString(revenueCsv);
    await engagementFile.writeAsString(engagementCsv);

    // Share all files
    await Share.shareXFiles(
      [
        XFile(pdfFile.path),
        XFile(revenueFile.path),
        XFile(engagementFile.path),
      ],
      subject: 'Complete Analytics Report Package',
      text: 'My creator analytics report with detailed data exports',
    );
  }

  // ============================================================================
  // EMAIL DELIVERY
  // ============================================================================

  /// Generate email-ready HTML report summary
  String generateEmailHTMLSummary({
    required CreatorRevenueAnalytics revenue,
    required CreatorEngagementAnalytics engagement,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final dateFormat = DateFormat('MMM dd, yyyy');

    return '''
<!DOCTYPE html>
<html>
<head>
  <style>
    body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }
    .container { max-width: 600px; margin: 0 auto; padding: 20px; }
    .header { background: #2196F3; color: white; padding: 20px; text-align: center; }
    .metric-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 15px; margin: 20px 0; }
    .metric-card { background: #f5f5f5; padding: 15px; border-radius: 8px; }
    .metric-label { font-size: 12px; color: #666; }
    .metric-value { font-size: 24px; font-weight: bold; color: #2196F3; }
    .section { margin: 30px 0; }
    .footer { margin-top: 40px; padding-top: 20px; border-top: 1px solid #ddd; font-size: 12px; color: #666; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1>📊 Creator Analytics Report</h1>
      <p>${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}</p>
    </div>

    <div class="section">
      <h2>💰 Revenue Overview</h2>
      <div class="metric-grid">
        <div class="metric-card">
          <div class="metric-label">Total Revenue</div>
          <div class="metric-value">\$${revenue.totalRevenue.toStringAsFixed(2)}</div>
        </div>
        <div class="metric-card">
          <div class="metric-label">Course Revenue</div>
          <div class="metric-value">\$${revenue.courseRevenue.toStringAsFixed(2)}</div>
        </div>
        <div class="metric-card">
          <div class="metric-label">Bundle Revenue</div>
          <div class="metric-value">\$${revenue.bundleRevenue.toStringAsFixed(2)}</div>
        </div>
        <div class="metric-card">
          <div class="metric-label">Tips Revenue</div>
          <div class="metric-value">\$${revenue.tipRevenue.toStringAsFixed(2)}</div>
        </div>
      </div>
    </div>

    <div class="section">
      <h2>👥 Engagement Metrics</h2>
      <div class="metric-grid">
        <div class="metric-card">
          <div class="metric-label">Total Students</div>
          <div class="metric-value">${engagement.totalStudents}</div>
        </div>
        <div class="metric-card">
          <div class="metric-label">Active Students</div>
          <div class="metric-value">${engagement.activeStudents}</div>
        </div>
        <div class="metric-card">
          <div class="metric-label">Average Rating</div>
          <div class="metric-value">${engagement.averageRating.toStringAsFixed(1)} ⭐</div>
        </div>
        <div class="metric-card">
          <div class="metric-label">Completion Rate</div>
          <div class="metric-value">${engagement.averageCompletionRate.toStringAsFixed(1)}%</div>
        </div>
      </div>
    </div>

    <div class="footer">
      <p>Generated on ${DateFormat('MMM dd, yyyy HH:mm').format(DateTime.now())}</p>
      <p>FLAIREmm Analytics System</p>
    </div>
  </div>
</body>
</html>
''';
  }

  /// Prepare email with report attached
  Future<void> prepareEmailWithReport({
    required BuildContext context,
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
    required String recipientEmail,
  }) async {
    final dateStr = DateFormat('yyyy_MM_dd').format(DateTime.now());
    final pdfData = await generatePDFReport(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
    );

    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/analytics_report_$dateStr.pdf');
    await file.writeAsBytes(pdfData);

    // Use share with email suggestion
    await Share.shareXFiles(
      [XFile(file.path)],
      subject:
          'Your Analytics Report - ${DateFormat('MMM dd, yyyy').format(DateTime.now())}',
      text: 'Please find attached your creator analytics report.',
    );
  }
}
