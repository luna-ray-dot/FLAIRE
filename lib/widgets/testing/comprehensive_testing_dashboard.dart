import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';
import 'navigation_testing.dart';
import 'dashboard_testing.dart';
import 'mobile_interactions_testing.dart';
import 'user_testing_framework.dart';
import '../analytics/ux_metrics_dashboard.dart';

/// Comprehensive Testing Dashboard
/// 
/// Provides a central hub for all UI/UX testing activities
class ComprehensiveTestingDashboard extends StatefulWidget {
  const ComprehensiveTestingDashboard({super.key});

  @override
  State<ComprehensiveTestingDashboard> createState() => _ComprehensiveTestingDashboardState();
}

class _ComprehensiveTestingDashboardState extends State<ComprehensiveTestingDashboard>
    with TickerProviderStateMixin {
  late TabController _tabController;
  List<UserTestSession> _allTestSessions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadTestData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTestData() async {
    final sessions = await UserTestingFramework.getTestSessions();
    setState(() {
      _allTestSessions = sessions;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'UI/UX Testing Dashboard',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadTestData,
            tooltip: 'Refresh Data',
          ),
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: () => _navigateToMetrics(),
            tooltip: 'View Metrics',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.navigation), text: 'Navigation'),
            Tab(icon: Icon(Icons.dashboard_customize), text: 'Dashboard'),
            Tab(icon: Icon(Icons.touch_app), text: 'Mobile'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                const NavigationTesting(),
                const DashboardTesting(),
                const MobileInteractionsTesting(),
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
          // Quick Stats
          _buildQuickStats(),
          
          const SizedBox(height: MobileFirstDesignSystem.spacingL),
          
          // Test Sessions Overview
          _buildTestSessionsOverview(),
          
          const SizedBox(height: MobileFirstDesignSystem.spacingL),
          
          // Quick Actions
          _buildQuickActions(),
          
          const SizedBox(height: MobileFirstDesignSystem.spacingL),
          
          // Recent Results
          _buildRecentResults(),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    final totalSessions = _allTestSessions.length;
    final totalResults = _allTestSessions.fold<int>(0, (sum, session) => sum + session.results.length);
    final completedTasks = _allTestSessions.fold<int>(0, (sum, session) => 
        sum + session.results.where((r) => r.completed).length);
    final averageCompletionRate = totalResults > 0 ? (completedTasks / totalResults * 100).toInt() : 0;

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
            'Testing Overview',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Total Sessions',
                  totalSessions.toString(),
                  Icons.psychology,
                  AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: _buildStatCard(
                  'Total Tasks',
                  totalResults.toString(),
                  Icons.assignment,
                  AppTheme.secondaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Completed Tasks',
                  completedTasks.toString(),
                  Icons.check_circle,
                  AppTheme.successColor,
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: _buildStatCard(
                  'Completion Rate',
                  '$averageCompletionRate%',
                  Icons.trending_up,
                  AppTheme.accentColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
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
      ),
    );
  }

  Widget _buildTestSessionsOverview() {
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Test Sessions',
                style: MobileFirstTypography.headlineMedium.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              TextButton(
                onPressed: _loadTestData,
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          if (_allTestSessions.isEmpty)
            const Center(
              child: Text('No test sessions found'),
            )
          else
            ..._allTestSessions.take(5).map((session) => _buildSessionItem(session)),
        ],
      ),
    );
  }

  Widget _buildSessionItem(UserTestSession session) {
    final completedTasks = session.results.where((r) => r.completed).length;
    final totalTasks = session.results.length;
    final completionRate = totalTasks > 0 ? (completedTasks / totalTasks * 100).toInt() : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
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
                const SizedBox(height: 4),
                Text(
                  session.testDescription,
                  style: MobileFirstTypography.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$completionRate%',
                style: MobileFirstTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: completionRate >= 80 ? AppTheme.successColor : 
                         completionRate >= 60 ? AppTheme.primaryColor : AppTheme.errorColor,
                ),
              ),
              Text(
                '$completedTasks/$totalTasks',
                style: MobileFirstTypography.bodySmall.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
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
            'Quick Actions',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildActionCard(
                  'Start Navigation Test',
                  Icons.navigation,
                  AppTheme.primaryColor,
                  () => _startNavigationTest(),
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: _buildActionCard(
                  'Start Dashboard Test',
                  Icons.dashboard,
                  AppTheme.secondaryColor,
                  () => _startDashboardTest(),
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildActionCard(
                  'Start Mobile Test',
                  Icons.touch_app,
                  AppTheme.accentColor,
                  () => _startMobileTest(),
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: _buildActionCard(
                  'View Metrics',
                  Icons.analytics,
                  AppTheme.successColor,
                  () => _navigateToMetrics(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(String title, IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: MobileFirstDesignSystem.spacingS),
            Text(
              title,
              style: MobileFirstTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentResults() {
    final recentResults = _allTestSessions
        .expand((session) => session.results)
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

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
          if (recentResults.isEmpty)
            const Center(
              child: Text('No test results found'),
            )
          else
            ...recentResults.take(5).map((result) => _buildResultItem(result)),
        ],
      ),
    );
  }

  Widget _buildResultItem(UserTestResult result) {
    return Container(
      margin: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: result.completed
            ? AppTheme.successColor.withValues(alpha: 0.1)
            : AppTheme.errorColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        border: Border.all(
          color: result.completed
              ? AppTheme.successColor.withValues(alpha: 0.3)
              : AppTheme.errorColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            result.completed ? Icons.check_circle : Icons.error,
            color: result.completed ? AppTheme.successColor : AppTheme.errorColor,
            size: 20,
          ),
          const SizedBox(width: MobileFirstDesignSystem.spacingS),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.taskName,
                  style: MobileFirstTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Difficulty: ${result.difficultyRating}/5 • Time: ${result.timeToComplete}s',
                  style: MobileFirstTypography.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formatDate(result.timestamp),
            style: MobileFirstTypography.bodySmall.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  void _startNavigationTest() {
    _tabController.animateTo(1);
    HapticFeedback.mediumImpact();
  }

  void _startDashboardTest() {
    _tabController.animateTo(2);
    HapticFeedback.mediumImpact();
  }

  void _startMobileTest() {
    _tabController.animateTo(3);
    HapticFeedback.mediumImpact();
  }

  void _navigateToMetrics() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const UXMetricsDashboard(),
      ),
    );
    HapticFeedback.lightImpact();
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
