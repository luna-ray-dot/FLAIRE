import 'package:cloud_firestore/cloud_firestore.dart';

/// Performance report model for generating comprehensive student reports
/// Supports weekly, monthly, and subject-specific report types
class PerformanceReport {
  final String id;
  final String userId;
  final String
      reportType; // 'weekly', 'monthly', 'subject_specific', 'semester'
  final DateTime generatedAt;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String? subject; // For subject-specific reports

  // Report metadata
  final String title;
  final String? description;
  final String status; // 'generating', 'ready', 'failed'

  // Performance summary
  final double overallScore;
  final String performanceGrade; // A+, A, B+, etc.
  final String trend; // 'improving', 'stable', 'declining'
  final int totalExams;
  final double studyHours;
  final int studySessions;

  // Subject breakdown
  final Map<String, SubjectPerformance> subjectBreakdown;

  // Key insights
  final List<String> strengths;
  final List<String> weaknesses;
  final List<String> recommendations;
  final String? aiSummary; // Claude AI-generated executive summary

  // Charts data (for PDF generation)
  final List<ChartDataPoint> performanceTrend;
  final Map<String, double> topicMastery;
  final Map<String, int> studyTimeDistribution;

  // Report file info
  final String? pdfUrl; // Cloud storage URL
  final String? localPath; // Local file path
  final int? fileSizeBytes;

  // Sharing and access
  final bool isShared;
  final List<String>? sharedWith; // Email addresses
  final DateTime? lastAccessed;
  final int accessCount;

  PerformanceReport({
    required this.id,
    required this.userId,
    required this.reportType,
    required this.generatedAt,
    required this.periodStart,
    required this.periodEnd,
    this.subject,
    required this.title,
    this.description,
    required this.status,
    required this.overallScore,
    required this.performanceGrade,
    required this.trend,
    required this.totalExams,
    required this.studyHours,
    required this.studySessions,
    required this.subjectBreakdown,
    required this.strengths,
    required this.weaknesses,
    required this.recommendations,
    this.aiSummary,
    required this.performanceTrend,
    required this.topicMastery,
    required this.studyTimeDistribution,
    this.pdfUrl,
    this.localPath,
    this.fileSizeBytes,
    this.isShared = false,
    this.sharedWith,
    this.lastAccessed,
    this.accessCount = 0,
  });

  /// Create from Firestore document
  factory PerformanceReport.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PerformanceReport.fromMap(data, doc.id);
  }

  /// Create from map
  factory PerformanceReport.fromMap(Map<String, dynamic> map, String id) {
    return PerformanceReport(
      id: id,
      userId: map['userId'] as String,
      reportType: map['reportType'] as String,
      generatedAt: (map['generatedAt'] as Timestamp).toDate(),
      periodStart: (map['periodStart'] as Timestamp).toDate(),
      periodEnd: (map['periodEnd'] as Timestamp).toDate(),
      subject: map['subject'] as String?,
      title: map['title'] as String,
      description: map['description'] as String?,
      status: map['status'] as String,
      overallScore: (map['overallScore'] as num).toDouble(),
      performanceGrade: map['performanceGrade'] as String,
      trend: map['trend'] as String,
      totalExams: map['totalExams'] as int,
      studyHours: (map['studyHours'] as num).toDouble(),
      studySessions: map['studySessions'] as int,
      subjectBreakdown: (map['subjectBreakdown'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(
          key,
          SubjectPerformance.fromMap(value as Map<String, dynamic>),
        ),
      ),
      strengths: List<String>.from(map['strengths'] as List),
      weaknesses: List<String>.from(map['weaknesses'] as List),
      recommendations: List<String>.from(map['recommendations'] as List),
      aiSummary: map['aiSummary'] as String?,
      performanceTrend: (map['performanceTrend'] as List)
          .map((e) => ChartDataPoint.fromMap(e as Map<String, dynamic>))
          .toList(),
      topicMastery: (map['topicMastery'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, (value as num).toDouble()),
      ),
      studyTimeDistribution:
          (map['studyTimeDistribution'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, value as int),
      ),
      pdfUrl: map['pdfUrl'] as String?,
      localPath: map['localPath'] as String?,
      fileSizeBytes: map['fileSizeBytes'] as int?,
      isShared: map['isShared'] as bool? ?? false,
      sharedWith: map['sharedWith'] != null
          ? List<String>.from(map['sharedWith'] as List)
          : null,
      lastAccessed: map['lastAccessed'] != null
          ? (map['lastAccessed'] as Timestamp).toDate()
          : null,
      accessCount: map['accessCount'] as int? ?? 0,
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'reportType': reportType,
      'generatedAt': Timestamp.fromDate(generatedAt),
      'periodStart': Timestamp.fromDate(periodStart),
      'periodEnd': Timestamp.fromDate(periodEnd),
      'subject': subject,
      'title': title,
      'description': description,
      'status': status,
      'overallScore': overallScore,
      'performanceGrade': performanceGrade,
      'trend': trend,
      'totalExams': totalExams,
      'studyHours': studyHours,
      'studySessions': studySessions,
      'subjectBreakdown': subjectBreakdown.map(
        (key, value) => MapEntry(key, value.toMap()),
      ),
      'strengths': strengths,
      'weaknesses': weaknesses,
      'recommendations': recommendations,
      'aiSummary': aiSummary,
      'performanceTrend': performanceTrend.map((e) => e.toMap()).toList(),
      'topicMastery': topicMastery,
      'studyTimeDistribution': studyTimeDistribution,
      'pdfUrl': pdfUrl,
      'localPath': localPath,
      'fileSizeBytes': fileSizeBytes,
      'isShared': isShared,
      'sharedWith': sharedWith,
      'lastAccessed':
          lastAccessed != null ? Timestamp.fromDate(lastAccessed!) : null,
      'accessCount': accessCount,
    };
  }

  /// Copy with modifications
  PerformanceReport copyWith({
    String? status,
    String? pdfUrl,
    String? localPath,
    int? fileSizeBytes,
    bool? isShared,
    List<String>? sharedWith,
    DateTime? lastAccessed,
    int? accessCount,
  }) {
    return PerformanceReport(
      id: id,
      userId: userId,
      reportType: reportType,
      generatedAt: generatedAt,
      periodStart: periodStart,
      periodEnd: periodEnd,
      subject: subject,
      title: title,
      description: description,
      status: status ?? this.status,
      overallScore: overallScore,
      performanceGrade: performanceGrade,
      trend: trend,
      totalExams: totalExams,
      studyHours: studyHours,
      studySessions: studySessions,
      subjectBreakdown: subjectBreakdown,
      strengths: strengths,
      weaknesses: weaknesses,
      recommendations: recommendations,
      aiSummary: aiSummary,
      performanceTrend: performanceTrend,
      topicMastery: topicMastery,
      studyTimeDistribution: studyTimeDistribution,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      localPath: localPath ?? this.localPath,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      isShared: isShared ?? this.isShared,
      sharedWith: sharedWith ?? this.sharedWith,
      lastAccessed: lastAccessed ?? this.lastAccessed,
      accessCount: accessCount ?? this.accessCount,
    );
  }

  /// Get report type display name
  String get reportTypeDisplay {
    switch (reportType) {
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

  /// Get status icon
  String get statusIcon {
    switch (status) {
      case 'ready':
        return '✅';
      case 'generating':
        return '⏳';
      case 'failed':
        return '❌';
      default:
        return '📄';
    }
  }

  /// Get trend icon
  String get trendIcon {
    switch (trend) {
      case 'improving':
        return '📈';
      case 'declining':
        return '📉';
      case 'stable':
        return '➡️';
      default:
        return '—';
    }
  }

  /// Format file size for display
  String get fileSizeDisplay {
    if (fileSizeBytes == null) return 'Unknown';
    final kb = fileSizeBytes! / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(1)} KB';
    }
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Check if report is recent (within 7 days)
  bool get isRecent {
    return DateTime.now().difference(generatedAt).inDays <= 7;
  }

  /// Get period description
  String get periodDescription {
    final formatter =
        (DateTime date) => '${date.day}/${date.month}/${date.year}';
    return '${formatter(periodStart)} - ${formatter(periodEnd)}';
  }
}

/// Subject-specific performance data
class SubjectPerformance {
  final String subject;
  final double averageScore;
  final String grade;
  final int examCount;
  final double studyHours;
  final double mastery; // 0-100
  final String trend;
  final List<String> strengths;
  final List<String> weaknesses;

  SubjectPerformance({
    required this.subject,
    required this.averageScore,
    required this.grade,
    required this.examCount,
    required this.studyHours,
    required this.mastery,
    required this.trend,
    required this.strengths,
    required this.weaknesses,
  });

  factory SubjectPerformance.fromMap(Map<String, dynamic> map) {
    return SubjectPerformance(
      subject: map['subject'] as String,
      averageScore: (map['averageScore'] as num).toDouble(),
      grade: map['grade'] as String,
      examCount: map['examCount'] as int,
      studyHours: (map['studyHours'] as num).toDouble(),
      mastery: (map['mastery'] as num).toDouble(),
      trend: map['trend'] as String,
      strengths: List<String>.from(map['strengths'] as List),
      weaknesses: List<String>.from(map['weaknesses'] as List),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'subject': subject,
      'averageScore': averageScore,
      'grade': grade,
      'examCount': examCount,
      'studyHours': studyHours,
      'mastery': mastery,
      'trend': trend,
      'strengths': strengths,
      'weaknesses': weaknesses,
    };
  }
}

/// Chart data point for performance visualization
class ChartDataPoint {
  final DateTime date;
  final double value;
  final String? label;
  final String? category;

  ChartDataPoint({
    required this.date,
    required this.value,
    this.label,
    this.category,
  });

  factory ChartDataPoint.fromMap(Map<String, dynamic> map) {
    return ChartDataPoint(
      date: (map['date'] as Timestamp).toDate(),
      value: (map['value'] as num).toDouble(),
      label: map['label'] as String?,
      category: map['category'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'value': value,
      'label': label,
      'category': category,
    };
  }
}

/// Report generation request
class ReportGenerationRequest {
  final String userId;
  final String reportType;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String? subject;
  final bool includeCharts;
  final bool includeRecommendations;
  final bool generateAISummary;

  ReportGenerationRequest({
    required this.userId,
    required this.reportType,
    required this.periodStart,
    required this.periodEnd,
    this.subject,
    this.includeCharts = true,
    this.includeRecommendations = true,
    this.generateAISummary = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'reportType': reportType,
      'periodStart': Timestamp.fromDate(periodStart),
      'periodEnd': Timestamp.fromDate(periodEnd),
      'subject': subject,
      'includeCharts': includeCharts,
      'includeRecommendations': includeRecommendations,
      'generateAISummary': generateAISummary,
    };
  }
}
