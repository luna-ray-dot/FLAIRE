import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/analytics_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';

/// Progress overview card for dashboard
class ProgressOverviewCard extends StatelessWidget {
  const ProgressOverviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AnalyticsProvider>(
      builder: (context, analyticsProvider, child) {
        final performanceData = analyticsProvider.performanceData;

        return Container(
          padding: const EdgeInsets.all(AppTheme.spacingL),
          decoration: AppTheme.cardDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppTheme.gradientText(
                    'Progress Overview',
                    style: AppTheme.headline5.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      AppRouter.pushNamed(context, AppRouter.analyticsRoute);
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Progress Stats Grid
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: AppTheme.spacingM,
                mainAxisSpacing: AppTheme.spacingM,
                childAspectRatio: 1.6,
                children: [
                  _ProgressStatCard(
                    title: 'Study Sessions',
                    value: performanceData?['totalSessions']?.toString() ?? '0',
                    icon: Icons.school,
                    color: AppTheme.primaryColor,
                    subtitle: 'This week',
                  ),
                  _ProgressStatCard(
                    title: 'Exams Taken',
                    value: performanceData?['totalExams']?.toString() ?? '0',
                    icon: Icons.quiz,
                    color: AppTheme.secondaryColor,
                    subtitle: 'This month',
                  ),
                  _ProgressStatCard(
                    title: 'Average Score',
                    value:
                        '${(performanceData?['averageScore'] as num?)?.toStringAsFixed(1) ?? '0'}%',
                    icon: Icons.trending_up,
                    color: AppTheme.successColor,
                    subtitle: 'Overall',
                  ),
                  _ProgressStatCard(
                    title: 'Study Time',
                    value:
                        '${performanceData?['totalStudyTimeMinutes'] != null ? ((performanceData!['totalStudyTimeMinutes'] as num) / 60).toStringAsFixed(1) : '0'}h',
                    icon: Icons.access_time,
                    color: AppTheme.infoColor,
                    subtitle: 'This week',
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Weekly Progress Chart
              Container(
                padding: const EdgeInsets.all(AppTheme.spacingM),
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weekly Study Progress',
                      style: AppTheme.labelLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingM),
                    _WeeklyProgressChart(
                      data: performanceData?['weeklyProgress'] ??
                          [0, 0, 0, 0, 0, 0, 0],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Individual progress stat card
class _ProgressStatCard extends StatelessWidget {
  const _ProgressStatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.subtitle,
  });
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                icon,
                color: color,
                size: 20,
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  value,
                  style: AppTheme.headline4.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: AppTheme.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 10,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Weekly progress chart widget
class _WeeklyProgressChart extends StatelessWidget {
  const _WeeklyProgressChart({required this.data});
  final List<int> data;

  @override
  Widget build(BuildContext context) {
    final maxValue = data.isNotEmpty ? data.reduce((a, b) => a > b ? a : b) : 1;
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(7, (index) {
        final height = maxValue > 0 ? (data[index] / maxValue) * 60 : 0.0;

        return Column(
          children: [
            Container(
              width: 20,
              height: height,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusS),
              ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              days[index],
              style: AppTheme.bodySmall.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        );
      }),
    );
  }
}
