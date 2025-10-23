import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/study_provider.dart';
import '../../navigation/app_router.dart';
import '../../theme/app_theme.dart';

/// Recent activity card for dashboard
class RecentActivityCard extends StatelessWidget {
  const RecentActivityCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<StudyProvider>(
      builder: (context, studyProvider, child) {
        final recentSessions = studyProvider.recentSessions;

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
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppTheme.infoColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppTheme.radiusM),
                        ),
                        child: const Icon(
                          Icons.history,
                          color: AppTheme.infoColor,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppTheme.spacingM),
                      AppTheme.gradientText(
                        'Recent Activity',
                        style: AppTheme.headline5.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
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

              // Activity List
              if (recentSessions.isEmpty)
                _buildEmptyState()
              else
                ...recentSessions.take(5).map(
                      (session) => _ActivityItem(
                        session: session,
                        onTap: () {
                          // Navigate to session details or restart session
                          AppRouter.pushNamed(
                            context,
                            AppRouter.flashcardSessionRoute,
                            arguments: {
                              'sessionId': session['id'],
                              'subject': session['subject'],
                              'topic': session['topic'],
                            },
                          );
                        },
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
            Icons.history,
            size: 48,
            color: AppTheme.textTertiary,
          ),
          const SizedBox(height: AppTheme.spacingM),
          Text(
            'No recent activity',
            style: AppTheme.headline6.copyWith(
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingS),
          Text(
            'Start studying to see your activity here',
            style: AppTheme.bodyMedium.copyWith(
              color: AppTheme.textTertiary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingM),
          ElevatedButton(
            onPressed: () {
              // AppRouter.pushNamed(context, AppRouter.studyRoute);
            },
            child: const Text('Start Studying'),
          ),
        ],
      ),
    );
  }
}

/// Individual activity item
class _ActivityItem extends StatelessWidget {
  const _ActivityItem({
    required this.session,
    required this.onTap,
  });
  final Map<String, dynamic> session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subject = session['subject'] as String? ?? 'Unknown Subject';
    final topic = session['topic'] as String? ?? 'General Topic';
    final duration = session['durationMinutes'] as int? ?? 0;
    final score = session['masteryScore'] as double? ?? 0.0;
    final completedAt = session['completedAt'] as DateTime?;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          decoration: BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.circular(AppTheme.radiusM),
            border: Border.all(
              color: AppTheme.borderColor,
            ),
          ),
          child: Row(
            children: [
              // Activity Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _getScoreColor(score).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusM),
                ),
                child: Icon(
                  Icons.school,
                  color: _getScoreColor(score),
                  size: 20,
                ),
              ),

              const SizedBox(width: AppTheme.spacingM),

              // Activity Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$subject - $topic',
                      style: AppTheme.labelLarge.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppTheme.spacingXS),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 14,
                          color: AppTheme.textTertiary,
                        ),
                        const SizedBox(width: AppTheme.spacingXS),
                        Text(
                          '${duration}min',
                          style: AppTheme.bodySmall.copyWith(
                            color: AppTheme.textTertiary,
                          ),
                        ),
                        const SizedBox(width: AppTheme.spacingM),
                        const Icon(
                          Icons.trending_up,
                          size: 14,
                          color: AppTheme.textTertiary,
                        ),
                        const SizedBox(width: AppTheme.spacingXS),
                        Text(
                          '${(score * 100).toStringAsFixed(0)}%',
                          style: AppTheme.bodySmall.copyWith(
                            color: _getScoreColor(score),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (completedAt != null) ...[
                      const SizedBox(height: AppTheme.spacingXS),
                      Text(
                        _formatTimeAgo(completedAt),
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // Action Button
              IconButton(
                onPressed: onTap,
                icon: const Icon(
                  Icons.replay,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getScoreColor(double score) {
    if (score >= 0.8) {
      return AppTheme.successColor;
    } else if (score >= 0.6) {
      return AppTheme.warningColor;
    } else {
      return AppTheme.errorColor;
    }
  }

  String _formatTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
