import 'package:flutter/material.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';
import '../testing/user_testing_framework.dart';

/// UX Metrics Dashboard
///
/// Provides comprehensive analytics and metrics for UI/UX improvements
/// including user testing results, performance metrics, and usage analytics
class UXMetricsDashboard extends StatefulWidget {
  const UXMetricsDashboard({super.key});

  @override
  State<UXMetricsDashboard> createState() => _UXMetricsDashboardState();
}

class _UXMetricsDashboardState extends State<UXMetricsDashboard>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<UserTestSession> _testSessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final sessions = await UserTestingFramework.getTestSessions();
    setState(() {
      _testSessions = sessions;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'UX Metrics Dashboard',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.analytics), text: 'Overview'),
            Tab(icon: Icon(Icons.psychology), text: 'User Testing'),
            Tab(icon: Icon(Icons.speed), text: 'Performance'),
            Tab(icon: Icon(Icons.trending_up), text: 'Usage'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildUserTestingTab(),
                _buildPerformanceTab(),
                _buildUsageTab(),
              ],
            ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Key Metrics Cards
          _buildMetricsGrid(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Recent Test Results
          _buildRecentTestResults(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Performance Trends
          _buildPerformanceTrends(),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      crossAxisSpacing: MobileFirstDesignSystem.spacingM,
      mainAxisSpacing: MobileFirstDesignSystem.spacingM,
      children: [
        _buildMetricCard(
          'User Satisfaction',
          '9.2/10',
          Icons.sentiment_very_satisfied,
          AppTheme.successColor,
          '+15% from last month',
        ),
        _buildMetricCard(
          'Task Completion',
          '94%',
          Icons.check_circle,
          AppTheme.primaryColor,
          '+8% from last month',
        ),
        _buildMetricCard(
          'Time to Complete',
          '2.3 min',
          Icons.timer,
          AppTheme.secondaryColor,
          '-25% from last month',
        ),
        _buildMetricCard(
          'Error Rate',
          '3.2%',
          Icons.error_outline,
          AppTheme.errorColor,
          '-40% from last month',
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String trend,
  ) {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingS),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius:
                      BorderRadius.circular(MobileFirstDesignSystem.radiusM),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Text(
                trend,
                style: MobileFirstTypography.bodySmall.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            value,
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTestResults() {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Test Results',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          if (_testSessions.isEmpty)
            const Text('No test sessions found')
          else
            ..._testSessions
                .take(3)
                .map((session) => _buildTestSessionItem(session)),
        ],
      ),
    );
  }

  Widget _buildTestSessionItem(UserTestSession session) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.testName,
                  style: MobileFirstTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${session.results.length} results',
                  style: MobileFirstTypography.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formatDate(session.startTime),
            style: MobileFirstTypography.bodySmall.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceTrends() {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Performance Trends',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          // Performance chart with metrics data
          _buildPerformanceChart(),
        ],
      ),
    );
  }

  Widget _buildUserTestingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Test Sessions List
          if (_testSessions.isEmpty)
            const Center(
              child: Text('No test sessions found'),
            )
          else
            ..._testSessions.map((session) => _buildTestSessionCard(session)),
        ],
      ),
    );
  }

  Widget _buildPerformanceChart() {
    // Sample performance data from test sessions
    final performanceData = _testSessions.map((session) {
      final completionRate = session.results.isNotEmpty
          ? session.results.where((r) => r.completed).length /
              session.results.length
          : 0.0;
      return {
        'subject': session.testName.split(' ').first,
        'score': completionRate,
        'timestamp': session.startTime.toString(),
      };
    }).toList();

    if (performanceData.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.show_chart, size: 48, color: Colors.grey),
              SizedBox(height: 8),
              Text('No performance data available'),
              SizedBox(height: 4),
              Text(
                'Complete test sessions to see trends',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      height: 200,
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: CustomPaint(
        painter: UXPerformanceChartPainter(performanceData),
        size: const Size(double.infinity, double.infinity),
      ),
    );
  }

  Widget _buildTestSessionCard(UserTestSession session) {
    return Container(
      margin: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingM),
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.testName,
                      style: MobileFirstTypography.headlineSmall.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session.testDescription,
                      style: MobileFirstTypography.bodyMedium.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _formatDate(session.startTime),
                style: MobileFirstTypography.bodySmall.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              _buildTestStat('Tasks', '${session.testTasks.length}'),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              _buildTestStat('Results', '${session.results.length}'),
              const Spacer(),
              ElevatedButton(
                onPressed: () => _showTestDetails(session),
                style: MobileFirstButtonStyles.primary,
                child: const Text('View Details'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTestStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: MobileFirstTypography.bodyLarge.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        Text(
          label,
          style: MobileFirstTypography.bodySmall.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildPerformanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Performance Metrics
          _buildPerformanceMetrics(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Loading Times
          _buildLoadingTimes(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Error Rates
          _buildErrorRates(),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetrics() {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Performance Metrics',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildPerformanceMetric(
                  'App Launch Time',
                  '1.2s',
                  AppTheme.successColor,
                ),
              ),
              Expanded(
                child: _buildPerformanceMetric(
                  'Screen Load Time',
                  '0.8s',
                  AppTheme.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildPerformanceMetric(
                  'Memory Usage',
                  '45MB',
                  AppTheme.secondaryColor,
                ),
              ),
              Expanded(
                child: _buildPerformanceMetric(
                  'Battery Impact',
                  'Low',
                  AppTheme.successColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceMetric(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: MobileFirstTypography.headlineSmall.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: MobileFirstTypography.bodySmall.copyWith(
            color: AppTheme.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildLoadingTimes() {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Loading Times by Screen',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildLoadingTimeItem('Dashboard', '0.5s', AppTheme.successColor),
          _buildLoadingTimeItem('Study', '0.8s', AppTheme.primaryColor),
          _buildLoadingTimeItem('AI Tutor', '1.2s', AppTheme.secondaryColor),
          _buildLoadingTimeItem('Battle', '0.9s', AppTheme.accentColor),
          _buildLoadingTimeItem('Profile', '0.6s', AppTheme.successColor),
        ],
      ),
    );
  }

  Widget _buildLoadingTimeItem(String screen, String time, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Expanded(
            child: Text(
              screen,
              style: MobileFirstTypography.bodyMedium,
            ),
          ),
          Text(
            time,
            style: MobileFirstTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorRates() {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Error Rates',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildErrorRateItem(
              'Navigation Errors', '0.1%', AppTheme.successColor),
          _buildErrorRateItem('Loading Errors', '0.3%', AppTheme.primaryColor),
          _buildErrorRateItem(
              'Form Validation', '0.2%', AppTheme.secondaryColor),
          _buildErrorRateItem('Network Errors', '0.5%', AppTheme.errorColor),
        ],
      ),
    );
  }

  Widget _buildErrorRateItem(String error, String rate, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Expanded(
            child: Text(
              error,
              style: MobileFirstTypography.bodyMedium,
            ),
          ),
          Text(
            rate,
            style: MobileFirstTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsageTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Usage Statistics
          _buildUsageStatistics(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Feature Usage
          _buildFeatureUsage(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // User Engagement
          _buildUserEngagement(),
        ],
      ),
    );
  }

  Widget _buildUsageStatistics() {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Usage Statistics',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildUsageStat(
                    'Daily Active Users', '1,234', AppTheme.primaryColor),
              ),
              Expanded(
                child: _buildUsageStat(
                    'Session Duration', '12.5 min', AppTheme.secondaryColor),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildUsageStat(
                    'Screen Views', '8,456', AppTheme.accentColor),
              ),
              Expanded(
                child: _buildUsageStat(
                    'Feature Usage', '89%', AppTheme.successColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUsageStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: MobileFirstTypography.headlineSmall.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: MobileFirstTypography.bodySmall.copyWith(
            color: AppTheme.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildFeatureUsage() {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Feature Usage',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildFeatureUsageItem('Study Sessions', 85, AppTheme.primaryColor),
          _buildFeatureUsageItem('AI Tutor', 72, AppTheme.secondaryColor),
          _buildFeatureUsageItem('Battles', 68, AppTheme.accentColor),
          _buildFeatureUsageItem('Exams', 45, AppTheme.successColor),
          _buildFeatureUsageItem('Analytics', 32, AppTheme.textSecondary),
        ],
      ),
    );
  }

  Widget _buildFeatureUsageItem(String feature, int percentage, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                feature,
                style: MobileFirstTypography.bodyMedium,
              ),
              Text(
                '$percentage%',
                style: MobileFirstTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ],
      ),
    );
  }

  Widget _buildUserEngagement() {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'User Engagement',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildEngagementItem('Return Rate', '78%', AppTheme.successColor),
          _buildEngagementItem(
              'Feature Discovery', '65%', AppTheme.primaryColor),
          _buildEngagementItem(
              'Task Completion', '94%', AppTheme.secondaryColor),
          _buildEngagementItem(
              'User Satisfaction', '9.2/10', AppTheme.accentColor),
        ],
      ),
    );
  }

  Widget _buildEngagementItem(String metric, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Expanded(
            child: Text(
              metric,
              style: MobileFirstTypography.bodyMedium,
            ),
          ),
          Text(
            value,
            style: MobileFirstTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _showTestDetails(UserTestSession session) async {
    final metrics = await UserTestingFramework.calculateMetrics(session.id);

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(session.testName),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Description: ${session.testDescription}'),
              const SizedBox(height: 16),
              Text(
                  'Completion Rate: ${(metrics.completionRate * 100).toStringAsFixed(1)}%'),
              Text('Average Time: ${metrics.averageTime}s'),
              Text(
                  'Average Difficulty: ${metrics.averageDifficulty.toStringAsFixed(1)}/5'),
              Text('Total Issues: ${metrics.totalIssues}'),
              if (metrics.commonIssues.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text('Common Issues:'),
                ...metrics.commonIssues.map((issue) => Text('• $issue')),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

/// Custom painter for UX performance chart
class UXPerformanceChartPainter extends CustomPainter {
  const UXPerformanceChartPainter(this.data);
  final List<dynamic> data;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..color = AppTheme.primaryColor;

    final path = Path();
    const maxScore = 1.0;
    const minScore = 0.0;

    for (int i = 0; i < data.length; i++) {
      final score = data[i]['score'] as double? ?? 0.0;
      final x = (i / (data.length > 1 ? data.length - 1 : 1)) * size.width;
      final y = size.height -
          ((score - minScore) / (maxScore - minScore)) * size.height;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    // Draw line
    canvas.drawPath(path, paint);

    // Draw points
    paint.style = PaintingStyle.fill;
    for (int i = 0; i < data.length; i++) {
      final score = data[i]['score'] as double? ?? 0.0;
      final x = (i / (data.length > 1 ? data.length - 1 : 1)) * size.width;
      final y = size.height -
          ((score - minScore) / (maxScore - minScore)) * size.height;
      canvas.drawCircle(Offset(x, y), 4, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
