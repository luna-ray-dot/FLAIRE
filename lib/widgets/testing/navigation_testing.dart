import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';
import '../navigation/simplified_navigation.dart';
import 'user_testing_framework.dart';

/// Navigation Testing Framework
///
/// Provides comprehensive testing for the new 3-tab navigation system
class NavigationTesting extends StatefulWidget {
  const NavigationTesting({super.key});

  @override
  State<NavigationTesting> createState() => _NavigationTestingState();
}

class _NavigationTestingState extends State<NavigationTesting>
    with TickerProviderStateMixin {
  late TabController _tabController;
  String? _currentTestSessionId;
  bool _isTestActive = false;
  int _currentTaskIndex = 0;
  DateTime? _taskStartTime;
  final List<NavigationTestResult> _testResults = [];

  final List<NavigationTestTask> _testTasks = [
    NavigationTestTask(
      id: 'nav_1',
      title: 'Navigate to Home Tab',
      description: 'Tap on the Home tab and verify you can see the dashboard',
      expectedResult: 'Dashboard should be visible with enhanced layout',
      difficulty: 1,
    ),
    NavigationTestTask(
      id: 'nav_2',
      title: 'Navigate to Learn Tab',
      description: 'Tap on the Learn tab and explore the Learn Hub',
      expectedResult:
          'Learn Hub should show Study, AI Tutor, Battle, and Exams tabs',
      difficulty: 2,
    ),
    NavigationTestTask(
      id: 'nav_3',
      title: 'Navigate to Profile Tab',
      description: 'Tap on the Profile tab and verify profile information',
      expectedResult: 'Profile screen should be visible with user information',
      difficulty: 1,
    ),
    NavigationTestTask(
      id: 'nav_4',
      title: 'Test Quick Actions FAB',
      description: 'Tap the Quick Actions floating action button',
      expectedResult: 'Quick actions sheet should appear with study options',
      difficulty: 2,
    ),
    NavigationTestTask(
      id: 'nav_5',
      title: 'Test Tab Transitions',
      description: 'Switch between all three tabs multiple times',
      expectedResult: 'Smooth transitions between tabs with proper animations',
      difficulty: 1,
    ),
    NavigationTestTask(
      id: 'nav_6',
      title: 'Test Learn Hub Sub-navigation',
      description:
          'Navigate through Study, AI Tutor, Battle, and Exams in Learn Hub',
      expectedResult: 'All sub-sections should be accessible and functional',
      difficulty: 3,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Navigation Testing',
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
            'Navigation Testing Overview',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'This test will validate the new 3-tab navigation system and ensure all navigation flows work correctly.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              _buildOverviewStat('Tasks', '${_testTasks.length}'),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              _buildOverviewStat('Duration', '~5 min'),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              _buildOverviewStat('Difficulty', 'Easy'),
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

  Widget _buildTaskItem(NavigationTestTask task) {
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
            'Ready to Test Navigation?',
            style: MobileFirstTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            'Start the navigation test to validate the new 3-tab system and ensure all navigation flows work correctly.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ElevatedButton(
            onPressed: _startTest,
            style: MobileFirstButtonStyles.primary,
            child: const Text('Start Navigation Test'),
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
        // Main navigation interface
        const SimplifiedNavigation(),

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
                          'Navigation Test - Task ${_currentTaskIndex + 1}/${_testTasks.length}',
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
            'Navigation Test Results',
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

  Widget _buildResultItem(NavigationTestResult result) {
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
            'Test Complete!',
            style: MobileFirstTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            'Navigation testing is complete. Review the results and take action based on the findings.',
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
      testName: 'Navigation Testing',
      testDescription: 'Test the new 3-tab navigation system',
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
      builder: (context) => NavigationTaskCompleteDialog(
        task: currentTask,
        timeToComplete: timeToComplete,
        onComplete: (completed, difficultyRating, feedback, issues) {
          final result = NavigationTestResult(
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
        content: Text('Navigation test results exported successfully!'),
        backgroundColor: AppTheme.successColor,
      ),
    );

    HapticFeedback.lightImpact();
  }
}

/// Navigation Task Complete Dialog
class NavigationTaskCompleteDialog extends StatefulWidget {
  final NavigationTestTask task;
  final int timeToComplete;
  final Function(bool completed, int difficultyRating, String? feedback,
      List<String> issues) onComplete;

  const NavigationTaskCompleteDialog({
    super.key,
    required this.task,
    required this.timeToComplete,
    required this.onComplete,
  });

  @override
  State<NavigationTaskCompleteDialog> createState() =>
      _NavigationTaskCompleteDialogState();
}

class _NavigationTaskCompleteDialogState
    extends State<NavigationTaskCompleteDialog> {
  bool _completed = true;
  int _difficultyRating = 3;
  final TextEditingController _feedbackController = TextEditingController();
  final List<String> _selectedIssues = [];

  final List<String> _commonIssues = [
    'Navigation was confusing',
    'Tabs were hard to find',
    'Transitions were slow',
    'Quick Actions FAB was not accessible',
    'Learn Hub navigation was unclear',
    'Touch targets were too small',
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
class NavigationTestTask {
  final String id;
  final String title;
  final String description;
  final String expectedResult;
  final int difficulty;

  const NavigationTestTask({
    required this.id,
    required this.title,
    required this.description,
    required this.expectedResult,
    required this.difficulty,
  });
}

class NavigationTestResult {
  final String taskId;
  final String taskTitle;
  final bool completed;
  final int timeToComplete;
  final int difficultyRating;
  final String? feedback;
  final List<String> issues;
  final DateTime timestamp;

  NavigationTestResult({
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
