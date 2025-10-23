import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/design/design_tokens.dart';
import '../../services/predictive_analytics_service.dart';

/// Analytics dashboard widgets
///
/// Features:
/// - Performance trends
/// - Learning insights
/// - Progress forecasts
/// - Burnout indicators
/// - Optimal study times

/// Analytics dashboard
class AnalyticsDashboard extends StatelessWidget {
  const AnalyticsDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final analytics = Provider.of<PredictiveAnalyticsService>(context);
    final data = analytics.getDashboardData();

    return SingleChildScrollView(
      padding: EdgeInsets.all(DesignTokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Analytics Dashboard',
            style: DesignTokens.headlineSmall.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: DesignTokens.space4),

          // Key metrics
          _MetricsOverview(data: data),
          SizedBox(height: DesignTokens.space4),

          // Insights
          if ((data['insights'] as List).isNotEmpty) ...[
            _InsightsSection(insights: data['insights']),
            SizedBox(height: DesignTokens.space4),
          ],

          // Forecast
          _ForecastCard(forecast: data['forecast']),
          SizedBox(height: DesignTokens.space4),

          // Burnout risk
          _BurnoutRiskCard(burnout: data['burnoutRisk']),
          SizedBox(height: DesignTokens.space4),

          // Optimal times
          _OptimalTimesCard(times: data['optimalTimes']),
        ],
      ),
    );
  }
}

class _MetricsOverview extends StatelessWidget {
  final Map<String, dynamic> data;

  const _MetricsOverview({ required this.data});

  @override
  Widget build(BuildContext context) {
    final velocity = data['velocity'] as double;
    final trend = data['accuracyTrend'] as String;

    IconData trendIcon;
    Color trendColor;
    switch (trend) {
      case 'improving':
        trendIcon = Icons.trending_up;
        trendColor = DesignTokens.success;
        break;
      case 'declining':
        trendIcon = Icons.trending_down;
        trendColor = DesignTokens.error;
        break;
      default:
        trendIcon = Icons.trending_flat;
        trendColor = DesignTokens.info;
    }

    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: DesignTokens.backgroundElevated,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        boxShadow: DesignTokens.elevationMD,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.speed,
                      size: 20,
                      color: DesignTokens.textSecondary,
                    ),
                    SizedBox(width: DesignTokens.space2),
                    Text(
                      'Learning Velocity',
                      style: DesignTokens.bodyMedium.copyWith(
                        color: DesignTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: DesignTokens.space2),
                Text(
                  '${velocity.toStringAsFixed(1)} cards/day',
                  style: DesignTokens.headlineSmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: DesignTokens.space4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      trendIcon,
                      size: 20,
                      color: trendColor,
                    ),
                    SizedBox(width: DesignTokens.space2),
                    Text(
                      'Accuracy Trend',
                      style: DesignTokens.bodyMedium.copyWith(
                        color: DesignTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: DesignTokens.space2),
                Text(
                  trend.toUpperCase(),
                  style: DesignTokens.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: trendColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightsSection extends StatelessWidget {
  final List<dynamic> insights;

  const _InsightsSection({ required this.insights});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Insights',
          style: DesignTokens.titleLarge.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: DesignTokens.space3),
        ...insights.map((insight) {
          if (insight is! LearningInsight) return const SizedBox();
          return Padding(
            padding: EdgeInsets.only(bottom: DesignTokens.space3),
            child: _InsightCard(insight: insight),
          );
        }),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final LearningInsight insight;

  const _InsightCard({ required this.insight});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    switch (insight.category) {
      case 'performance':
        icon = Icons.analytics;
        color = DesignTokens.info;
        break;
      case 'engagement':
        icon = Icons.people;
        color = DesignTokens.warning;
        break;
      case 'health':
        icon = Icons.favorite;
        color = DesignTokens.error;
        break;
      default:
        icon = Icons.lightbulb;
        color = DesignTokens.primary;
    }

    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(DesignTokens.space2),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
            ),
            child: Icon(
              icon,
              size: 20,
              color: DesignTokens.neutral0,
            ),
          ),
          SizedBox(width: DesignTokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: DesignTokens.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: DesignTokens.space1),
                Text(
                  insight.description,
                  style: DesignTokens.bodyMedium.copyWith(
                    color: DesignTokens.textSecondary,
                  ),
                ),
                SizedBox(height: DesignTokens.space2),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: DesignTokens.space3,
                    vertical: DesignTokens.space2,
                  ),
                  decoration: BoxDecoration(
                    color: DesignTokens.backgroundElevated,
                    borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        size: 14,
                        color: color,
                      ),
                      SizedBox(width: DesignTokens.space2),
                      Flexible(
                        child: Text(
                          insight.actionable,
                          style: DesignTokens.bodySmall.copyWith(
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastCard extends StatelessWidget {
  final Map<String, dynamic> forecast;

  const _ForecastCard({ required this.forecast});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: DesignTokens.backgroundElevated,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        boxShadow: DesignTokens.elevationMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.insights,
                color: DesignTokens.primary,
                size: 24,
              ),
              SizedBox(width: DesignTokens.space2),
              Text(
                '${forecast['days']}-Day Forecast',
                style: DesignTokens.titleLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: DesignTokens.space4),
          Row(
            children: [
              Expanded(
                child: _ForecastMetric(
                  icon: Icons.library_books,
                  label: 'Cards Completed',
                  value: '${forecast['estimatedCardsCompleted']}',
                  color: DesignTokens.info,
                ),
              ),
              SizedBox(width: DesignTokens.space3),
              Expanded(
                child: _ForecastMetric(
                  icon: Icons.check_circle,
                  label: 'Cards Mastered',
                  value: '${forecast['estimatedMasteredCards']}',
                  color: DesignTokens.success,
                ),
              ),
            ],
          ),
          SizedBox(height: DesignTokens.space3),
          _ForecastMetric(
            icon: Icons.bar_chart,
            label: 'Projected Accuracy',
            value:
                '${(forecast['projectedAccuracy'] * 100).toStringAsFixed(1)}%',
            color: DesignTokens.warning,
          ),
          SizedBox(height: DesignTokens.space3),
          LinearProgressIndicator(
            value: forecast['confidence'],
            backgroundColor: DesignTokens.neutral200,
            valueColor: AlwaysStoppedAnimation(DesignTokens.primary),
          ),
          SizedBox(height: DesignTokens.space2),
          Text(
            'Confidence: ${(forecast['confidence'] * 100).toInt()}%',
            style: DesignTokens.bodySmall.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _ForecastMetric({

    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(height: DesignTokens.space2),
          Text(
            value,
            style: DesignTokens.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          SizedBox(height: DesignTokens.space1),
          Text(
            label,
            textAlign: TextAlign.center,
            style: DesignTokens.bodySmall.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BurnoutRiskCard extends StatelessWidget {
  final Map<String, dynamic> burnout;

  const _BurnoutRiskCard({ required this.burnout});

  @override
  Widget build(BuildContext context) {
    final level = burnout['riskLevel'] as String;
    Color color;
    IconData icon;

    switch (level) {
      case 'high':
        color = DesignTokens.error;
        icon = Icons.warning;
        break;
      case 'medium':
        color = DesignTokens.warning;
        icon = Icons.error_outline;
        break;
      default:
        color = DesignTokens.success;
        icon = Icons.check_circle;
    }

    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              SizedBox(width: DesignTokens.space2),
              Text(
                'Burnout Risk: ${level.toUpperCase()}',
                style: DesignTokens.titleMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
          SizedBox(height: DesignTokens.space3),
          LinearProgressIndicator(
            value: burnout['riskScore'],
            backgroundColor: DesignTokens.neutral200,
            valueColor: AlwaysStoppedAnimation(color),
          ),
          SizedBox(height: DesignTokens.space3),
          if ((burnout['indicators'] as List).isNotEmpty) ...[
            ...((burnout['indicators'] as List<String>)
                .map((indicator) => Padding(
                      padding: EdgeInsets.only(bottom: DesignTokens.space2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.circle,
                            size: 6,
                            color: color,
                          ),
                          SizedBox(width: DesignTokens.space2),
                          Expanded(
                            child: Text(
                              indicator,
                              style: DesignTokens.bodySmall.copyWith(
                                color: DesignTokens.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ))),
            SizedBox(height: DesignTokens.space2),
          ],
          Container(
            padding: EdgeInsets.all(DesignTokens.space3),
            decoration: BoxDecoration(
              color: DesignTokens.backgroundElevated,
              borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tips_and_updates,
                  size: 16,
                  color: color,
                ),
                SizedBox(width: DesignTokens.space2),
                Expanded(
                  child: Text(
                    burnout['recommendation'],
                    style: DesignTokens.bodyMedium.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OptimalTimesCard extends StatelessWidget {
  final List<dynamic> times;

  const _OptimalTimesCard({ required this.times});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space4),
      decoration: BoxDecoration(
        color: DesignTokens.backgroundElevated,
        borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
        boxShadow: DesignTokens.elevationMD,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.schedule,
                color: DesignTokens.primary,
                size: 24,
              ),
              SizedBox(width: DesignTokens.space2),
              Text(
                'Optimal Study Times',
                style: DesignTokens.titleLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: DesignTokens.space4),
          ...times.map((timeData) {
            final time = timeData as Map<String, dynamic>;
            return Padding(
              padding: EdgeInsets.only(bottom: DesignTokens.space3),
              child: _TimeSlot(
                time: time['time'],
                label: time['label'],
                accuracy: time['expectedAccuracy'],
                reason: time['reason'],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _TimeSlot extends StatelessWidget {
  final String time;
  final String label;
  final double accuracy;
  final String reason;

  const _TimeSlot({

    required this.time,
    required this.label,
    required this.accuracy,
    required this.reason,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(DesignTokens.space3),
      decoration: BoxDecoration(
        color: DesignTokens.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
        border: Border.all(color: DesignTokens.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(DesignTokens.space2),
            decoration: BoxDecoration(
              color: DesignTokens.primary,
              borderRadius: BorderRadius.circular(DesignTokens.radiusSM),
            ),
            child: Text(
              time,
              style: DesignTokens.bodyMedium.copyWith(
                color: DesignTokens.neutral0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: DesignTokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      label,
                      style: DesignTokens.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: DesignTokens.space2),
                    Text(
                      '${(accuracy * 100).toInt()}% accuracy',
                      style: DesignTokens.bodySmall.copyWith(
                        color: DesignTokens.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: DesignTokens.space1),
                Text(
                  reason,
                  style: DesignTokens.bodySmall.copyWith(
                    color: DesignTokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
