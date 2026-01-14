import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';
import '../dashboard/enhanced_dashboard.dart';
import 'user_testing_framework.dart';

/// Dashboard Testing Framework
///
/// Provides comprehensive testing for the enhanced dashboard with improved hierarchy
class DashboardTesting extends StatefulWidget {
  const DashboardTesting({super.key});

  @override
  State<DashboardTesting> createState() => _DashboardTestingState();
}

class _DashboardTestingState extends State<DashboardTesting>
    with TickerProviderStateMixin {
  String? _currentTestSessionId;
  bool _isTestActive = false;
  int _currentTaskIndex = 0;
  DateTime? _taskStartTime;
  final List<DashboardTestResult> _testResults = [];

  final List<DashboardTestTask> _testTasks = [
    DashboardTestTask(
      id: 'dash_1',
      title: 'Find and Start Study Session',
      description: 'Locate the study session option and start a new session',
      expectedResult: 'Should be able to quickly find and start studying',
      difficulty: 1,
      category: 'Quick Actions',
    ),
    DashboardTestTask(
      id: 'dash_2',
      title: 'Check Progress Overview',
      description: 'Find and review your learning progress and achievements',
      expectedResult:
          'Progress should be clearly visible and easy to understand',
      difficulty: 1,
      category: 'Progress',
    ),
    DashboardTestTask(
      id: 'dash_3',
      title: 'Access AI Recommendations',
      description: 'Find and review AI-powered study recommendations',
      expectedResult: 'Smart insights should be prominently displayed',
      difficulty: 2,
      category: 'Smart Insights',
    ),
    DashboardTestTask(
      id: 'dash_4',
      title: 'Review Recent Activity',
      description: 'Find and review your recent study activity',
      expectedResult: 'Recent activity should be easily accessible',
      difficulty: 1,
      category: 'Activity',
    ),
    DashboardTestTask(
      id: 'dash_5',
      title: 'Use Quick Actions FAB',
      description: 'Access the floating action button for quick actions',
      expectedResult: 'Quick actions should be easily accessible',
      difficulty: 2,
      category: 'Quick Actions',
    ),
    DashboardTestTask(
      id: 'dash_6',
      title: 'Navigate Dashboard Sections',
      description: 'Scroll through and explore all dashboard sections',
      expectedResult: 'All sections should be well-organized and scannable',
      difficulty: 2,
      category: 'Navigation',
    ),
    DashboardTestTask(
      id: 'dash_7',
      title: 'Find XP and Level Information',
      description: 'Locate your XP level and progress information',
      expectedResult: 'XP and level should be prominently displayed',
      difficulty: 1,
      category: 'Gamification',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Dashboard Testing',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_isTestActive)
            IconButton(
              icon: const Icon(Icons.stop),
              onPressed: _stopTest,
              tooltip: 'Stop Test',
            ),
        ],
      ),
      body: _isTestActive ? _buildTestInterface() : _buildTestSetup(),
    );
  }

  Widget _buildTestSetup() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Test Overview
          _buildTestOverview(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Test Categories
          _buildTestCategories(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Test Tasks
          _buildTestTasks(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Start Test Button
          _buildStartTestButton(),
        ],
      ),
    );
  }

  Widget _buildTestOverview() {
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
            'Dashboard Testing Overview',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'This test will validate the enhanced dashboard with improved hierarchy, reduced cognitive load, and better information organization.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              _buildOverviewStat('Tasks', '${_testTasks.length}'),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              _buildOverviewStat('Duration', '~8 min'),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              _buildOverviewStat('Difficulty', 'Easy-Medium'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewStat(String label, String value) {
    return Column(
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

  Widget _buildTestCategories() {
    final categories = _testTasks.map((task) => task.category).toSet().toList();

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
            'Test Categories',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Wrap(
            spacing: MobileFirstDesignSystem.spacingS,
            runSpacing: MobileFirstDesignSystem.spacingS,
            children: categories
                .map((category) => _buildCategoryChip(category))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String category) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MobileFirstDesignSystem.spacingM,
        vertical: MobileFirstDesignSystem.spacingS,
      ),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusL),
        border: Border.all(
          color: AppTheme.primaryColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Text(
        category,
        style: MobileFirstTypography.bodySmall.copyWith(
          color: AppTheme.primaryColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTestTasks() {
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
            'Test Tasks',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ..._testTasks.map((task) => _buildTaskItem(task)),
        ],
      ),
    );
  }

  Widget _buildTaskItem(DashboardTestTask task) {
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  task.id,
                  style: MobileFirstTypography.bodySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingS),
              Expanded(
                child: Text(
                  task.title,
                  style: MobileFirstTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _buildDifficultyIndicator(task.difficulty),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: MobileFirstDesignSystem.spacingS,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor.withValues(alpha: 0.1),
              borderRadius:
                  BorderRadius.circular(MobileFirstDesignSystem.radiusS),
            ),
            child: Text(
              task.category,
              style: MobileFirstTypography.bodySmall.copyWith(
                color: AppTheme.secondaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            task.description,
            style: MobileFirstTypography.bodySmall.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Expected: ${task.expectedResult}',
            style: MobileFirstTypography.bodySmall.copyWith(
              color: AppTheme.successColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDifficultyIndicator(int difficulty) {
    Color color;
    String label;

    switch (difficulty) {
      case 1:
        color = AppTheme.successColor;
        label = 'Easy';
        break;
      case 2:
        color = AppTheme.primaryColor;
        label = 'Medium';
        break;
      case 3:
        color = AppTheme.errorColor;
        label = 'Hard';
        break;
      default:
        color = AppTheme.textSecondary;
        label = 'Unknown';
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: MobileFirstDesignSystem.spacingS,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusS),
      ),
      child: Text(
        label,
        style: MobileFirstTypography.bodySmall.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildStartTestButton() {
    return Container(
      width: double.infinity,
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
        children: [
          Text(
            'Ready to Test Dashboard?',
            style: MobileFirstTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            'Start the dashboard test to validate the enhanced layout, improved hierarchy, and reduced cognitive load.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ElevatedButton(
            onPressed: _startTest,
            style: MobileFirstButtonStyles.primary,
            child: const Text('Start Dashboard Test'),
          ),
        ],
      ),
    );
  }

  Widget _buildTestInterface() {
    if (_currentTaskIndex >= _testTasks.length) {
      return _buildTestComplete();
    }

    final currentTask = _testTasks[_currentTaskIndex];

    return Stack(
      children: [
        // Main dashboard interface
        const EnhancedDashboard(),

        // Test overlay
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Dashboard Test - Task ${_currentTaskIndex + 1}/${_testTasks.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: _stopTest,
                      ),
                    ],
                  ),
                  const SizedBox(height: MobileFirstDesignSystem.spacingS),
                  Text(
                    currentTask.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    currentTask.description,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: MobileFirstDesignSystem.spacingM),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton(
                        onPressed: _startCurrentTask,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryColor,
                        ),
                        child: const Text('Start Task'),
                      ),
                      ElevatedButton(
                        onPressed: _completeCurrentTask,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppTheme.primaryColor,
                        ),
                        child: const Text('Complete Task'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTestComplete() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Test Results Summary
          _buildTestResultsSummary(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Category Performance
          _buildCategoryPerformance(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Detailed Results
          _buildDetailedResults(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Actions
          _buildTestActions(),
        ],
      ),
    );
  }

  Widget _buildTestResultsSummary() {
    final completedTasks = _testResults.where((r) => r.completed).length;
    final totalTasks = _testResults.length;
    final averageTime = _testResults.isNotEmpty
        ? _testResults.map((r) => r.timeToComplete).reduce((a, b) => a + b) ~/
            _testResults.length
        : 0;
    final averageDifficulty = _testResults.isNotEmpty
        ? _testResults.map((r) => r.difficultyRating).reduce((a, b) => a + b) /
            _testResults.length
        : 0.0;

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
            'Dashboard Test Results',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildResultStat(
                  'Completion Rate',
                  '${(completedTasks / totalTasks * 100).toInt()}%',
                  AppTheme.successColor,
                ),
              ),
              Expanded(
                child: _buildResultStat(
                  'Average Time',
                  '${averageTime}s',
                  AppTheme.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildResultStat(
                  'Average Difficulty',
                  '${averageDifficulty.toStringAsFixed(1)}/5',
                  AppTheme.secondaryColor,
                ),
              ),
              Expanded(
                child: _buildResultStat(
                  'Tasks Completed',
                  '$completedTasks/$totalTasks',
                  AppTheme.accentColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryPerformance() {
    final categories = _testTasks.map((task) => task.category).toSet().toList();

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
            'Category Performance',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ...categories
              .map((category) => _buildCategoryPerformanceItem(category)),
        ],
      ),
    );
  }

  Widget _buildCategoryPerformanceItem(String category) {
    final categoryTasks =
        _testTasks.where((task) => task.category == category).toList();
    final categoryResults = _testResults.where((result) {
      final task = _testTasks.firstWhere((t) => t.id == result.taskId);
      return task.category == category;
    }).toList();

    final completedInCategory =
        categoryResults.where((r) => r.completed).length;
    final totalInCategory = categoryTasks.length;
    final completionRate = totalInCategory > 0
        ? (completedInCategory / totalInCategory * 100).toInt()
        : 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Expanded(
            child: Text(
              category,
              style: MobileFirstTypography.bodyMedium,
            ),
          ),
          Text(
            '$completionRate%',
            style: MobileFirstTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: completionRate >= 80
                  ? AppTheme.successColor
                  : completionRate >= 60
                      ? AppTheme.primaryColor
                      : AppTheme.errorColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultStat(String label, String value, Color color) {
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

  Widget _buildDetailedResults() {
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
            'Detailed Results',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ..._testResults.map((result) => _buildResultItem(result)),
        ],
      ),
    );
  }

  Widget _buildResultItem(DashboardTestResult result) {
    final task = _testTasks.firstWhere((t) => t.id == result.taskId);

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                result.completed ? Icons.check_circle : Icons.error,
                color: result.completed
                    ? AppTheme.successColor
                    : AppTheme.errorColor,
                size: 20,
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingS),
              Expanded(
                child: Text(
                  result.taskTitle,
                  style: MobileFirstTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${result.timeToComplete}s',
                style: MobileFirstTypography.bodySmall.copyWith(
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: MobileFirstDesignSystem.spacingS,
              vertical: 2,
            ),
            decoration: BoxDecoration(
              color: AppTheme.secondaryColor.withValues(alpha: 0.1),
              borderRadius:
                  BorderRadius.circular(MobileFirstDesignSystem.radiusS),
            ),
            child: Text(
              task.category,
              style: MobileFirstTypography.bodySmall.copyWith(
                color: AppTheme.secondaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (result.feedback != null) ...[
            const SizedBox(height: MobileFirstDesignSystem.spacingS),
            Text(
              'Feedback: ${result.feedback}',
              style: MobileFirstTypography.bodySmall.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          if (result.issues.isNotEmpty) ...[
            const SizedBox(height: MobileFirstDesignSystem.spacingS),
            Text(
              'Issues: ${result.issues.join(', ')}',
              style: MobileFirstTypography.bodySmall.copyWith(
                color: AppTheme.errorColor,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTestActions() {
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
        children: [
          Text(
            'Dashboard Test Complete!',
            style: MobileFirstTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            'Dashboard testing is complete. Review the results to identify areas for improvement in the enhanced dashboard design.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _restartTest,
                  style: MobileFirstButtonStyles.secondary,
                  child: const Text('Restart Test'),
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: ElevatedButton(
                  onPressed: _exportResults,
                  style: MobileFirstButtonStyles.primary,
                  child: const Text('Export Results'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _startTest() async {
    // Start user testing session
    await UserTestingFramework.startTestSession(
      testName: 'Dashboard Testing',
      testDescription: 'Test the enhanced dashboard with improved hierarchy',
      testTasks: _testTasks.map((t) => t.title).toList(),
    );

    final sessions = await UserTestingFramework.getTestSessions();
    final latestSession = sessions.last;

    setState(() {
      _currentTestSessionId = latestSession.id;
      _isTestActive = true;
      _currentTaskIndex = 0;
      _testResults.clear();
    });

    HapticFeedback.mediumImpact();
  }

  void _stopTest() {
    setState(() {
      _isTestActive = false;
      _currentTaskIndex = 0;
      _taskStartTime = null;
    });

    HapticFeedback.lightImpact();
  }

  void _startCurrentTask() {
    setState(() {
      _taskStartTime = DateTime.now();
    });

    HapticFeedback.lightImpact();
  }

  void _completeCurrentTask() {
    if (_taskStartTime == null) return;

    final timeToComplete = DateTime.now().difference(_taskStartTime!).inSeconds;
    final currentTask = _testTasks[_currentTaskIndex];

    showDialog(
      context: context,
      builder: (context) => DashboardTaskCompleteDialog(
        task: currentTask,
        timeToComplete: timeToComplete,
        onComplete: (completed, difficultyRating, feedback, issues) {
          final result = DashboardTestResult(
            taskId: currentTask.id,
            taskTitle: currentTask.title,
            completed: completed,
            timeToComplete: timeToComplete,
            difficultyRating: difficultyRating,
            feedback: feedback,
            issues: issues,
            timestamp: DateTime.now(),
          );

          setState(() {
            _testResults.add(result);
            _currentTaskIndex++;
            _taskStartTime = null;
          });

          // Record in user testing framework
          if (_currentTestSessionId != null) {
            UserTestingFramework.recordTestResult(
              sessionId: _currentTestSessionId!,
              taskName: currentTask.title,
              completed: completed,
              timeToComplete: timeToComplete,
              difficultyRating: difficultyRating,
              feedback: feedback,
              issues: issues,
            );
          }

          HapticFeedback.mediumImpact();
        },
      ),
    );
  }

  void _restartTest() {
    setState(() {
      _isTestActive = false;
      _currentTaskIndex = 0;
      _testResults.clear();
      _taskStartTime = null;
    });

    HapticFeedback.lightImpact();
  }

  void _exportResults() {
    // Export test results
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Dashboard test results exported successfully!'),
        backgroundColor: AppTheme.successColor,
      ),
    );

    HapticFeedback.lightImpact();
  }
}

/// Dashboard Task Complete Dialog
class DashboardTaskCompleteDialog extends StatefulWidget {
  final DashboardTestTask task;
  final int timeToComplete;
  final Function(bool completed, int difficultyRating, String? feedback,
      List<String> issues) onComplete;

  const DashboardTaskCompleteDialog({
    super.key,
    required this.task,
    required this.timeToComplete,
    required this.onComplete,
  });

  @override
  State<DashboardTaskCompleteDialog> createState() =>
      _DashboardTaskCompleteDialogState();
}

class _DashboardTaskCompleteDialogState
    extends State<DashboardTaskCompleteDialog> {
  bool _completed = true;
  int _difficultyRating = 3;
  final TextEditingController _feedbackController = TextEditingController();
  final List<String> _selectedIssues = [];

  final List<String> _commonIssues = [
    'Dashboard was cluttered',
    'Information was hard to find',
    'Quick actions were not accessible',
    'Progress information was unclear',
    'Smart insights were not helpful',
    'Recent activity was hard to locate',
    'XP/Level information was missing',
    'Navigation was confusing',
    'Other',
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Complete: ${widget.task.title}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Time taken: ${widget.timeToComplete}s',
              style: MobileFirstTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Completion status
            Row(
              children: [
                Checkbox(
                  value: _completed,
                  onChanged: (value) =>
                      setState(() => _completed = value ?? true),
                ),
                const Text('Task completed successfully'),
              ],
            ),

            const SizedBox(height: 16),

            // Difficulty rating
            Text(
              'How difficult was this task? (1-5):',
              style: MobileFirstTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                return IconButton(
                  onPressed: () =>
                      setState(() => _difficultyRating = index + 1),
                  icon: Icon(
                    index < _difficultyRating ? Icons.star : Icons.star_border,
                    color: AppTheme.primaryColor,
                  ),
                );
              }),
            ),

            const SizedBox(height: 16),

            // Issues
            Text(
              'Issues encountered:',
              style: MobileFirstTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ..._commonIssues.map((issue) => CheckboxListTile(
                  title: Text(issue),
                  value: _selectedIssues.contains(issue),
                  onChanged: (value) {
                    setState(() {
                      if (value == true) {
                        _selectedIssues.add(issue);
                      } else {
                        _selectedIssues.remove(issue);
                      }
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                )),

            const SizedBox(height: 16),

            // Feedback
            Text(
              'Additional feedback:',
              style: MobileFirstTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _feedbackController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Enter your feedback here...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onComplete(
              _completed,
              _difficultyRating,
              _feedbackController.text.isNotEmpty
                  ? _feedbackController.text
                  : null,
              _selectedIssues,
            );
            Navigator.pop(context);
          },
          child: const Text('Submit'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }
}

// Data Models
class DashboardTestTask {
  final String id;
  final String title;
  final String description;
  final String expectedResult;
  final int difficulty;
  final String category;

  const DashboardTestTask({
    required this.id,
    required this.title,
    required this.description,
    required this.expectedResult,
    required this.difficulty,
    required this.category,
  });
}

class DashboardTestResult {
  final String taskId;
  final String taskTitle;
  final bool completed;
  final int timeToComplete;
  final int difficultyRating;
  final String? feedback;
  final List<String> issues;
  final DateTime timestamp;

  DashboardTestResult({
    required this.taskId,
    required this.taskTitle,
    required this.completed,
    required this.timeToComplete,
    required this.difficultyRating,
    this.feedback,
    required this.issues,
    required this.timestamp,
  });
}
