import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import '../../models/analytics/performance_report.dart';
import '../../models/analytics/learning_analytics.dart';
import '../analytics/ai_analytics_service.dart';
import '../ai/claude_service.dart';
import '../../utils/logger.dart';

/// Service for generating comprehensive PDF performance reports
/// Integrates with AI analytics and Claude AI for insights
class ReportGenerationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AIAnalyticsService _analyticsService;
  final ClaudeService _claudeService;

  ReportGenerationService({
    AIAnalyticsService? analyticsService,
    ClaudeService? claudeService,
  })  : _analyticsService = analyticsService ??
            AIAnalyticsService(claudeService: ClaudeService()),
        _claudeService = claudeService ?? ClaudeService();

  /// Generate a comprehensive performance report
  Future<PerformanceReport> generateReport(
      ReportGenerationRequest request) async {
    try {
      Logger.info(
          'Generating ${request.reportType} report for user ${request.userId}');

      // Create report document with 'generating' status
      final reportRef = _firestore.collection('reports').doc();
      final reportId = reportRef.id;

      // Fetch analytics data
      final analytics =
          await _analyticsService.analyzeStudentPerformance(request.userId);

      // Filter data by period
      final filteredExamScores = _filterExamScoresByPeriod(
        analytics.examScores,
        request.periodStart,
        request.periodEnd,
      );

      // Calculate subject breakdown
      final subjectBreakdown = await _calculateSubjectBreakdown(
        filteredExamScores,
        request.userId,
      );

      // Generate AI summary if requested
      String? aiSummary;
      if (request.generateAISummary) {
        aiSummary = await _generateAISummary(
          analytics,
          subjectBreakdown,
          request.reportType,
        );
      }

      // Extract insights
      final strengths = await _identifyStrengths(subjectBreakdown, analytics);
      final weaknesses = await _identifyWeaknesses(subjectBreakdown, analytics);
      final recommendations = await _generateRecommendations(
        strengths,
        weaknesses,
        analytics,
      );

      // Prepare chart data
      final performanceTrend = _preparePerformanceTrendData(filteredExamScores);
      final topicMastery = analytics.topicMastery;
      final studyTimeDistribution = await _calculateStudyTimeDistribution(
        request.userId,
        request.periodStart,
        request.periodEnd,
      );

      // Calculate overall metrics
      final overallScore = _calculateOverallScore(filteredExamScores);
      final performanceGrade = _calculateGrade(overallScore);
      final trend = _calculateTrend(filteredExamScores);

      // Create report object
      final report = PerformanceReport(
        id: reportId,
        userId: request.userId,
        reportType: request.reportType,
        generatedAt: DateTime.now(),
        periodStart: request.periodStart,
        periodEnd: request.periodEnd,
        subject: request.subject,
        title: _generateReportTitle(request),
        description: _generateReportDescription(request),
        status: 'generating',
        overallScore: overallScore,
        performanceGrade: performanceGrade,
        trend: trend,
        totalExams: filteredExamScores.length,
        studyHours: analytics.studyHours,
        studySessions: analytics.sessionCount,
        subjectBreakdown: subjectBreakdown,
        strengths: strengths,
        weaknesses: weaknesses,
        recommendations: recommendations,
        aiSummary: aiSummary,
        performanceTrend: performanceTrend,
        topicMastery: topicMastery,
        studyTimeDistribution: studyTimeDistribution,
      );

      // Save report to Firestore
      await reportRef.set(report.toFirestore());

      // Generate PDF
      final pdfFile = await _generatePDF(report);
      final fileSize = await pdfFile.length();

      // Update report with PDF info
      final updatedReport = report.copyWith(
        status: 'ready',
        localPath: pdfFile.path,
        fileSizeBytes: fileSize,
      );

      await reportRef.update({
        'status': 'ready',
        'localPath': pdfFile.path,
        'fileSizeBytes': fileSize,
      });

      Logger.info('Report generated successfully: ${report.id}');
      return updatedReport;
    } catch (e) {
      Logger.error('Error generating report: ${e.toString()}');
      rethrow;
    }
  }

  /// Generate PDF document from report
  Future<File> _generatePDF(PerformanceReport report) async {
    final pdf = pw.Document();

    // Add cover page
    pdf.addPage(_buildCoverPage(report));

    // Add executive summary
    pdf.addPage(_buildExecutiveSummary(report));

    // Add performance overview
    pdf.addPage(_buildPerformanceOverview(report));

    // Add subject breakdown
    if (report.subjectBreakdown.isNotEmpty) {
      pdf.addPage(_buildSubjectBreakdown(report));
    }

    // Add strengths and weaknesses
    pdf.addPage(_buildStrengthsWeaknesses(report));

    // Add recommendations
    if (report.recommendations.isNotEmpty) {
      pdf.addPage(_buildRecommendations(report));
    }

    // Add charts
    pdf.addPage(_buildChartsPage(report));

    // Save to file
    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/report_${report.id}.pdf';
    final file = File(filePath);
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  /// Build PDF cover page
  pw.Page _buildCoverPage(PerformanceReport report) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Container(
          decoration: pw.BoxDecoration(
            gradient: pw.LinearGradient(
              colors: [PdfColors.blue800, PdfColors.blue400],
              begin: pw.Alignment.topLeft,
              end: pw.Alignment.bottomRight,
            ),
          ),
          child: pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  'FLAIRE',
                  style: pw.TextStyle(
                    fontSize: 48,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Text(
                  report.title,
                  style: pw.TextStyle(
                    fontSize: 32,
                    color: PdfColors.white,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                pw.SizedBox(height: 40),
                pw.Container(
                  padding: const pw.EdgeInsets.all(20),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(10)),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'Performance Grade',
                        style: pw.TextStyle(
                          fontSize: 16,
                          color: PdfColors.grey800,
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Text(
                        report.performanceGrade,
                        style: pw.TextStyle(
                          fontSize: 64,
                          fontWeight: pw.FontWeight.bold,
                          color: _getGradeColor(report.performanceGrade),
                        ),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Text(
                        '${report.overallScore.toStringAsFixed(1)}%',
                        style: pw.TextStyle(
                          fontSize: 24,
                          color: PdfColors.grey800,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 40),
                pw.Text(
                  report.periodDescription,
                  style: pw.TextStyle(
                    fontSize: 16,
                    color: PdfColors.white,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Text(
                  'Generated: ${_formatDate(report.generatedAt)}',
                  style: pw.TextStyle(
                    fontSize: 12,
                    color: PdfColors.grey200,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Build executive summary page
  pw.Page _buildExecutiveSummary(PerformanceReport report) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildPageHeader('Executive Summary'),
            pw.SizedBox(height: 20),
            if (report.aiSummary != null) ...[
              pw.Container(
                padding: const pw.EdgeInsets.all(15),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(8)),
                  border: pw.Border.all(color: PdfColors.blue200),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      children: [
                        pw.Text(
                          '✨ AI Insights',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue800,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      report.aiSummary!,
                      style: const pw.TextStyle(
                        fontSize: 12,
                        lineSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
            ],
            pw.Text(
              'Key Metrics',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 15),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricCard('Overall Score',
                    '${report.overallScore.toStringAsFixed(1)}%'),
                _buildMetricCard('Grade', report.performanceGrade),
                _buildMetricCard('Trend', report.trendIcon),
              ],
            ),
            pw.SizedBox(height: 15),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                _buildMetricCard('Total Exams', '${report.totalExams}'),
                _buildMetricCard(
                    'Study Hours', '${report.studyHours.toStringAsFixed(1)}'),
                _buildMetricCard('Sessions', '${report.studySessions}'),
              ],
            ),
          ],
        );
      },
    );
  }

  /// Build performance overview page
  pw.Page _buildPerformanceOverview(PerformanceReport report) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildPageHeader('Performance Overview'),
            pw.SizedBox(height: 20),
            pw.Text(
              'Performance Trend',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 15),
            pw.Container(
              height: 200,
              child: _buildPerformanceChart(report.performanceTrend),
            ),
            pw.SizedBox(height: 30),
            pw.Text(
              'Subject Performance',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 15),
            _buildSubjectPerformanceTable(report),
          ],
        );
      },
    );
  }

  /// Build subject breakdown page
  pw.Page _buildSubjectBreakdown(PerformanceReport report) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildPageHeader('Subject Breakdown'),
            pw.SizedBox(height: 20),
            ...report.subjectBreakdown.entries.map((entry) {
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 20),
                padding: const pw.EdgeInsets.all(15),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey300),
                  borderRadius:
                      const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          entry.key,
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey200,
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(4)),
                          ),
                          child: pw.Text(
                            entry.value.grade,
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: _getGradeColor(entry.value.grade),
                            ),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 10),
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                            'Average: ${entry.value.averageScore.toStringAsFixed(1)}%'),
                        pw.Text(
                            'Mastery: ${entry.value.mastery.toStringAsFixed(0)}%'),
                        pw.Text('Exams: ${entry.value.examCount}'),
                      ],
                    ),
                    if (entry.value.strengths.isNotEmpty) ...[
                      pw.SizedBox(height: 10),
                      pw.Text(
                        'Strengths:',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.green700,
                        ),
                      ),
                      ...entry.value.strengths.map((s) => pw.Padding(
                            padding: const pw.EdgeInsets.only(left: 15, top: 3),
                            child: pw.Text('• $s',
                                style: const pw.TextStyle(fontSize: 9)),
                          )),
                    ],
                    if (entry.value.weaknesses.isNotEmpty) ...[
                      pw.SizedBox(height: 10),
                      pw.Text(
                        'Areas for Improvement:',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.red700,
                        ),
                      ),
                      ...entry.value.weaknesses.map((w) => pw.Padding(
                            padding: const pw.EdgeInsets.only(left: 15, top: 3),
                            child: pw.Text('• $w',
                                style: const pw.TextStyle(fontSize: 9)),
                          )),
                    ],
                  ],
                ),
              );
            }).toList(),
          ],
        );
      },
    );
  }

  /// Build strengths and weaknesses page
  pw.Page _buildStrengthsWeaknesses(PerformanceReport report) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildPageHeader('Strengths & Areas for Improvement'),
            pw.SizedBox(height: 20),
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                color: PdfColors.green50,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '✓ Strengths',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.green800,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  ...report.strengths.map((strength) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 8),
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('• ',
                                style: const pw.TextStyle(fontSize: 12)),
                            pw.Expanded(
                              child: pw.Text(strength,
                                  style: const pw.TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                color: PdfColors.orange50,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '⚠ Areas for Improvement',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.orange800,
                    ),
                  ),
                  pw.SizedBox(height: 10),
                  ...report.weaknesses.map((weakness) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 8),
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('• ',
                                style: const pw.TextStyle(fontSize: 12)),
                            pw.Expanded(
                              child: pw.Text(weakness,
                                  style: const pw.TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      )),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Build recommendations page
  pw.Page _buildRecommendations(PerformanceReport report) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildPageHeader('AI-Powered Recommendations'),
            pw.SizedBox(height: 20),
            pw.Container(
              padding: const pw.EdgeInsets.all(15),
              decoration: pw.BoxDecoration(
                color: PdfColors.blue50,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                border: pw.Border.all(color: PdfColors.blue200),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '💡 Personalized Action Plan',
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue800,
                    ),
                  ),
                  pw.SizedBox(height: 15),
                  ...report.recommendations.asMap().entries.map((entry) {
                    return pw.Container(
                      margin: const pw.EdgeInsets.only(bottom: 15),
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Container(
                            width: 25,
                            height: 25,
                            decoration: pw.BoxDecoration(
                              color: PdfColors.blue800,
                              shape: pw.BoxShape.circle,
                            ),
                            child: pw.Center(
                              child: pw.Text(
                                '${entry.key + 1}',
                                style: pw.TextStyle(
                                  fontSize: 12,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.white,
                                ),
                              ),
                            ),
                          ),
                          pw.SizedBox(width: 10),
                          pw.Expanded(
                            child: pw.Text(
                              entry.value,
                              style: const pw.TextStyle(
                                  fontSize: 12, lineSpacing: 1.5),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Build charts page
  pw.Page _buildChartsPage(PerformanceReport report) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _buildPageHeader('Visual Analytics'),
            pw.SizedBox(height: 20),
            pw.Text(
              'Topic Mastery Distribution',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 15),
            _buildTopicMasteryBars(report.topicMastery),
          ],
        );
      },
    );
  }

  // ==================== HELPER WIDGETS ====================

  pw.Widget _buildPageHeader(String title) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.blue800, width: 2),
        ),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 24,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blue800,
        ),
      ),
    );
  }

  pw.Widget _buildMetricCard(String label, String value) {
    return pw.Container(
      width: 160,
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue800,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPerformanceChart(List<ChartDataPoint> data) {
    if (data.isEmpty) {
      return pw.Center(child: pw.Text('No data available'));
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Text('Performance trend chart would be rendered here'),
    );
  }

  pw.Widget _buildSubjectPerformanceTable(PerformanceReport report) {
    return pw.Table.fromTextArray(
      headers: ['Subject', 'Grade', 'Score', 'Mastery', 'Exams'],
      data: report.subjectBreakdown.entries.map((entry) {
        return [
          entry.key,
          entry.value.grade,
          '${entry.value.averageScore.toStringAsFixed(1)}%',
          '${entry.value.mastery.toStringAsFixed(0)}%',
          '${entry.value.examCount}',
        ];
      }).toList(),
      border: pw.TableBorder.all(color: PdfColors.grey300),
      headerStyle: pw.TextStyle(
        fontSize: 10,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
      cellStyle: const pw.TextStyle(fontSize: 10),
      cellAlignment: pw.Alignment.center,
      cellHeight: 30,
    );
  }

  pw.Widget _buildTopicMasteryBars(Map<String, double> topicMastery) {
    return pw.Column(
      children: topicMastery.entries.take(10).map((entry) {
        return pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(entry.key, style: const pw.TextStyle(fontSize: 10)),
              pw.SizedBox(height: 3),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Stack(
                      children: [
                        pw.Container(
                          height: 20,
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey300,
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(4)),
                          ),
                        ),
                        pw.Container(
                          width: 500 * (entry.value / 100), // Approximate width
                          height: 20,
                          decoration: pw.BoxDecoration(
                            color: _getMasteryColor(entry.value),
                            borderRadius: const pw.BorderRadius.all(
                                pw.Radius.circular(4)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Text(
                    '${entry.value.toStringAsFixed(0)}%',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ==================== DATA PROCESSING METHODS ====================

  List<ExamScore> _filterExamScoresByPeriod(
    List<ExamScore> scores,
    DateTime start,
    DateTime end,
  ) {
    return scores.where((score) {
      return score.date.isAfter(start) &&
          score.date.isBefore(end.add(const Duration(days: 1)));
    }).toList();
  }

  Future<Map<String, SubjectPerformance>> _calculateSubjectBreakdown(
    List<ExamScore> examScores,
    String userId,
  ) async {
    final Map<String, List<ExamScore>> subjectScores = {};

    for (final score in examScores) {
      if (!subjectScores.containsKey(score.subject)) {
        subjectScores[score.subject] = [];
      }
      subjectScores[score.subject]!.add(score);
    }

    final Map<String, SubjectPerformance> breakdown = {};

    for (final entry in subjectScores.entries) {
      final scores = entry.value;
      final avgScore = scores.isEmpty
          ? 0.0
          : scores
                  .map((s) => (s.score / s.maxScore) * 100)
                  .reduce((a, b) => a + b) /
              scores.length;

      final grade = _calculateGrade(avgScore);
      final trend = _calculateTrend(scores);

      breakdown[entry.key] = SubjectPerformance(
        subject: entry.key,
        averageScore: avgScore,
        grade: grade,
        examCount: scores.length,
        studyHours: 0.0, // Would need study session data
        mastery: avgScore, // Simplified - use avgScore as mastery
        trend: trend,
        strengths: [], // Would need topic-level analysis
        weaknesses: [], // Would need topic-level analysis
      );
    }

    return breakdown;
  }

  Future<String> _generateAISummary(
    LearningAnalytics analytics,
    Map<String, SubjectPerformance> subjectBreakdown,
    String reportType,
  ) async {
    try {
      final prompt = '''
Generate a professional executive summary for a student's ${reportType} performance report:

Overall Performance: ${analytics.averageScore.toStringAsFixed(1)}%
Trend: ${analytics.performanceTrend}
Total Exams: ${analytics.examScores.length}
Study Hours: ${analytics.studyHours.toStringAsFixed(1)}

Subject Performance:
${subjectBreakdown.entries.map((e) => '- ${e.key}: ${e.value.averageScore.toStringAsFixed(1)}% (${e.value.grade})').join('\n')}

Weak Spots: ${analytics.weakSpots.join(', ')}
Strong Topics: ${analytics.strongTopics.join(', ')}

Provide a concise 4-5 sentence executive summary highlighting:
1. Overall achievement and progress
2. Key strengths
3. Areas needing attention
4. Notable improvements or concerns
''';

      return await _claudeService.chat(prompt,
          temperature: 0.7, maxTokens: 300);
    } catch (e) {
      Logger.error('Error generating AI summary: ${e.toString()}');
      return 'Performance summary unavailable.';
    }
  }

  Future<List<String>> _identifyStrengths(
    Map<String, SubjectPerformance> subjectBreakdown,
    LearningAnalytics analytics,
  ) async {
    final strengths = <String>[];

    // High-performing subjects
    final highPerformers = subjectBreakdown.entries
        .where((e) => e.value.averageScore >= 85)
        .toList();
    if (highPerformers.isNotEmpty) {
      strengths.add(
        'Excellent performance in ${highPerformers.map((e) => e.key).join(", ")} (${highPerformers.first.value.averageScore.toStringAsFixed(1)}% average)',
      );
    }

    // Strong topics
    if (analytics.strongTopics.isNotEmpty) {
      strengths.add(
        'Mastery demonstrated in: ${analytics.strongTopics.take(3).join(", ")}',
      );
    }

    // Improving trend
    if (analytics.performanceTrend == 'improving') {
      strengths.add('Consistent improvement trend observed');
    }

    // High consistency
    if (analytics.consistency >= 80) {
      strengths.add(
          'Excellent study consistency (${analytics.consistency.toStringAsFixed(0)}%)');
    }

    return strengths;
  }

  Future<List<String>> _identifyWeaknesses(
    Map<String, SubjectPerformance> subjectBreakdown,
    LearningAnalytics analytics,
  ) async {
    final weaknesses = <String>[];

    // Low-performing subjects
    final lowPerformers = subjectBreakdown.entries
        .where((e) => e.value.averageScore < 70)
        .toList();
    if (lowPerformers.isNotEmpty) {
      weaknesses.add(
        'Needs improvement in ${lowPerformers.map((e) => e.key).join(", ")} (${lowPerformers.first.value.averageScore.toStringAsFixed(1)}% average)',
      );
    }

    // Weak spots
    if (analytics.weakSpots.isNotEmpty) {
      weaknesses.add(
        'Challenging topics: ${analytics.weakSpots.take(3).join(", ")}',
      );
    }

    // Declining trend
    if (analytics.performanceTrend == 'declining') {
      weaknesses.add('Performance declining - immediate attention needed');
    }

    // Low consistency
    if (analytics.consistency < 60) {
      weaknesses.add('Inconsistent study pattern affecting results');
    }

    return weaknesses;
  }

  Future<List<String>> _generateRecommendations(
    List<String> strengths,
    List<String> weaknesses,
    LearningAnalytics analytics,
  ) async {
    try {
      final prompt = '''
Based on this student performance data, provide 5 specific, actionable recommendations:

Strengths:
${strengths.map((s) => '- $s').join('\n')}

Weaknesses:
${weaknesses.map((w) => '- $w').join('\n')}

Performance Trend: ${analytics.performanceTrend}
Study Consistency: ${analytics.consistency.toStringAsFixed(0)}%

Provide 5 concrete, prioritized recommendations for improvement.
''';

      final response =
          await _claudeService.chat(prompt, temperature: 0.8, maxTokens: 400);
      return response
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .take(5)
          .toList();
    } catch (e) {
      Logger.error('Error generating recommendations: ${e.toString()}');
      return [
        'Continue current study patterns',
        'Focus on weak areas identified'
      ];
    }
  }

  List<ChartDataPoint> _preparePerformanceTrendData(
      List<ExamScore> examScores) {
    return examScores.map((score) {
      return ChartDataPoint(
        date: score.date,
        value: (score.score / score.maxScore) * 100,
        label: score.examTitle,
        category: score.subject,
      );
    }).toList();
  }

  Future<Map<String, int>> _calculateStudyTimeDistribution(
    String userId,
    DateTime start,
    DateTime end,
  ) async {
    // Simplified - in real implementation would query study sessions
    return {
      'Morning': 5,
      'Afternoon': 8,
      'Evening': 12,
      'Night': 3,
    };
  }

  double _calculateOverallScore(List<ExamScore> examScores) {
    if (examScores.isEmpty) return 0.0;
    final total = examScores
        .map((s) => (s.score / s.maxScore) * 100)
        .reduce((a, b) => a + b);
    return total / examScores.length;
  }

  String _calculateGrade(double score) {
    if (score >= 90) return 'A+';
    if (score >= 85) return 'A';
    if (score >= 80) return 'B+';
    if (score >= 75) return 'B';
    if (score >= 70) return 'C+';
    if (score >= 65) return 'C';
    if (score >= 60) return 'D';
    return 'F';
  }

  String _calculateTrend(List<ExamScore> scores) {
    if (scores.length < 2) return 'stable';

    final sortedScores = List<ExamScore>.from(scores)
      ..sort((a, b) => a.date.compareTo(b.date));

    final recentCount = (sortedScores.length * 0.3).ceil();
    final recentScores =
        sortedScores.sublist(sortedScores.length - recentCount);
    final olderScores =
        sortedScores.sublist(0, sortedScores.length - recentCount);

    final recentAvg = recentScores
            .map((s) => (s.score / s.maxScore) * 100)
            .reduce((a, b) => a + b) /
        recentScores.length;
    final olderAvg = olderScores
            .map((s) => (s.score / s.maxScore) * 100)
            .reduce((a, b) => a + b) /
        olderScores.length;

    final diff = recentAvg - olderAvg;
    if (diff > 5) return 'improving';
    if (diff < -5) return 'declining';
    return 'stable';
  }

  String _generateReportTitle(ReportGenerationRequest request) {
    switch (request.reportType) {
      case 'weekly':
        return 'Weekly Performance Report';
      case 'monthly':
        return 'Monthly Performance Report';
      case 'subject_specific':
        return '${request.subject} Performance Report';
      case 'semester':
        return 'Semester Performance Report';
      default:
        return 'Performance Report';
    }
  }

  String _generateReportDescription(ReportGenerationRequest request) {
    final formatter =
        (DateTime date) => '${date.day}/${date.month}/${date.year}';
    return 'Analysis period: ${formatter(request.periodStart)} to ${formatter(request.periodEnd)}';
  }

  PdfColor _getGradeColor(String grade) {
    if (grade.startsWith('A')) return PdfColors.green;
    if (grade.startsWith('B')) return PdfColors.blue;
    if (grade.startsWith('C')) return PdfColors.orange;
    return PdfColors.red;
  }

  PdfColor _getMasteryColor(double mastery) {
    if (mastery >= 85) return PdfColors.green;
    if (mastery >= 70) return PdfColors.blue;
    if (mastery >= 60) return PdfColors.orange;
    return PdfColors.red;
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  /// Get all reports for a user
  Future<List<PerformanceReport>> getUserReports(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('reports')
          .where('userId', isEqualTo: userId)
          .orderBy('generatedAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => PerformanceReport.fromFirestore(doc))
          .toList();
    } catch (e) {
      Logger.error('Error fetching user reports: ${e.toString()}');
      return [];
    }
  }

  /// Delete a report
  Future<void> deleteReport(String reportId) async {
    try {
      await _firestore.collection('reports').doc(reportId).delete();
      Logger.info('Report deleted: $reportId');
    } catch (e) {
      Logger.error('Error deleting report: ${e.toString()}');
      rethrow;
    }
  }
}
