// Removed unnecessary dart:ui import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/analytics_provider.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/analytics/performance_overview_card.dart';
import '../../widgets/analytics/study_habits_card.dart';
import '../../widgets/analytics/weak_areas_card.dart';
import '../../widgets/analytics/improvement_trends_card.dart';
import '../../widgets/analytics/study_time_chart.dart';
import '../../widgets/analytics/achievement_progress_card.dart';
import '../../widgets/navigation/glassmorphic_bottom_nav.dart';
import '../../widgets/observer/view_only_mode_widgets.dart';
import '../../navigation/app_router.dart';
import '../../l10n/app_localizations.dart';

/// Analytics Screen for performance insights
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAnalytics();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAnalytics() async {
    await context.read<AnalyticsProvider>().loadAnalytics('dummy_user_id');
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return Stack(
      children: [
        Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: gradientProvider.currentGradient,
            ),
            child: CustomScrollView(
              slivers: [
                // App Bar
                SliverAppBar(
                  expandedHeight: 120,
                  floating: false,
                  pinned: true,
                  backgroundColor: AppTheme.primaryColor,
                  flexibleSpace: FlexibleSpaceBar(
                    titlePadding: const EdgeInsets.only(left: 16, bottom: 56),
                    title: Text(
                      AppLocalizations.of(context)?.analytics ?? 'Analytics',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    background: Container(
                      decoration: const BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                      ),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: _loadAnalytics,
                    ),
                  ],
                  bottom: TabBar(
                    controller: _tabController,
                    indicatorColor: Colors.white,
                    labelColor: Colors.white,
                    unselectedLabelColor: Colors.white70,
                    tabs: [
                      Tab(
                          text: AppLocalizations.of(context)?.overview ??
                              'Overview'),
                      Tab(
                          text: AppLocalizations.of(context)?.performance ??
                              'Performance'),
                      Tab(
                          text: AppLocalizations.of(context)?.insights ??
                              'Insights'),
                    ],
                  ),
                ),

                // Observer Mode Banner
                const SliverToBoxAdapter(
                  child: ViewOnlyModeBanner(),
                ),

                // Content
                SliverFillRemaining(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildOverviewTab(),
                      _buildPerformanceTab(),
                      _buildInsightsTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Glassmorphic Bottom Navigation
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GlassmorphicBottomNav(
            currentRoute: AppRouter.analyticsRoute,
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewTab() {
    return Consumer<AnalyticsProvider>(
      builder: (context, analyticsProvider, child) {
        if (analyticsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Performance Overview
              PerformanceOverviewCard(
                analytics: analyticsProvider.overviewData ?? {},
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Study Habits
              StudyHabitsCard(
                habits: analyticsProvider.studyHabits,
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Achievement Progress
              AchievementProgressCard(
                achievements: analyticsProvider.achievements.values.toList(),
              ),

              const SizedBox(height: AppTheme.spacingXL),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPerformanceTab() {
    return Consumer<AnalyticsProvider>(
      builder: (context, analyticsProvider, child) {
        if (analyticsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Performance Overview Card
              PerformanceOverviewCard(
                analytics: analyticsProvider.performanceData ?? {},
              ),
              const SizedBox(height: AppTheme.spacingL),

              // Study Time Chart
              StudyTimeChart(
                studyTimeData: analyticsProvider.studyTimeData,
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Weak Areas
              WeakAreasCard(
                weakAreas: analyticsProvider.weakAreas,
              ),

              const SizedBox(height: AppTheme.spacingXL),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInsightsTab() {
    return Consumer<AnalyticsProvider>(
      builder: (context, analyticsProvider, child) {
        if (analyticsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Improvement Trends
              ImprovementTrendsCard(
                trends: analyticsProvider.improvementTrends,
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Study Recommendations
              _buildStudyRecommendations(analyticsProvider.recommendations),

              const SizedBox(height: AppTheme.spacingL),

              // Goal Progress
              _buildGoalProgress(analyticsProvider.goalProgress.entries
                  .map((e) => e.value)
                  .toList()),

              const SizedBox(height: AppTheme.spacingXL),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStudyRecommendations(List<dynamic> recommendations) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Icon(
                  Icons.lightbulb_outline,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Text(
                l10n?.studyRecommendations ?? 'Study Recommendations',
                style: AppTheme.headline5,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingL),
          ...recommendations.map((recommendation) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
              child: _buildRecommendationItem(recommendation),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRecommendationItem(dynamic recommendation) {
    final title = recommendation['title'] as String? ?? 'Recommendation';
    final description =
        recommendation['description'] as String? ?? 'No description';
    final priority = recommendation['priority'] as String? ?? 'medium';

    Color priorityColor;
    switch (priority.toLowerCase()) {
      case 'high':
        priorityColor = AppTheme.errorColor;
        break;
      case 'medium':
        priorityColor = AppTheme.warningColor;
        break;
      case 'low':
        priorityColor = AppTheme.successColor;
        break;
      default:
        priorityColor = AppTheme.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: priorityColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: priorityColor.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: priorityColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppTheme.spacingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingXS),
                Text(
                  description,
                  style: AppTheme.bodyMedium.copyWith(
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

  Widget _buildGoalProgress(List<dynamic> goalProgress) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: const Icon(
                  Icons.flag,
                  color: AppTheme.successColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Text(
                l10n?.goalProgress ?? 'Goal Progress',
                style: AppTheme.headline5,
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingL),
          ...goalProgress.map((goal) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
              child: _buildGoalItem(goal),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildGoalItem(dynamic goal) {
    final title = goal['title'] as String? ?? 'Goal';
    final progress = goal['progress'] as double? ?? 0.0;
    final target = goal['target'] as String? ?? 'Unknown';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: AppTheme.bodyLarge.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${(progress * 100).toStringAsFixed(0)}%',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.spacingS),
        LinearProgressIndicator(
          value: progress,
          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
          valueColor:
              const AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
          minHeight: 6,
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          target,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}
