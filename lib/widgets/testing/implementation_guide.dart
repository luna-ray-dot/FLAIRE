import 'package:flutter/material.dart';
import '../../core/design/mobile_first_design_system.dart';
import '../../theme/app_theme.dart';

/// Implementation Guide for UI/UX Enhancements
///
/// Provides step-by-step instructions for implementing and testing
/// the UI/UX improvements across the app
class ImplementationGuide extends StatefulWidget {
  const ImplementationGuide({super.key});

  @override
  State<ImplementationGuide> createState() => _ImplementationGuideState();
}

class _ImplementationGuideState extends State<ImplementationGuide>
    with TickerProviderStateMixin {
  late TabController _tabController;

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
          'Implementation Guide',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryColor,
          labelColor: AppTheme.primaryColor,
          unselectedLabelColor: AppTheme.textSecondary,
          tabs: const [
            Tab(icon: Icon(Icons.list_alt), text: 'Steps'),
            Tab(icon: Icon(Icons.play_arrow), text: 'Testing'),
            Tab(icon: Icon(Icons.analytics), text: 'Metrics'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildStepsTab(),
          _buildTestingTab(),
          _buildMetricsTab(),
        ],
      ),
    );
  }

  Widget _buildStepsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Implementation Steps
          _buildImplementationSteps(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Progress Tracker
          _buildProgressTracker(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Next Actions
          _buildNextActions(),
        ],
      ),
    );
  }

  Widget _buildImplementationSteps() {
    final steps = [
      ImplementationStep(
        title: '1. Navigation Simplification',
        description: 'Implement 3-tab navigation (Home | Learn | Profile)',
        status: StepStatus.completed,
        details: [
          'Replace 5-tab navigation with simplified 3-tab structure',
          'Create Learn Hub combining Study, AI Tutor, Battle, and Exams',
          'Add Quick Actions FAB for immediate access',
          'Implement smooth page transitions',
        ],
      ),
      ImplementationStep(
        title: '2. Dashboard Enhancement',
        description: 'Reduce dashboard cards and improve hierarchy',
        status: StepStatus.completed,
        details: [
          'Reduce cards from 8+ to 5 maximum',
          'Implement clear visual hierarchy',
          'Add personalized greeting and smart insights',
          'Create progress overview with visual indicators',
        ],
      ),
      ImplementationStep(
        title: '3. Mobile-First Design',
        description: 'Implement mobile-first design principles',
        status: StepStatus.completed,
        details: [
          'Ensure 44px+ touch targets for all interactive elements',
          'Implement 8px grid spacing system',
          'Optimize for thumb-zone navigation',
          'Add responsive breakpoints',
        ],
      ),
      ImplementationStep(
        title: '4. Skeleton Loading',
        description: 'Add skeleton screens for better perceived performance',
        status: StepStatus.inProgress,
        details: [
          'Implement skeleton screens for all major screens',
          'Add shimmer effects for engaging loading',
          'Create contextual loading states',
          'Add error states with recovery options',
        ],
      ),
      ImplementationStep(
        title: '5. Gesture Interactions',
        description: 'Add gesture-based navigation and interactions',
        status: StepStatus.inProgress,
        details: [
          'Implement swipe gestures for common actions',
          'Add haptic feedback for all interactions',
          'Create pull-to-refresh with custom animations',
          'Add long-press contextual menus',
        ],
      ),
      ImplementationStep(
        title: '6. Progressive Disclosure',
        description: 'Implement smart feature discovery',
        status: StepStatus.pending,
        details: [
          'Add feature introduction overlays',
          'Create contextual help system',
          'Implement onboarding tours',
          'Add feature unlock celebrations',
        ],
      ),
      ImplementationStep(
        title: '7. Accessibility',
        description: 'Enhance accessibility and WCAG compliance',
        status: StepStatus.pending,
        details: [
          'Add screen reader support',
          'Implement keyboard navigation',
          'Ensure proper focus management',
          'Add high contrast support',
        ],
      ),
      ImplementationStep(
        title: '8. User Testing',
        description: 'Conduct user testing and collect feedback',
        status: StepStatus.pending,
        details: [
          'Set up user testing framework',
          'Conduct usability tests',
          'Collect user feedback',
          'Analyze test results',
        ],
      ),
    ];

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
            'Implementation Steps',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ...steps.map((step) => _buildStepItem(step)),
        ],
      ),
    );
  }

  Widget _buildStepItem(ImplementationStep step) {
    return Container(
      margin: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingM),
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      decoration: BoxDecoration(
        color: _getStepColor(step.status).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(MobileFirstDesignSystem.radiusM),
        border: Border.all(
          color: _getStepColor(step.status).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _getStepIcon(step.status),
                color: _getStepColor(step.status),
                size: 20,
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingS),
              Expanded(
                child: Text(
                  step.title,
                  style: MobileFirstTypography.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                    color: _getStepColor(step.status),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: MobileFirstDesignSystem.spacingS,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _getStepColor(step.status),
                  borderRadius:
                      BorderRadius.circular(MobileFirstDesignSystem.radiusS),
                ),
                child: Text(
                  step.status.name.toUpperCase(),
                  style: MobileFirstTypography.bodySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            step.description,
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          if (step.details.isNotEmpty) ...[
            const SizedBox(height: MobileFirstDesignSystem.spacingS),
            ...step.details.map((detail) => Padding(
                  padding: const EdgeInsets.only(
                    left: MobileFirstDesignSystem.spacingM,
                    bottom: 2,
                  ),
                  child: Text(
                    '• $detail',
                    style: MobileFirstTypography.bodySmall.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressTracker() {
    final completedSteps = 3;
    final totalSteps = 8;
    final progress = completedSteps / totalSteps;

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
            'Progress Tracker',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[200],
                  valueColor:
                      AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
                ),
              ),
              const SizedBox(width: MobileFirstDesignSystem.spacingM),
              Text(
                '${(progress * 100).toInt()}%',
                style: MobileFirstTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            '$completedSteps of $totalSteps steps completed',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextActions() {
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
            'Next Actions',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildActionItem(
            'Implement skeleton screens in existing screens',
            Icons.screen_share,
            AppTheme.primaryColor,
          ),
          _buildActionItem(
            'Add gesture interactions to key components',
            Icons.touch_app,
            AppTheme.secondaryColor,
          ),
          _buildActionItem(
            'Set up user testing framework',
            Icons.psychology,
            AppTheme.accentColor,
          ),
          _buildActionItem(
            'Conduct usability tests',
            Icons.analytics,
            AppTheme.successColor,
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem(String action, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: MobileFirstDesignSystem.spacingS),
          Expanded(
            child: Text(
              action,
              style: MobileFirstTypography.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestingTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Testing Framework
          _buildTestingFramework(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Test Scenarios
          _buildTestScenarios(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Start Testing Button
          _buildStartTestingButton(),
        ],
      ),
    );
  }

  Widget _buildTestingFramework() {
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
            'User Testing Framework',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'The user testing framework provides tools for conducting usability tests and collecting feedback to validate UI/UX improvements.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildFrameworkFeature(
              'Task-based Testing', 'Create and track user tasks'),
          _buildFrameworkFeature(
              'Performance Metrics', 'Measure completion rates and times'),
          _buildFrameworkFeature(
              'Feedback Collection', 'Gather user feedback and issues'),
          _buildFrameworkFeature(
              'Results Analysis', 'Analyze test results and trends'),
        ],
      ),
    );
  }

  Widget _buildFrameworkFeature(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: AppTheme.successColor, size: 16),
          const SizedBox(width: MobileFirstDesignSystem.spacingS),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: MobileFirstTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  description,
                  style: MobileFirstTypography.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestScenarios() {
    final scenarios = [
      TestScenario(
        title: 'Navigation Usability',
        description: 'Test the new 3-tab navigation system',
        tasks: [
          'Navigate to the Study section',
          'Access AI Tutor from the Learn tab',
          'Switch between different learning modes',
          'Return to the Home dashboard',
        ],
      ),
      TestScenario(
        title: 'Dashboard Efficiency',
        description: 'Test the enhanced dashboard with reduced cards',
        tasks: [
          'Find and start a study session',
          'Check your progress and achievements',
          'Access recent activity',
          'Use quick actions',
        ],
      ),
      TestScenario(
        title: 'Mobile Experience',
        description: 'Test mobile-first design and touch interactions',
        tasks: [
          'Use touch gestures to navigate',
          'Test button sizes and spacing',
          'Try swipe actions on cards',
          'Use pull-to-refresh functionality',
        ],
      ),
      TestScenario(
        title: 'Loading Experience',
        description: 'Test skeleton screens and loading states',
        tasks: [
          'Navigate to different screens',
          'Observe loading animations',
          'Test error states and recovery',
          'Evaluate perceived performance',
        ],
      ),
    ];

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
            'Test Scenarios',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ...scenarios.map((scenario) => _buildScenarioItem(scenario)),
        ],
      ),
    );
  }

  Widget _buildScenarioItem(TestScenario scenario) {
    return Container(
      margin: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingM),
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
          Text(
            scenario.title,
            style: MobileFirstTypography.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            scenario.description,
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            'Tasks:',
            style: MobileFirstTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          ...scenario.tasks.map((task) => Padding(
                padding: const EdgeInsets.only(
                  left: MobileFirstDesignSystem.spacingM,
                  bottom: 2,
                ),
                child: Text(
                  '• $task',
                  style: MobileFirstTypography.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildStartTestingButton() {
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
            'Ready to Start Testing?',
            style: MobileFirstTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingS),
          Text(
            'Use the user testing framework to conduct usability tests and validate the UI/UX improvements.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          ElevatedButton(
            onPressed: _startUserTesting,
            style: MobileFirstButtonStyles.primary,
            child: const Text('Start User Testing'),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MobileFirstDesignSystem.spacingM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Success Metrics
          _buildSuccessMetrics(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Key Performance Indicators
          _buildKPIs(),

          const SizedBox(height: MobileFirstDesignSystem.spacingL),

          // Expected Improvements
          _buildExpectedImprovements(),
        ],
      ),
    );
  }

  Widget _buildSuccessMetrics() {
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
            'Success Metrics',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildMetricItem(
              'Task Completion Rate', '+25%', AppTheme.successColor),
          _buildMetricItem(
              'Time to Complete Tasks', '-30%', AppTheme.primaryColor),
          _buildMetricItem(
              'User Satisfaction', '+40%', AppTheme.secondaryColor),
          _buildMetricItem('Feature Discovery', '+60%', AppTheme.accentColor),
          _buildMetricItem('Mobile Usability', '+50%', AppTheme.successColor),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String metric, String improvement, Color color) {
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
            improvement,
            style: MobileFirstTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKPIs() {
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
            'Key Performance Indicators',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildKPIItem('User Retention', '20% improvement'),
          _buildKPIItem('Feature Adoption', '35% improvement'),
          _buildKPIItem('User Engagement', '30% improvement'),
          _buildKPIItem('Support Tickets', '40% reduction'),
        ],
      ),
    );
  }

  Widget _buildKPIItem(String kpi, String target) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Icon(Icons.trending_up, color: AppTheme.successColor, size: 16),
          const SizedBox(width: MobileFirstDesignSystem.spacingS),
          Expanded(
            child: Text(
              kpi,
              style: MobileFirstTypography.bodyMedium,
            ),
          ),
          Text(
            target,
            style: MobileFirstTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: AppTheme.successColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpectedImprovements() {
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
            'Expected Improvements',
            style: MobileFirstTypography.headlineMedium.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          Text(
            'The UI/UX enhancements are expected to transform the app from a 7.5/10 to a 9/10 rating, making it a world-class learning platform.',
            style: MobileFirstTypography.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: MobileFirstDesignSystem.spacingM),
          _buildImprovementItem(
              'Simplified Navigation', 'Reduced cognitive load'),
          _buildImprovementItem(
              'Enhanced Dashboard', 'Better information hierarchy'),
          _buildImprovementItem(
              'Mobile-First Design', 'Optimized touch experience'),
          _buildImprovementItem(
              'Skeleton Loading', 'Better perceived performance'),
          _buildImprovementItem(
              'Gesture Interactions', 'Modern, intuitive navigation'),
          _buildImprovementItem(
              'Progressive Disclosure', 'Smart feature discovery'),
          _buildImprovementItem(
              'Accessibility', 'Inclusive design for all users'),
        ],
      ),
    );
  }

  Widget _buildImprovementItem(String improvement, String benefit) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MobileFirstDesignSystem.spacingS),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: AppTheme.successColor, size: 16),
          const SizedBox(width: MobileFirstDesignSystem.spacingS),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  improvement,
                  style: MobileFirstTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  benefit,
                  style: MobileFirstTypography.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _startUserTesting() {
    // Navigate to user testing screen
    // This would typically navigate to a user testing screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('User testing session started!'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  Color _getStepColor(StepStatus status) {
    switch (status) {
      case StepStatus.completed:
        return AppTheme.successColor;
      case StepStatus.inProgress:
        return AppTheme.primaryColor;
      case StepStatus.pending:
        return AppTheme.textSecondary;
    }
  }

  IconData _getStepIcon(StepStatus status) {
    switch (status) {
      case StepStatus.completed:
        return Icons.check_circle;
      case StepStatus.inProgress:
        return Icons.play_circle;
      case StepStatus.pending:
        return Icons.radio_button_unchecked;
    }
  }
}

// Data Models
class ImplementationStep {
  final String title;
  final String description;
  final StepStatus status;
  final List<String> details;

  ImplementationStep({
    required this.title,
    required this.description,
    required this.status,
    required this.details,
  });
}

class TestScenario {
  final String title;
  final String description;
  final List<String> tasks;

  TestScenario({
    required this.title,
    required this.description,
    required this.tasks,
  });
}

enum StepStatus {
  completed,
  inProgress,
  pending,
}
