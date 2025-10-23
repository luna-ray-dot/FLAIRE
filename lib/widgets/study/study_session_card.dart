import 'package:flutter/material.dart';
import '../../models/study_session.dart';
import '../../theme/app_theme.dart';

/// Card widget displaying study session information
class StudySessionCard extends StatelessWidget {
  const StudySessionCard({
    super.key,
    required this.session,
    this.onTap,
  });

  final StudySession session;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final duration =
        _formatDuration(session.duration * 60); // duration is in minutes
    final totalCards = session.cardsStudied;
    final accuracy = totalCards > 0
        ? ((session.cardsCorrect / totalCards) * 100).round()
        : 0;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusM),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with type and date
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spacingS,
                      vertical: AppTheme.spacingXS,
                    ),
                    decoration: BoxDecoration(
                      color: _getTypeColor(session.type).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusS),
                    ),
                    child: Text(
                      _getTypeLabel(session.type),
                      style: TextStyle(
                        fontSize: 12,
                        color: _getTypeColor(session.type),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    _formatDate(session.createdAt),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textTertiary,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingM),

              // Subject
              Text(
                session.subjectId,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: AppTheme.spacingS),

              // Stats row
              Row(
                children: [
                  _buildStatItem(
                    context,
                    Icons.timer_outlined,
                    duration,
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                  _buildStatItem(
                    context,
                    Icons.quiz_outlined,
                    '$totalCards cards',
                  ),
                  const SizedBox(width: AppTheme.spacingM),
                  _buildStatItem(
                    context,
                    Icons.trending_up,
                    '$accuracy%',
                    color: _getAccuracyColor(accuracy),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spacingM),

              // Progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusS),
                child: LinearProgressIndicator(
                  value: totalCards > 0 ? session.cardsCorrect / totalCards : 0,
                  backgroundColor: AppTheme.textTertiary.withValues(alpha: 0.2),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getAccuracyColor(accuracy),
                  ),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    IconData icon,
    String label, {
    Color? color,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: color ?? AppTheme.textSecondary,
        ),
        const SizedBox(width: AppTheme.spacingXS),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color ?? AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }

  String _formatDuration(int seconds) {
    final duration = Duration(seconds: seconds);
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ${duration.inSeconds.remainder(60)}s';
    } else {
      return '${duration.inSeconds}s';
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  String _getTypeLabel(dynamic type) {
    final typeStr = type.toString().split('.').last;
    switch (typeStr.toLowerCase()) {
      case 'flashcards':
        return 'Flashcards';
      case 'quiz':
        return 'Quiz';
      case 'practice':
        return 'Practice';
      case 'review':
        return 'Review';
      case 'reading':
        return 'Reading';
      default:
        return typeStr;
    }
  }

  Color _getTypeColor(dynamic type) {
    final typeStr = type.toString().split('.').last;
    switch (typeStr.toLowerCase()) {
      case 'flashcards':
        return Colors.blue;
      case 'quiz':
        return Colors.purple;
      case 'practice':
        return Colors.orange;
      case 'review':
        return Colors.green;
      case 'reading':
        return Colors.teal;
      default:
        return AppTheme.primaryColor;
    }
  }

  Color _getAccuracyColor(int accuracy) {
    if (accuracy >= 80) {
      return Colors.green;
    } else if (accuracy >= 60) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }
}
