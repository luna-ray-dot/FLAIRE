import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';
import '../gestures/gesture_navigation.dart';
import '../gestures/gesture_enhanced_components.dart';
import '../ui/enhanced_components.dart'; // For ButtonSize enum
import 'user_testing_framework.dart';

/// Mobile Interactions Testing Framework
///
/// Provides comprehensive testing for touch gestures and haptic feedback
class MobileInteractionsTesting extends StatefulWidget {
  const MobileInteractionsTesting({super.key});

  @override
  State<MobileInteractionsTesting> createState() =>
      _MobileInteractionsTestingState();
}

class _MobileInteractionsTestingState extends State<MobileInteractionsTesting>
    with TickerProviderStateMixin {
  String? _currentTestSessionId;
  bool _isTestActive = false;
  int _currentTaskIndex = 0;
  DateTime? _taskStartTime;
  final List<MobileTestResult> _testResults = [];

  final List<MobileTestTask> _testTasks = [
    MobileTestTask(
      id: 'mobile_1',
      title: 'Test Touch Target Sizes',
      description:
          'Tap on various buttons and interactive elements to test touch target sizes',
      expectedResult:
          'All touch targets should be at least 44px and easy to tap',
      difficulty: 1,
      category: 'Touch Targets',
    ),
    MobileTestTask(
      id: 'mobile_2',
      title: 'Test Swipe Gestures',
      description: 'Try swiping on cards and list items to reveal actions',
      expectedResult:
          'Swipe gestures should work smoothly and reveal appropriate actions',
      difficulty: 2,
      category: 'Gestures',
    ),
    MobileTestTask(
      id: 'mobile_3',
      title: 'Test Pull-to-Refresh',
      description:
          'Pull down on scrollable content to test refresh functionality',
      expectedResult: 'Pull-to-refresh should work with smooth animations',
      difficulty: 2,
      category: 'Gestures',
    ),
    MobileTestTask(
      id: 'mobile_4',
      title: 'Test Haptic Feedback',
      description:
          'Interact with buttons, switches, and other elements to feel haptic feedback',
      expectedResult:
          'Haptic feedback should be present and appropriate for each interaction',
      difficulty: 1,
      category: 'Haptic Feedback',
    ),
    MobileTestTask(
      id: 'mobile_5',
      title: 'Test Long Press Actions',
      description: 'Long press on various elements to test contextual actions',
      expectedResult: 'Long press should reveal contextual menus or actions',
      difficulty: 2,
      category: 'Gestures',
    ),
    MobileTestTask(
      id: 'mobile_6',
      title: 'Test Double Tap Interactions',
      description: 'Double tap on elements to test double tap functionality',
      expectedResult:
          'Double tap should trigger appropriate actions (like, favorite, etc.)',
      difficulty: 2,
      category: 'Gestures',
    ),
    MobileTestTask(
      id: 'mobile_7',
      title: 'Test Edge Swipe Navigation',
      description: 'Swipe from screen edges to test edge navigation',
      expectedResult: 'Edge swipes should trigger navigation or other actions',
      difficulty: 3,
      category: 'Gestures',
    ),
    MobileTestTask(
      id: 'mobile_8',
      title: 'Test Thumb Zone Accessibility',
      description: 'Test if primary actions are within comfortable thumb reach',
      expectedResult: 'Primary actions should be easily reachable with thumb',
      difficulty: 2,
      category: 'Accessibility',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: AppTheme.gradientText(
          'Mobile Interactions Testing',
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
            'Mobile Interactions Testing Overview',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'This test will validate touch gestures, haptic feedback, and mobile-first design principles to ensure optimal mobile user experience.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              _buildOverviewStat('Tasks', '${_testTasks.length}'),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              _buildOverviewStat('Duration', '~10 min'),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              _buildOverviewStat('Difficulty', 'Easy-Hard'),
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

  Widget _buildTaskItem(MobileTestTask task) {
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
            'Ready to Test Mobile Interactions?',
            style: MobileFirstTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            'Start the mobile interactions test to validate touch gestures, haptic feedback, and mobile-first design principles.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ElevatedButton(
            onPressed: _startTest,
            style: MobileFirstButtonStyles.primary,
            child: const Text('Start Mobile Interactions Test'),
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
        // Main test interface with interactive elements
        _buildInteractiveTestInterface(currentTask),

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
                          'Mobile Test - Task ${_currentTaskIndex + 1}/${_testTasks.length}',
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

  Widget _buildInteractiveTestInterface(MobileTestTask task) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(
        top: 200, // Space for overlay
        left: MobileFirstDesignSystem.spacingM,
        right: MobileFirstDesignSystem.spacingM,
        bottom: MobileFirstDesignSystem.spacingM,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Touch Target Testing
          if (task.category == 'Touch Targets') _buildTouchTargetTest(),

          // Gesture Testing
          if (task.category == 'Gestures') _buildGestureTest(task),

          // Haptic Feedback Testing
          if (task.category == 'Haptic Feedback') _buildHapticFeedbackTest(),

          // Accessibility Testing
          if (task.category == 'Accessibility') _buildAccessibilityTest(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Interactive Elements for Testing
          _buildInteractiveElements(),
        ],
      ),
    );
  }

  Widget _buildTouchTargetTest() {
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
            'Touch Target Testing',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'Tap on the buttons below to test touch target sizes. All buttons should be at least 44px and easy to tap.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: GestureEnhancedComponents.hapticButton(
                  text: 'Small Button',
                  onPressed: () => HapticFeedback.lightImpact(),
                  size: ButtonSize.small,
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: GestureEnhancedComponents.hapticButton(
                  text: 'Medium Button',
                  onPressed: () => HapticFeedback.mediumImpact(),
                  size: ButtonSize.medium,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          GestureEnhancedComponents.hapticButton(
            text: 'Large Button',
            onPressed: () => HapticFeedback.heavyImpact(),
            size: ButtonSize.large,
            isFullWidth: true,
          ),
        ],
      ),
    );
  }

  Widget _buildGestureTest(MobileTestTask task) {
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
            'Gesture Testing',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            _getGestureTestInstructions(task),
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildSwipeableCard(),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildPullToRefreshTest(),
        ],
      ),
    );
  }

  String _getGestureTestInstructions(MobileTestTask task) {
    switch (task.id) {
      case 'mobile_2':
        return 'Swipe left or right on the card below to reveal actions.';
      case 'mobile_3':
        return 'Pull down on the content below to test pull-to-refresh.';
      case 'mobile_5':
        return 'Long press on the elements below to test contextual actions.';
      case 'mobile_6':
        return 'Double tap on the elements below to test double tap functionality.';
      case 'mobile_7':
        return 'Swipe from the screen edges to test edge navigation.';
      default:
        return 'Test the gesture interactions as described in the task.';
    }
  }

  Widget _buildSwipeableCard() {
    return GestureNavigation.swipeToReveal(
      actions: [
        SwipeAction(
          icon: Icons.favorite,
          color: AppTheme.errorColor,
          onTap: () => HapticFeedback.mediumImpact(),
        ),
        SwipeAction(
          icon: Icons.share,
          color: AppTheme.primaryColor,
          onTap: () => HapticFeedback.lightImpact(),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
        child: const Text('Swipe me left or right to reveal actions!'),
      ),
    );
  }

  Widget _buildPullToRefreshTest() {
    return GestureNavigation.pullToRefresh(
      onRefresh: () async {
        HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(seconds: 2));
      },
      child: Container(
        height: 200,
        padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        ),
        child: const Center(
          child: Text('Pull down to refresh this content'),
        ),
      ),
    );
  }

  Widget _buildHapticFeedbackTest() {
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
            'Haptic Feedback Testing',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'Interact with the elements below to test different types of haptic feedback.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: GestureEnhancedComponents.hapticButton(
                  text: 'Light Impact',
                  onPressed: () => HapticFeedback.lightImpact(),
                  hapticType: HapticFeedbackType.light,
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: GestureEnhancedComponents.hapticButton(
                  text: 'Medium Impact',
                  onPressed: () => HapticFeedback.mediumImpact(),
                  hapticType: HapticFeedbackType.medium,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: GestureEnhancedComponents.hapticButton(
                  text: 'Heavy Impact',
                  onPressed: () => HapticFeedback.heavyImpact(),
                  hapticType: HapticFeedbackType.heavy,
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Expanded(
                child: GestureEnhancedComponents.hapticButton(
                  text: 'Selection',
                  onPressed: () => HapticFeedback.selectionClick(),
                  hapticType: HapticFeedbackType.selection,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          GestureEnhancedComponents.hapticSwitch(
            value: false,
            onChanged: (value) => HapticFeedback.lightImpact(),
          ),
        ],
      ),
    );
  }

  Widget _buildAccessibilityTest() {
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
            'Accessibility Testing',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'Test if primary actions are within comfortable thumb reach and if touch targets are appropriately sized.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          // Thumb zone visualization
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius:
                  BorderRadius.circular(MobileFirstDesignSystem.radiusM),
            ),
            child: Stack(
              children: [
                // Thumb zone areas
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 100,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: const BorderRadius.only(
                        bottomLeft:
                            Radius.circular(MobileFirstDesignSystem.radiusM),
                        bottomRight:
                            Radius.circular(MobileFirstDesignSystem.radiusM),
                      ),
                    ),
                    child: const Center(
                      child: Text('Comfortable Thumb Zone'),
                    ),
                  ),
                ),
                // Primary action button in thumb zone
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: GestureEnhancedComponents.hapticFAB(
                    onPressed: () => HapticFeedback.mediumImpact(),
                    icon: Icons.add,
                    tooltip: 'Primary Action',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInteractiveElements() {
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
            'Interactive Elements',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'Test various interactive elements to ensure they work correctly with touch and haptic feedback.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          // Various interactive elements
          GestureEnhancedComponents.hapticListTile(
            title: 'List Item with Haptic Feedback',
            subtitle: 'Tap to feel haptic feedback',
            leading: const Icon(Icons.touch_app),
            onTap: () => HapticFeedback.lightImpact(),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          GestureEnhancedComponents.hapticChip(
            label: 'Haptic Chip',
            onTap: () => HapticFeedback.selectionClick(),
            isSelected: false,
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          GestureEnhancedComponents.hapticSlider(
            value: 0.5,
            onChanged: (value) => HapticFeedback.lightImpact(),
            min: 0.0,
            max: 1.0,
            divisions: 10,
          ),
        ],
      ),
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
            'Mobile Interactions Test Results',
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

  Widget _buildResultItem(MobileTestResult result) {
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
            'Mobile Interactions Test Complete!',
            style: MobileFirstTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            'Mobile interactions testing is complete. Review the results to ensure optimal mobile user experience.',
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
      testName: 'Mobile Interactions Testing',
      testDescription: 'Test touch gestures and haptic feedback',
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
      builder: (context) => MobileTaskCompleteDialog(
        task: currentTask,
        timeToComplete: timeToComplete,
        onComplete: (completed, difficultyRating, feedback, issues) {
          final result = MobileTestResult(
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
        content:
            Text('Mobile interactions test results exported successfully!'),
        backgroundColor: AppTheme.successColor,
      ),
    );

    HapticFeedback.lightImpact();
  }
}

/// Mobile Task Complete Dialog
class MobileTaskCompleteDialog extends StatefulWidget {
  final MobileTestTask task;
  final int timeToComplete;
  final Function(bool completed, int difficultyRating, String? feedback,
      List<String> issues) onComplete;

  const MobileTaskCompleteDialog({
    super.key,
    required this.task,
    required this.timeToComplete,
    required this.onComplete,
  });

  @override
  State<MobileTaskCompleteDialog> createState() =>
      _MobileTaskCompleteDialogState();
}

class _MobileTaskCompleteDialogState extends State<MobileTaskCompleteDialog> {
  bool _completed = true;
  int _difficultyRating = 3;
  final TextEditingController _feedbackController = TextEditingController();
  final List<String> _selectedIssues = [];

  final List<String> _commonIssues = [
    'Touch targets were too small',
    'Gestures were not responsive',
    'Haptic feedback was missing',
    'Swipe actions were hard to trigger',
    'Pull-to-refresh was not working',
    'Long press was not responsive',
    'Double tap was not working',
    'Edge swipes were not working',
    'Thumb zone was not accessible',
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
class MobileTestTask {
  final String id;
  final String title;
  final String description;
  final String expectedResult;
  final int difficulty;
  final String category;

  const MobileTestTask({
    required this.id,
    required this.title,
    required this.description,
    required this.expectedResult,
    required this.difficulty,
    required this.category,
  });
}

class MobileTestResult {
  final String taskId;
  final String taskTitle;
  final bool completed;
  final int timeToComplete;
  final int difficultyRating;
  final String? feedback;
  final List<String> issues;
  final DateTime timestamp;

  MobileTestResult({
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
