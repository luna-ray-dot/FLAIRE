import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/analytics/learning_analytics.dart';
import '../../models/analytics/weak_spot_analysis.dart';
import '../../models/analytics/study_pattern.dart';
import '../../models/analytics/prediction_model.dart';
import '../../services/analytics/ai_analytics_service.dart';
import '../../services/auth_service.dart';
import '../../services/ai/claude_service.dart';
import '../../utils/logger.dart';

/// AI-powered analytics dashboard showing comprehensive student performance data
class AIAnalyticsDashboard extends StatefulWidget {
  const AIAnalyticsDashboard({super.key});

  @override
  State<AIAnalyticsDashboard> createState() => _AIAnalyticsDashboardState();
}

class _AIAnalyticsDashboardState extends State<AIAnalyticsDashboard>
    with SingleTickerProviderStateMixin {
  late final AIAnalyticsService _analyticsService;

  LearningAnalytics? _analytics;
  List<WeakSpotAnalysis> _weakSpots = [];
  List<StudyPattern> _patterns = [];
  PredictionModel? _prediction;
  bool _isLoading = true;
  String? _errorMessage;

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    // Initialize service with new ClaudeService instance
    _analyticsService = AIAnalyticsService(claudeService: ClaudeService());
    _loadAnalytics();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalytics() async {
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

      // Load all analytics data in parallel
      final results = await Future.wait([
        _analyticsService.analyzeStudentPerformance(userId),
        _analyticsService.detectWeakSpots(userId),
        _analyticsService.detectStudyPatterns(userId),
        _analyticsService.predictExamPerformance(userId),
      ]);

      if (!mounted) return;

      setState(() {
        _analytics = results[0] as LearningAnalytics;
        _weakSpots = results[1] as List<WeakSpotAnalysis>;
        _patterns = results[2] as List<StudyPattern>;
        _prediction = results[3] as PredictionModel;
        _isLoading = false;
      });

      Logger.info('Analytics loaded successfully');
    } catch (e) {
      Logger.error('Error loading analytics: ${e.toString()}');
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load analytics: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text('📊 AI Analytics'),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '✨ AI',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAnalytics,
            tooltip: 'Refresh Analytics',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: Icon(Icons.analytics), text: 'Overview'),
            Tab(icon: Icon(Icons.warning), text: 'Weak Spots'),
            Tab(icon: Icon(Icons.pattern), text: 'Patterns'),
            Tab(icon: Icon(Icons.trending_up), text: 'Predictions'),
          ],
        ),
      ),
      body: _buildBody(),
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
            Text('Analyzing your learning data with AI...'),
            const SizedBox(height: 8),
            Text(
              'This may take a moment',
              style: Theme.of(context).textTheme.bodySmall,
            ),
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
              'Error Loading Analytics',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadAnalytics,
              icon: Icon(Icons.refresh),
              label: Text('Try Again'),
            ),
          ],
        ),
      );
    }

    if (_analytics == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.analytics_outlined, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No Analytics Available',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Complete some exams to generate analytics',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return TabBarView(
      controller: _tabController,
      children: [
        _buildOverviewTab(),
        _buildWeakSpotsTab(),
        _buildPatternsTab(),
        _buildPredictionsTab(),
      ],
    );
  }

  // ==================== OVERVIEW TAB ====================

  Widget _buildOverviewTab() {
    final analytics = _analytics!;
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: SingleChildScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Performance Summary Cards
            _buildPerformanceSummaryCards(analytics, theme),
            const SizedBox(height: 24),

            // AI Insights Section
            if (analytics.aiInsights != null)
              _buildAIInsightsCard(analytics.aiInsights!, theme),
            const SizedBox(height: 24),

            // Performance Trend Chart
            _buildPerformanceTrendChart(analytics, theme),
            const SizedBox(height: 24),

            // Subject Mastery Chart
            _buildSubjectMasteryChart(analytics, theme),
            const SizedBox(height: 24),

            // Recent Exam Scores
            _buildRecentExamsSection(analytics, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceSummaryCards(
      LearningAnalytics analytics, ThemeData theme) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.grade,
            label: 'Average Score',
            value: '${analytics.averageScore.toStringAsFixed(1)}%',
            subtitle: analytics.performanceGrade,
            color: _getPerformanceColor(analytics.averageScore),
            theme: theme,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.trending_up,
            label: 'Trend',
            value: analytics.trendIcon,
            subtitle: analytics.performanceTrend,
            color: _getTrendColor(analytics.performanceTrend),
            theme: theme,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required String subtitle,
    required Color color,
    required ThemeData theme,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style:
                  theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAIInsightsCard(String insights, ThemeData theme) {
    return Card(
      elevation: 2,
      color: theme.colorScheme.primaryContainer.withOpacity(0.3),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.psychology, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  '✨ AI Insights',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              insights,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPerformanceTrendChart(
      LearningAnalytics analytics, ThemeData theme) {
    if (analytics.examScores.isEmpty) {
      return SizedBox.shrink();
    }

    // Sort scores by date
    final sortedScores = List<ExamScore>.from(analytics.examScores)
      ..sort((a, b) => a.date.compareTo(b.date));

    // Take last 10 exams
    final recentScores = sortedScores.length > 10
        ? sortedScores.sublist(sortedScores.length - 10)
        : sortedScores;

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📈 Performance Trend',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(show: true, drawVerticalLine: false),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text('${value.toInt()}%',
                              style: TextStyle(fontSize: 10));
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 30,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 &&
                              value.toInt() < recentScores.length) {
                            return Text('${value.toInt() + 1}',
                                style: TextStyle(fontSize: 10));
                          }
                          return Text('');
                        },
                      ),
                    ),
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: true),
                  minY: 0,
                  maxY: 100,
                  lineBarsData: [
                    LineChartBarData(
                      spots: recentScores.asMap().entries.map((entry) {
                        final percentage =
                            (entry.value.score / entry.value.maxScore) * 100;
                        return FlSpot(entry.key.toDouble(), percentage);
                      }).toList(),
                      isCurved: true,
                      color: theme.colorScheme.primary,
                      barWidth: 3,
                      dotData: FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: theme.colorScheme.primary.withOpacity(0.2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubjectMasteryChart(
      LearningAnalytics analytics, ThemeData theme) {
    if (analytics.topicMastery.isEmpty) {
      return SizedBox.shrink();
    }

    final subjects = analytics.topicMastery.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📚 Subject Mastery',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 250,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: 100,
                  barGroups: subjects.asMap().entries.map((entry) {
                    final index = entry.key;
                    final subject = entry.value;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: subject.value,
                          color: _getMasteryColor(subject.value),
                          width: 20,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text('${value.toInt()}%',
                              style: TextStyle(fontSize: 10));
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          if (value.toInt() >= 0 &&
                              value.toInt() < subjects.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                subjects[value.toInt()].key,
                                style: TextStyle(fontSize: 10),
                                textAlign: TextAlign.center,
                              ),
                            );
                          }
                          return Text('');
                        },
                      ),
                    ),
                    topTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(show: true, drawVerticalLine: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentExamsSection(
      LearningAnalytics analytics, ThemeData theme) {
    if (analytics.examScores.isEmpty) {
      return SizedBox.shrink();
    }

    final recentExams = List<ExamScore>.from(analytics.examScores)
      ..sort((a, b) => b.date.compareTo(a.date));
    final displayExams = recentExams.take(5).toList();

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📝 Recent Exams',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...displayExams.map((exam) => _buildExamScoreTile(exam, theme)),
          ],
        ),
      ),
    );
  }

  Widget _buildExamScoreTile(ExamScore exam, ThemeData theme) {
    final percentage = (exam.score / exam.maxScore) * 100;
    final color = _getPerformanceColor(percentage);

    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exam.examTitle,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                ),
                Text(
                  '${exam.subject} • ${_formatDate(exam.date)}',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: Colors.grey[600]),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== WEAK SPOTS TAB ====================

  Widget _buildWeakSpotsTab() {
    final theme = Theme.of(context);

    if (_weakSpots.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            Text(
              'No Weak Spots Detected!',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Great job! Keep up the good work.',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    // Sort by priority
    final sortedWeakSpots = List<WeakSpotAnalysis>.from(_weakSpots)
      ..sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: sortedWeakSpots.length,
        itemBuilder: (context, index) {
          return _buildWeakSpotCard(sortedWeakSpots[index], theme);
        },
      ),
    );
  }

  Widget _buildWeakSpotCard(WeakSpotAnalysis weakSpot, ThemeData theme) {
    final severityColor = _getSeverityColor(weakSpot.severity);

    return Card(
      elevation: 2,
      margin: EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: severityColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    weakSpot.severity.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      color: severityColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    weakSpot.topic,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${weakSpot.masteryLevel.toStringAsFixed(0)}%',
                  style: TextStyle(
                    color: severityColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              weakSpot.subject,
              style:
                  theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
            if (weakSpot.indicators.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Indicators:',
                style: theme.textTheme.bodySmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              ...weakSpot.indicators.map((indicator) => Padding(
                    padding: EdgeInsets.only(left: 16, top: 4),
                    child: Row(
                      children: [
                        Icon(Icons.arrow_right,
                            size: 16, color: Colors.grey[600]),
                        const SizedBox(width: 4),
                        Expanded(
                            child: Text(indicator,
                                style: theme.textTheme.bodySmall)),
                      ],
                    ),
                  )),
            ],
            if (weakSpot.recommendations.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb,
                            size: 16, color: theme.colorScheme.primary),
                        const SizedBox(width: 4),
                        Text(
                          'AI Recommendations:',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    ...weakSpot.recommendations.map((rec) => Padding(
                          padding: EdgeInsets.only(left: 20, top: 4),
                          child:
                              Text('• $rec', style: theme.textTheme.bodySmall),
                        )),
                  ],
                ),
              ),
            ],
            if (weakSpot.estimatedStudyHoursNeeded > 0) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    'Estimated study time: ${weakSpot.estimatedStudyHoursNeeded.toStringAsFixed(1)} hours',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==================== PATTERNS TAB ====================

  Widget _buildPatternsTab() {
    final theme = Theme.of(context);

    if (_patterns.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.pattern, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No Patterns Detected',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Complete more study sessions to detect patterns',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: _patterns.length,
        itemBuilder: (context, index) {
          return _buildPatternCard(_patterns[index], theme);
        },
      ),
    );
  }

  Widget _buildPatternCard(StudyPattern pattern, ThemeData theme) {
    final impactColor = pattern.impact == 'positive'
        ? Colors.green
        : pattern.impact == 'negative'
            ? Colors.red
            : Colors.orange;

    // Parse icon string to IconData
    IconData patternIcon;
    switch (pattern.patternType) {
      case 'time_preference':
        patternIcon = Icons.access_time;
        break;
      case 'session_length':
        patternIcon = Icons.timelapse;
        break;
      case 'break_pattern':
        patternIcon = Icons.coffee;
        break;
      case 'subject_rotation':
        patternIcon = Icons.shuffle;
        break;
      default:
        patternIcon = Icons.pattern;
    }

    return Card(
      elevation: 2,
      margin: EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(patternIcon, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    pattern.patternType.replaceAll('_', ' ').toUpperCase(),
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                if (pattern.impact != null)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: impactColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      pattern.impact!.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        color: impactColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              pattern.description,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildPatternMetric('Strength',
                    '${pattern.strength.toStringAsFixed(0)}%', theme),
                const SizedBox(width: 16),
                _buildPatternMetric('Frequency', pattern.frequency, theme),
              ],
            ),
            if (pattern.recommendation != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.tips_and_updates,
                        size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pattern.recommendation!,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPatternMetric(String label, String value, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
        ),
        Text(
          value,
          style:
              theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  // ==================== PREDICTIONS TAB ====================

  Widget _buildPredictionsTab() {
    final theme = Theme.of(context);

    if (_prediction == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.trending_up, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'No Predictions Available',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Complete more exams to generate predictions',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAnalytics,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPredictionCard(_prediction!, theme),
            const SizedBox(height: 16),
            if (_prediction!.factors != null &&
                _prediction!.factors!.isNotEmpty)
              _buildFactorsCard(_prediction!, theme),
            const SizedBox(height: 16),
            if (_prediction!.recommendations != null &&
                _prediction!.recommendations!.isNotEmpty)
              _buildRecommendationsCard(_prediction!, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildPredictionCard(PredictionModel prediction, ThemeData theme) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.trending_up, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Performance Prediction',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildPredictionMetric(
                  'Predicted Score',
                  '${prediction.predictedValue.toStringAsFixed(1)}%',
                  theme,
                ),
                _buildPredictionMetric(
                  'Confidence',
                  '${prediction.confidence.toStringAsFixed(0)}%',
                  theme,
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: prediction.predictedValue / 100,
              backgroundColor: Colors.grey[300],
              color: _getPerformanceColor(prediction.predictedValue),
            ),
            const SizedBox(height: 8),
            Text(
              'Timeframe: ${prediction.timeframe.replaceAll('_', ' ')}',
              style:
                  theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
            if (prediction.achievementProbability != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.emoji_events, size: 16, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(
                    'Achievement Probability: ${prediction.achievementProbability!.toStringAsFixed(0)}%',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPredictionMetric(String label, String value, ThemeData theme) {
    return Column(
      children: [
        Text(
          value,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildFactorsCard(PredictionModel prediction, ThemeData theme) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Key Factors',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...prediction.factors!.map((factor) => Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, size: 16, color: Colors.green),
                      const SizedBox(width: 8),
                      Expanded(
                          child:
                              Text(factor, style: theme.textTheme.bodySmall)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendationsCard(
      PredictionModel prediction, ThemeData theme) {
    return Card(
      elevation: 2,
      color: theme.colorScheme.primaryContainer.withOpacity(0.3),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  '✨ AI Recommendations',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...prediction.recommendations!.map((rec) => Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: theme.textTheme.bodyMedium),
                      Expanded(
                          child: Text(rec, style: theme.textTheme.bodyMedium)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  // ==================== HELPER METHODS ====================

  Color _getPerformanceColor(double score) {
    if (score >= 85) return Colors.green;
    if (score >= 70) return Colors.blue;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  Color _getTrendColor(String trend) {
    if (trend == 'improving') return Colors.green;
    if (trend == 'declining') return Colors.red;
    return Colors.grey;
  }

  Color _getMasteryColor(double mastery) {
    if (mastery >= 85) return Colors.green;
    if (mastery >= 70) return Colors.blue;
    if (mastery >= 60) return Colors.orange;
    return Colors.red;
  }

  Color _getSeverityColor(String severity) {
    switch (severity) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.yellow[700]!;
      case 'low':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
