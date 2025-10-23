import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Performance overview card widget
class PerformanceOverviewCard extends StatelessWidget {

  const PerformanceOverviewCard({
    super.key,
    required this.analytics,
  });
  final Map<String, dynamic> analytics;

  @override
  Widget build(BuildContext context) {
    final overallScore = analytics['overallScore'] as double? ?? 0.0;
    final studyTime = analytics['studyTime'] as int? ?? 0;
    final examsTaken = analytics['examsTaken'] as int? ?? 0;
    final flashcardsReviewed = analytics['flashcardsReviewed'] as int? ?? 0;
    final streak = analytics['streak'] as int? ?? 0;
    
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
                  Icons.analytics,
                  color: AppTheme.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppTheme.spacingM),
              const Text(
                'Performance Overview',
                style: AppTheme.headline5,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Overall Score
          Center(
            child: Column(
              children: [
                Text(
                  'Overall Score',
                  style: AppTheme.bodyLarge.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  '${(overallScore * 100).toStringAsFixed(0)}%',
                  style: AppTheme.headline2.copyWith(
                    color: _getScoreColor(overallScore),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppTheme.spacingS),
                Text(
                  _getScoreGrade(overallScore),
                  style: AppTheme.headline6.copyWith(
                    color: _getScoreColor(overallScore),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Stats Grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: AppTheme.spacingM,
            mainAxisSpacing: AppTheme.spacingM,
            childAspectRatio: 1.5,
            children: [
              _buildStatCard(
                'Study Time',
                '${studyTime}h',
                Icons.access_time,
                AppTheme.primaryColor,
              ),
              _buildStatCard(
                'Exams Taken',
                examsTaken.toString(),
                Icons.quiz,
                AppTheme.secondaryColor,
              ),
              _buildStatCard(
                'Flashcards',
                flashcardsReviewed.toString(),
                Icons.school,
                AppTheme.successColor,
              ),
              _buildStatCard(
                'Streak',
                '$streak days',
                Icons.local_fire_department,
                AppTheme.warningColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: color.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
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
            style: AppTheme.bodySmall.copyWith(
              color: AppTheme.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 0.9) return AppTheme.successColor;
    if (score >= 0.8) return AppTheme.primaryColor;
    if (score >= 0.7) return AppTheme.warningColor;
    return AppTheme.errorColor;
  }

  String _getScoreGrade(double score) {
    if (score >= 0.9) return 'Excellent';
    if (score >= 0.8) return 'Good';
    if (score >= 0.7) return 'Average';
    return 'Needs Improvement';
  }
}
