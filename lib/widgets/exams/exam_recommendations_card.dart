import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Exam recommendations card widget
class ExamRecommendationsCard extends StatelessWidget {

  const ExamRecommendationsCard({
    super.key,
    required this.recommendations,
  });
  final List<dynamic> recommendations;

  @override
  Widget build(BuildContext context) {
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
              const Text(
                'AI Recommendations',
                style: AppTheme.headline5,
              ),
            ],
          ),
          
          const SizedBox(height: AppTheme.spacingM),
          
          Text(
            'Based on your performance, here are personalized recommendations to improve your learning.',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          
          const SizedBox(height: AppTheme.spacingL),
          
          // Recommendations List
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
    final description = recommendation['description'] as String? ?? 'No description available';
    final priority = recommendation['priority'] as String? ?? 'medium';
    final category = recommendation['category'] as String? ?? 'general';
    
    Color priorityColor;
    IconData priorityIcon;
    
    switch (priority.toLowerCase()) {
      case 'high':
        priorityColor = AppTheme.errorColor;
        priorityIcon = Icons.priority_high;
        break;
      case 'medium':
        priorityColor = AppTheme.warningColor;
        priorityIcon = Icons.remove;
        break;
      case 'low':
        priorityColor = AppTheme.successColor;
        priorityIcon = Icons.keyboard_arrow_down;
        break;
      default:
        priorityColor = AppTheme.textSecondary;
        priorityIcon = Icons.info_outline;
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Priority Icon
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: priorityColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.radiusM),
            ),
            child: Icon(
              priorityIcon,
              color: priorityColor,
              size: 18,
            ),
          ),
          
          const SizedBox(width: AppTheme.spacingM),
          
          // Recommendation Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: AppTheme.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spacingS,
                        vertical: AppTheme.spacingXS,
                      ),
                      decoration: BoxDecoration(
                        color: priorityColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppTheme.radiusS),
                      ),
                      child: Text(
                        priority.toUpperCase(),
                        style: AppTheme.labelSmall.copyWith(
                          color: priorityColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: AppTheme.spacingXS),
                
                Text(
                  description,
                  style: AppTheme.bodyMedium.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
                
                const SizedBox(height: AppTheme.spacingS),
                
                // Category Tag
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spacingS,
                    vertical: AppTheme.spacingXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusS),
                  ),
                  child: Text(
                    category.toUpperCase(),
                    style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.secondaryColor,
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
