import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Exam breakdown card widget
class ExamBreakdownCard extends StatelessWidget {

  const ExamBreakdownCard({
    super.key,
    required this.analysis,
  });
  final Map<String, dynamic> analysis;

  @override
  Widget build(BuildContext context) {
    final topicMastery = analysis['topicMastery'] as Map<String, dynamic>? ?? {};
    final timeSpent = analysis['timeSpent'] as int? ?? 0;
    final averageTimePerQuestion = analysis['averageTimePerQuestion'] as double? ?? 0.0;
    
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
                  Icons.analytics_outlined,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              const Text(
                'Performance Breakdown',
                style: AppTheme.headline5,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Time Analysis
          _buildTimeAnalysis(timeSpent, averageTimePerQuestion),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Topic Mastery
          if (topicMastery.isNotEmpty) ...[
            const Text(
              'Topic Mastery',
              style: AppTheme.headline6,
            ),
            const SizedBox(height: AppTheme.spacingM),
            ...topicMastery.entries.map((entry) {
              return _buildTopicMasteryItem(entry.key, entry.value);
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildTimeAnalysis(int timeSpent, double averageTimePerQuestion) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Time Analysis',
            style: AppTheme.headline6,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            children: [
              Expanded(
                child: _buildTimeMetric(
                  'Total Time',
                  '${timeSpent}m',
                  Icons.timer_outlined,
                  AppTheme.primaryColor,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              Expanded(
                child: _buildTimeMetric(
                  'Avg per Question',
                  '${averageTimePerQuestion.toStringAsFixed(1)}m',
                  Icons.schedule,
                  AppTheme.secondaryColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTimeMetric(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: color,
            size: 24,
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            value,
            style: AppTheme.headline6.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppTheme.spacingXS),
          Text(
            label,
            style: AppTheme.labelMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicMasteryItem(String topic, String mastery) {
    Color masteryColor;
    IconData masteryIcon;
    String masteryText;
    
    switch (mastery.toLowerCase()) {
      case 'mastered':
        masteryColor = AppTheme.successColor;
        masteryIcon = Icons.check_circle;
        masteryText = 'Mastered';
        break;
      case 'proficient':
        masteryColor = AppTheme.primaryColor;
        masteryIcon = Icons.thumb_up;
        masteryText = 'Proficient';
        break;
      case 'struggling':
        masteryColor = AppTheme.errorColor;
        masteryIcon = Icons.warning;
        masteryText = 'Needs Work';
        break;
      case 'needs_work':
        masteryColor = AppTheme.warningColor;
        masteryIcon = Icons.trending_down;
        masteryText = 'Needs Work';
        break;
      default:
        masteryColor = AppTheme.textSecondary;
        masteryIcon = Icons.help_outline;
        masteryText = 'Unknown';
    }
    
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: Container(
        padding: const EdgeInsets.all(AppTheme.spacingM),
        decoration: BoxDecoration(
          color: masteryColor.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(AppTheme.radiusM),
          border: Border.all(
            color: masteryColor.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: masteryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusM),
              ),
              child: Icon(
                masteryIcon,
                color: masteryColor,
                size: 18,
              ),
            ),
            
            const SizedBox(width: AppTheme.spacingM),
            
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic,
                    style: AppTheme.bodyLarge.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingXS),
                  Text(
                    masteryText,
                    style: AppTheme.bodyMedium.copyWith(
                      color: masteryColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spacingS,
                vertical: AppTheme.spacingXS,
              ),
              decoration: BoxDecoration(
                color: masteryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusS),
              ),
              child: Text(
                masteryText.toUpperCase(),
                style: AppTheme.labelSmall.copyWith(
                  color: masteryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}