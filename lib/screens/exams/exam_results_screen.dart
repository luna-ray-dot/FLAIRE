// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ui/neumorphic_button.dart';
import '../../widgets/ui/glassmorphic_container.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/auth_provider.dart';

class ExamResultsScreen extends StatefulWidget {
  const ExamResultsScreen({
    super.key,
    required this.examId,
    this.proctoringReport,
    this.showProctoringReport = false,
  });
  final String examId;
  final Map<String, dynamic>? proctoringReport;
  final bool showProctoringReport;

  @override
  State<ExamResultsScreen> createState() => _ExamResultsScreenState();
}

class _ExamResultsScreenState extends State<ExamResultsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String? _error;

  // Data loaded from Firestore
  Map<String, dynamic>? _examData;
  List<Map<String, dynamic>> _questionResults = [];

  @override
  void initState() {
    super.initState();
    // 4 tabs if proctoring report is available, otherwise 3
    final tabCount = widget.showProctoringReport ? 4 : 3;
    _tabController = TabController(length: tabCount, vsync: this);
    _loadExamResults();
  }

  Future<void> _loadExamResults() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.user?.id;

      if (userId == null) {
        throw Exception('User not logged in');
      }

      // Load exam result from Firestore
      final examResultDoc = await FirebaseFirestore.instance
          .collection('exam_results')
          .doc(widget.examId)
          .get();

      if (!examResultDoc.exists) {
        throw Exception('Exam result not found');
      }

      final examResultData = examResultDoc.data()!;

      // Verify this result belongs to the current user
      if (examResultData['userId'] != userId) {
        throw Exception('Unauthorized access to exam result');
      }

      // Load exam details
      final examDoc = await FirebaseFirestore.instance
          .collection('exams')
          .doc(examResultData['examId'])
          .get();

      if (!examDoc.exists) {
        throw Exception('Exam not found');
      }

      final examData = examDoc.data()!;

      // Combine exam and result data
      final combinedData = {
        'title': examData['title'] ?? 'Untitled Exam',
        'subject': examData['subject'] ?? 'Unknown',
        'totalQuestions': examResultData['totalQuestions'] ?? 0,
        'correctAnswers': examResultData['correctAnswers'] ?? 0,
        'incorrectAnswers': examResultData['incorrectAnswers'] ?? 0,
        'score': (examResultData['score'] as num?)?.toDouble() ?? 0.0,
        'grade': examResultData['grade'] ?? 'N/A',
        'timeSpent': examResultData['timeSpent'] ?? 'Unknown',
        'completedAt':
            examResultData['completedAt'] ?? DateTime.now().toString(),
        'difficulty': examData['difficulty'] ?? 'Medium',
      };

      // Load question results if available
      final questionResults = (examResultData['questionResults'] as List?)
              ?.cast<Map<String, dynamic>>() ??
          [];

      if (!mounted) return;
      setState(() {
        _examData = combinedData;
        _questionResults = questionResults;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return GradientScaffold(
        appBar: AppBar(
          title: Text(
            'Exam Results',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          backgroundColor: Colors.transparent,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return GradientScaffold(
        appBar: AppBar(
          title: Text(
            'Exam Results',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          backgroundColor: Colors.transparent,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text(
                'Error loading exam results',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(_error!, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadExamResults,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_examData == null) {
      return GradientScaffold(
        appBar: AppBar(
          title: Text(
            'Exam Results',
            style: glassTextStyle(
              Theme.of(context).textTheme.titleLarge!,
              color: Colors.white,
            ),
          ),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          backgroundColor: Colors.transparent,
        ),
        body: const Center(
          child: Text('No exam data available'),
        ),
      );
    }

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Exam Results',
          style: glassTextStyle(
            Theme.of(context).textTheme.titleLarge!,
            color: Colors.white,
          ),
        ),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        backgroundColor: Colors.transparent,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            const Tab(text: 'Overview'),
            const Tab(text: 'Questions'),
            const Tab(text: 'Analytics'),
            if (widget.showProctoringReport) const Tab(text: 'Proctoring'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildQuestionsTab(),
          _buildAnalyticsTab(),
          if (widget.showProctoringReport) _buildProctoringTab(),
        ],
      ),
      bottomNavigationBar: _buildActionButtons(),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildScoreCard(),
          const SizedBox(height: AppTheme.spacingXL),
          _buildStatsGrid(),
          const SizedBox(height: AppTheme.spacingXL),
          _buildPerformanceCard(),
          const SizedBox(height: AppTheme.spacingXL),
          _buildRecommendationsCard(),
        ],
      ),
    );
  }

  Widget _buildScoreCard() {
    return Hero(
      tag: 'exam_result_${widget.examId}',
      child: Material(
        type: MaterialType.transparency,
        child: NeumorphicCard(
          style: NeumorphicStyle.convex,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppTheme.spacingXL),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppTheme.primaryColor,
                  AppTheme.primaryColor.withValues(alpha: 0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusL),
            ),
            child: Column(
              children: [
                Text(
                  'Your Score',
                  style: ResponsiveTypography.headline1(context).copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingM),
                Text(
                  '${_examData?['score'] ?? 0}%',
                  style: ResponsiveTypography.display1(context).copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingS),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingM,
                    vertical: AppTheme.spacingS,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.3),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Text(
                    'Grade: ${_examData?['grade'] ?? 'N/A'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                )
                    .animate(
                        onPlay: (controller) =>
                            controller.repeat(reverse: true))
                    .scale(
                      duration: 2000.ms,
                      begin: const Offset(1.0, 1.0),
                      end: const Offset(1.05, 1.05),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsGrid() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Correct',
            '${_examData?['correctAnswers'] ?? 0}',
            Icons.check_circle,
            AppTheme.successColor,
          ),
        ),
        const SizedBox(width: AppTheme.spacingM),
        Expanded(
          child: _buildStatCard(
            'Incorrect',
            '${_examData?['incorrectAnswers'] ?? 0}',
            Icons.cancel,
            AppTheme.errorColor,
          ),
        ),
        const SizedBox(width: AppTheme.spacingM),
        Expanded(
          child: _buildStatCard(
            'Time',
            _examData?['timeSpent'] ?? 'N/A',
            Icons.timer,
            AppTheme.primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return GlasmorphicCard(
      blur: 15,
      opacity: 0.7,
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(AppTheme.spacingS),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.1),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.3),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: color,
                size: 32,
              ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              value,
              style: ResponsiveTypography.title1(context).copyWith(
                color: color,
              ),
            ),
            Text(
              label,
              style: ResponsiveTypography.body2(context).copyWith(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Performance Analysis',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            _buildPerformanceItem(
                'Overall Score',
                '${_examData?['score'] ?? 0}%',
                (_examData?['score'] ?? 0) / 100),
            _buildPerformanceItem(
                'Accuracy',
                '${((_examData?['correctAnswers'] ?? 0) / (_examData?['totalQuestions'] ?? 1) * 100).toStringAsFixed(1)}%',
                (_examData?['correctAnswers'] ?? 0) /
                    (_examData?['totalQuestions'] ?? 1)),
            _buildPerformanceItem('Speed', 'Good', 0.8),
            _buildPerformanceItem(
                'Difficulty', _examData?['difficulty'] ?? 'N/A', 0.6),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceItem(String label, String value, double progress) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: ResponsiveTypography.label1(context),
              ),
              Text(value, style: ResponsiveTypography.body2(context)),
            ],
          ),
          const SizedBox(height: AppTheme.spacingS),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.grey[300],
            valueColor:
                const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recommendations',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text('• Review algebra fundamentals',
                style: ResponsiveTypography.body2(context)),
            Text('• Practice more calculus problems',
                style: ResponsiveTypography.body2(context)),
            Text('• Focus on time management',
                style: ResponsiveTypography.body2(context)),
            Text('• Take practice exams regularly',
                style: ResponsiveTypography.body2(context)),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      itemCount: _questionResults.length,
      itemBuilder: (context, index) {
        final question = _questionResults[index];
        return _buildQuestionCard(question, index + 1);
      },
    );
  }

  Widget _buildQuestionCard(Map<String, dynamic> question, int questionNumber) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: question['isCorrect']
                      ? AppTheme.successColor
                      : AppTheme.errorColor,
                  child: Text(
                    '$questionNumber',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spacingM),
                Expanded(
                  child: Text(
                    question['question'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Icon(
                  question['isCorrect'] ? Icons.check_circle : Icons.cancel,
                  color: question['isCorrect']
                      ? AppTheme.successColor
                      : AppTheme.errorColor,
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingM),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Answer:',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        question['userAnswer'],
                        style: TextStyle(
                          color: question['isCorrect']
                              ? AppTheme.successColor
                              : AppTheme.errorColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Correct Answer:',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                      const Text(
                        '2x',
                        style: TextStyle(
                          color: AppTheme.successColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              'Time: ${question['timeSpent']}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildScoreChart(),
          const SizedBox(height: AppTheme.spacingXL),
          _buildTimeAnalysis(),
          const SizedBox(height: AppTheme.spacingXL),
          _buildDifficultyAnalysis(),
        ],
      ),
    );
  }

  Widget _buildScoreChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Score Distribution',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sections: [
                    PieChartSectionData(
                      value: (_examData?['correctAnswers'] ?? 0).toDouble(),
                      title: 'Correct',
                      color: AppTheme.successColor,
                      radius: 80,
                    ),
                    PieChartSectionData(
                      value: (_examData?['incorrectAnswers'] ?? 0).toDouble(),
                      title: 'Incorrect',
                      color: AppTheme.errorColor,
                      radius: 80,
                    ),
                  ],
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeAnalysis() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Time Analysis',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  barGroups: [
                    BarChartGroupData(x: 0, barRods: [
                      BarChartRodData(toY: 30, color: AppTheme.primaryColor)
                    ]),
                    BarChartGroupData(x: 1, barRods: [
                      BarChartRodData(toY: 120, color: AppTheme.primaryColor)
                    ]),
                    BarChartGroupData(x: 2, barRods: [
                      BarChartRodData(toY: 60, color: AppTheme.primaryColor)
                    ]),
                  ],
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: true)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          switch (value.toInt()) {
                            case 0:
                              return const Text('Q1');
                            case 1:
                              return const Text('Q2');
                            case 2:
                              return const Text('Q3');
                            default:
                              return const Text('');
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyAnalysis() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spacingL),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Difficulty Analysis',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: AppTheme.spacingM),
            _buildDifficultyItem('Easy', 15, 14, AppTheme.successColor),
            _buildDifficultyItem('Medium', 25, 20, AppTheme.primaryColor),
            _buildDifficultyItem('Hard', 10, 8, AppTheme.errorColor),
          ],
        ),
      ),
    );
  }

  Widget _buildDifficultyItem(
      String difficulty, int total, int correct, Color color) {
    final percentage = (correct / total * 100).toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                difficulty,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('$correct/$total ($percentage%)'),
            ],
          ),
          const SizedBox(height: AppTheme.spacingS),
          LinearProgressIndicator(
            value: correct / total,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: NeumorphicButton(
                onPressed: _retakeExam,
                style: NeumorphicStyle.flat,
                child: const Text(
                  'Retake Exam',
                  style: TextStyle(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spacingM),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.accentColor],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: NeumorphicButton(
                  onPressed: _shareResults,
                  style: NeumorphicStyle.convex,
                  child: const Text(
                    'Share Results',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _retakeExam() {
    Navigator.pop(context);
    // Navigate to exam taking screen
  }

  void _shareResults() {
    // Implement sharing functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Results shared successfully!'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  /// Build the proctoring report tab showing violations and penalties
  Widget _buildProctoringTab() {
    final report = widget.proctoringReport;
    if (report == null) {
      return const Center(child: Text('No proctoring data available'));
    }

    final totalViolations = report['totalViolations'] as int? ?? 0;
    final noFaceDetections = report['noFaceDetections'] as int? ?? 0;
    final multipleFaceDetections =
        report['multipleFaceDetections'] as int? ?? 0;
    final lookingAwayDetections = report['lookingAwayDetections'] as int? ?? 0;
    final appLeaveCount = report['appLeaveCount'] as int? ?? 0;
    final totalSecondsAway = report['totalSecondsAway'] as int? ?? 0;
    final suspiciousActivities = report['suspiciousActivities'] as List? ?? [];

    // Calculate penalty percentage
    double penaltyPercent = 0.0;
    penaltyPercent += noFaceDetections * 0.5; // 0.5% per no face
    penaltyPercent += multipleFaceDetections * 2.0; // 2% per multiple face
    penaltyPercent += lookingAwayDetections * 1.0; // 1% per looking away
    penaltyPercent += appLeaveCount * 10.0; // 10% per app leave
    penaltyPercent = penaltyPercent.clamp(0.0, 30.0); // Max 30%

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Proctoring Summary Card
          GlassCard(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingL),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        totalViolations == 0
                            ? Icons.verified_user
                            : Icons.warning_amber,
                        color: totalViolations == 0
                            ? AppTheme.successColor
                            : AppTheme.warningColor,
                        size: 32,
                      ),
                      const SizedBox(width: AppTheme.spacingM),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Proctoring Report',
                              style: ResponsiveTypography.headline2(context),
                            ),
                            Text(
                              totalViolations == 0
                                  ? 'No violations detected - Great job!'
                                  : '$totalViolations violation${totalViolations == 1 ? '' : 's'} detected',
                              style: TextStyle(
                                color: totalViolations == 0
                                    ? AppTheme.successColor
                                    : AppTheme.warningColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (penaltyPercent > 0) ...[
                    const SizedBox(height: AppTheme.spacingL),
                    Container(
                      padding: const EdgeInsets.all(AppTheme.spacingM),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusM),
                        border: Border.all(
                            color: AppTheme.errorColor.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.remove_circle,
                              color: AppTheme.errorColor),
                          const SizedBox(width: AppTheme.spacingS),
                          Text(
                            'Score Penalty: -${penaltyPercent.toStringAsFixed(1)}%',
                            style: const TextStyle(
                              color: AppTheme.errorColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: AppTheme.spacingL),

          // Violation Breakdown
          Text(
            'Violation Breakdown',
            style: ResponsiveTypography.headline3(context),
          ),
          const SizedBox(height: AppTheme.spacingM),

          _buildViolationItem(
            'No Face Detected',
            noFaceDetections,
            Icons.face_retouching_off,
            '0.5% penalty each',
            AppTheme.warningColor,
          ),
          _buildViolationItem(
            'Multiple Faces',
            multipleFaceDetections,
            Icons.group,
            '2% penalty each',
            AppTheme.errorColor,
          ),
          _buildViolationItem(
            'Looking Away',
            lookingAwayDetections,
            Icons.visibility_off,
            '1% penalty each',
            Colors.orange,
          ),
          _buildViolationItem(
            'Left Application',
            appLeaveCount,
            Icons.exit_to_app,
            '10% penalty each',
            AppTheme.errorColor,
          ),

          if (appLeaveCount > 0) ...[
            const SizedBox(height: AppTheme.spacingS),
            Padding(
              padding: const EdgeInsets.only(left: 48),
              child: Text(
                'Total time away: ${totalSecondsAway}s',
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          ],

          if (suspiciousActivities.isNotEmpty) ...[
            const SizedBox(height: AppTheme.spacingXL),
            Text(
              'Activity Log',
              style: ResponsiveTypography.headline3(context),
            ),
            const SizedBox(height: AppTheme.spacingM),
            ...suspiciousActivities.take(10).map((activity) {
              final activityMap = activity as Map<String, dynamic>;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spacingS),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _getSeverityColor(
                            activityMap['severity'] as String? ?? 'medium'),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppTheme.spacingS),
                    Expanded(
                      child: Text(
                        activityMap['activity'] as String? ??
                            'Unknown activity',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (suspiciousActivities.length > 10)
              Padding(
                padding: const EdgeInsets.only(top: AppTheme.spacingS),
                child: Text(
                  '... and ${suspiciousActivities.length - 10} more activities',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildViolationItem(
    String label,
    int count,
    IconData icon,
    String penalty,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: count > 0
                  ? color.withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: count > 0 ? color : Colors.grey,
              size: 20,
            ),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: count > 0 ? color : Colors.grey,
                  ),
                ),
                Text(
                  penalty,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: count > 0
                  ? color.withValues(alpha: 0.1)
                  : Colors.grey.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              count.toString(),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: count > 0 ? color : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getSeverityColor(String severity) {
    switch (severity.toLowerCase()) {
      case 'low':
        return Colors.yellow;
      case 'medium':
        return Colors.orange;
      case 'high':
        return AppTheme.errorColor;
      case 'critical':
      case 'app_leave':
        return Colors.red.shade900;
      default:
        return Colors.orange;
    }
  }
}
