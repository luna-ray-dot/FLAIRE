import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/analytics_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';

/// AI recommendations card for dashboard
class AIRecommendationsCard extends StatelessWidget {
  const AIRecommendationsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AnalyticsProvider>(
      builder: (context, analyticsProvider, child) {
        final recommendations = analyticsProvider.aiRecommendations;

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
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusM),
                    ),
                    child: const Icon(
                      Icons.psychology,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                  AppTheme.gradientText(
                    'AI Recommendations',
                    style: AppTheme.headline5.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingL),

              // Recommendations List
              if (recommendations.isEmpty)
                _buildEmptyState()
              else
                ...recommendations.take(3).map(
                      (recommendation) => _RecommendationItem(
                        title:
                            recommendation['title'] ?? 'Study Recommendation',
                        description: recommendation['description'] ??
                            'Continue your studies',
                        type: recommendation['type'] ?? 'study',
                        priority: recommendation['priority'] ?? 'medium',
                        onTap: () =>
                            _handleRecommendationTap(context, recommendation),
                      ),
                    ),

              const SizedBox(height: AppTheme.spacingM),

              // View All Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    AppRouter.pushNamed(context, AppRouter.analyticsRoute);
                  },
                  child: const Text('View All Recommendations'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingL),
      decoration: BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        border: Border.all(
          color: AppTheme.borderColor,
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.lightbulb_outline,
            size: 48,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'No recommendations yet',
            style: AppTheme.headline6.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Complete some study sessions to get personalized recommendations',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textTertiary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _handleRecommendationTap(
      BuildContext context, Map<String, dynamic> recommendation) {
    final type = recommendation['type'] as String?;

    switch (type) {
      case 'study':
        AppRouter.pushNamed(context, AppRouter.studyRoute);
        break;
      case 'exam':
        AppRouter.pushNamed(context, AppRouter.examsRoute);
        break;
      case 'review':
        AppRouter.pushNamed(context, AppRouter.reviewRoute);
        break;
      case 'chat':
        AppRouter.pushNamed(context, AppRouter.chatRoute);
        break;
      default:
        AppRouter.pushNamed(context, AppRouter.studyRoute);
    }
  }
}

/// Individual recommendation item
class _RecommendationItem extends StatelessWidget {
  const _RecommendationItem({
    required this.title,
    required this.description,
    required this.type,
    required this.priority,
    required this.onTap,
  });
  final String title;
  final String description;
  final String type;
  final String priority;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: _getPriorityColor().withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            border: Border.all(
              color: _getPriorityColor().withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              // Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _getPriorityColor(),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Icon(
                  _getTypeIcon(),
                  color: Colors.white,
                  size: 20,
                ),
              ),

              const SizedBox(width: AppTheme.spacingM),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTheme.labelLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTheme.spacingXS),
                    Text(
                      description,
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Priority Badge
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spacingS,
                  vertical: AppTheme.spacingXS,
                ),
                decoration: BoxDecoration(
                  color: _getPriorityColor(),
                  borderRadius: BorderRadius.circular(AppTheme.radiusS),
                ),
                child: Text(
                  priority.toUpperCase(),
                  style: AppTheme.labelSmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getPriorityColor() {
    switch (priority.toLowerCase()) {
      case 'high':
        return AppTheme.errorColor;
      case 'medium':
        return AppTheme.warningColor;
      case 'low':
        return AppTheme.successColor;
      default:
        return AppTheme.primaryColor;
    }
  }

  IconData _getTypeIcon() {
    switch (type.toLowerCase()) {
      case 'study':
        return Icons.school;
      case 'exam':
        return Icons.quiz;
      case 'review':
        return Icons.refresh;
      case 'chat':
        return Icons.chat;
      default:
        return Icons.lightbulb;
    }
  }
}
