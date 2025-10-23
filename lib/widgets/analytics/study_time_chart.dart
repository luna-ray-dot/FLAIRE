import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Study time chart widget
class StudyTimeChart extends StatelessWidget {

  const StudyTimeChart({
    super.key,
    required this.studyTimeData,
  });
  final List<dynamic> studyTimeData;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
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
                  Icons.access_time,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              const Text(
                'Study Time Analysis',
                style: AppTheme.headline5,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          Text(
            'Track your daily study time and identify patterns.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Chart Placeholder
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
              border: Border.all(
                color: AppTheme.borderColor,
              ),
            ),
            child: _buildChart(),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Study Time Stats
          _buildStudyTimeStats(),
        ],
      ),
    );
  }

  Widget _buildChart() {
    if (studyTimeData.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.bar_chart,
              size: 48,
              color: AppTheme.textTertiary,
            ),
            const SizedBox(height: AppTheme.spacingM),
            Text(
              'No Study Data',
              style: AppTheme.bodyLarge.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingS),
            Text(
              'Start studying to see your time analysis here',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Simple bar chart representation
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      child: Column(
        children: [
          // Chart Title
          Text(
            'Daily Study Time (Last 7 Days)',
            style: AppTheme.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          
          // Bars
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: studyTimeData.take(7).map((data) {
                final time = data['time'] as int? ?? 0;
                final day = data['day'] as String? ?? 'Day';
                final maxTime = studyTimeData.map((d) => d['time'] as int? ?? 0).reduce((a, b) => a > b ? a : b);
                final height = maxTime > 0 ? (time / maxTime) : 0.0;
                
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 30,
                      height: height * 100,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingS),
                    Text(
                      day,
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      '${time}m',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudyTimeStats() {
    if (studyTimeData.isEmpty) {
      return const SizedBox.shrink();
    }

    final totalTime = studyTimeData.fold<int>(0, (sum, data) => sum + (data['time'] as int? ?? 0));
    final averageTime = studyTimeData.isNotEmpty ? totalTime / studyTimeData.length : 0;
    final maxTime = studyTimeData.map((d) => d['time'] as int? ?? 0).reduce((a, b) => a > b ? a : b);
    final minTime = studyTimeData.map((d) => d['time'] as int? ?? 0).reduce((a, b) => a < b ? a : b);
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: Column(
        children: [
          Text(
            'Study Time Statistics',
            style: AppTheme.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTheme.spacingM),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Total', '${totalTime}m', AppTheme.primaryColor),
              _buildStatItem('Average', '${averageTime.toStringAsFixed(0)}m', AppTheme.secondaryColor),
              _buildStatItem('Max', '${maxTime}m', AppTheme.successColor),
              _buildStatItem('Min', '${minTime}m', AppTheme.warningColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppTheme.bodyLarge.copyWith(
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: AppTheme.spacingXS),
        Text(
          label,
          style: AppTheme.bodySmall.copyWith(
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}
