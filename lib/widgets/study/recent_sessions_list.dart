import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Recent sessions list widget
class RecentSessionsList extends StatelessWidget {

  const RecentSessionsList({
    super.key,
    required this.sessions,
  });
  final List<Map<String, dynamic>> sessions;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: sessions.map((session) {
        return Padding(
          padding: const EdgeInsets.only(bottom: AppTheme.spacingM),
          child: _SessionCard(session: session),
        );
      }).toList(),
    );
  }
}

/// Individual session card
class _SessionCard extends StatelessWidget {

  const _SessionCard({required this.session});
  final Map<String, dynamic> session;

  @override
  Widget build(BuildContext context) {
    final subject = session['subject'] as String? ?? 'Unknown Subject';
    final topic = session['topic'] as String? ?? 'General Topic';
    final duration = session['durationMinutes'] as int? ?? 0;
    final score = session['masteryScore'] as double? ?? 0.0;
    final completedAt = session['completedAt'] as DateTime?;
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingM),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusL),
        border: Border.all(
          color: AppTheme.borderColor,
        ),
      ),
      child: Row(
        children: [
          // Session Icon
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
          
          // Session Info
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
            onPressed: () {
              // Navigate to session details or restart
            },
            icon: const Icon(
              Icons.replay,
              color: AppTheme.primaryColor,
            ),
          ),
        ],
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
