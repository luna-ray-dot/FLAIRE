import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/design/design_tokens.dart';
import '../../services/study_scheduler_service.dart';
import '../haptic/haptic_widgets.dart';

/// Study scheduler UI widgets
///
/// Features:
/// - Study session cards
/// - Schedule overview
/// - Performance statistics
/// - Next review countdown
/// - Difficulty selection

/// Study schedule overview widget
class StudyScheduleOverview extends StatelessWidget {
  const StudyScheduleOverview({super.key});

  @override
  Widget build(BuildContext context) {
    final scheduler = Provider.of<StudySchedulerService>(context);
    final sessions = scheduler.generateDailySchedule();
    final stats = scheduler.getStudyStats();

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
          Text(
            'Today\'s Study Plan',
            style: DesignTokens.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: DesignTokens.space4),

          // Stats row
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.credit_card,
                  label: 'Due',
                  value: '${stats['dueCards']}',
                  color: DesignTokens.error,
                ),
              ),
              SizedBox(width: DesignTokens.space3),
              Expanded(
                child: _StatCard(
                  icon: Icons.schedule,
                  label: 'Today',
                  value: '${stats['upcomingToday']}',
                  color: DesignTokens.warning,
                ),
              ),
              SizedBox(width: DesignTokens.space3),
              Expanded(
                child: _StatCard(
                  icon: Icons.trending_up,
                  label: 'Retention',
                  value: '${(stats['averageRetention'] * 100).toInt()}%',
                  color: DesignTokens.success,
                ),
              ),
            ],
          ),

          if (sessions.isNotEmpty) ...[
            SizedBox(height: DesignTokens.space4),
            Divider(height: 1, color: DesignTokens.neutral300),
            SizedBox(height: DesignTokens.space4),

            // Session list
            ...sessions.map((session) => Padding(
                  padding: EdgeInsets.only(bottom: DesignTokens.space3),
                  child: StudySessionCard(session: session),
                )),
          ] else ...[
            SizedBox(height: DesignTokens.space4),
            Center(
              child: Column(
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 48,
                    color: DesignTokens.success,
                  ),
                  SizedBox(height: DesignTokens.space2),
                  Text(
                    'All caught up!',
                    style: DesignTokens.titleMedium.copyWith(
                      color: DesignTokens.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: DesignTokens.space1),
                  Text(
                    'No cards due right now',
                    style: DesignTokens.bodyMedium.copyWith(
                      color: DesignTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({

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
          SizedBox(height: DesignTokens.space1),
          Text(
            value,
            style: DesignTokens.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          Text(
            label,
            style: DesignTokens.labelSmall.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Study session card
class StudySessionCard extends StatelessWidget {
  final StudySession session;

  const StudySessionCard({
    super.key,
    required this.session,
  });

  @override
  Widget build(BuildContext context) {
    final priorityColor = session.priority == 3
        ? DesignTokens.error
        : (session.priority == 2 ? DesignTokens.warning : DesignTokens.info);

    return HapticCard(
      onTap: () {
        // Navigate to study session
      },
      margin: EdgeInsets.zero,
      child: Row(
        children: [
          Container(
            width: 4,
            height: 60,
            decoration: BoxDecoration(
              color: priorityColor,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(DesignTokens.radiusMD),
                bottomLeft: Radius.circular(DesignTokens.radiusMD),
              ),
            ),
          ),
          SizedBox(width: DesignTokens.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.sessionType,
                  style: DesignTokens.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: DesignTokens.space1),
                Row(
                  children: [
                    Icon(
                      Icons.credit_card,
                      size: 14,
                      color: DesignTokens.textSecondary,
                    ),
                    SizedBox(width: DesignTokens.space1),
                    Text(
                      '${session.cardIds.length} cards',
                      style: DesignTokens.bodySmall.copyWith(
                        color: DesignTokens.textSecondary,
                      ),
                    ),
                    SizedBox(width: DesignTokens.space2),
                    Icon(
                      Icons.timer,
                      size: 14,
                      color: DesignTokens.textSecondary,
                    ),
                    SizedBox(width: DesignTokens.space1),
                    Text(
                      '${session.estimatedMinutes} min',
                      style: DesignTokens.bodySmall.copyWith(
                        color: DesignTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 16,
            color: DesignTokens.textTertiary,
          ),
        ],
      ),
    );
  }
}

/// Difficulty selector for review
class DifficultySelector extends StatelessWidget {
  final Function(DifficultyLevel) onSelect;

  const DifficultySelector({
    super.key,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _DifficultyButton(
            difficulty: DifficultyLevel.again,
            label: 'Again',
            color: DesignTokens.error,
            onTap: () => onSelect(DifficultyLevel.again),
          ),
        ),
        SizedBox(width: DesignTokens.space2),
        Expanded(
          child: _DifficultyButton(
            difficulty: DifficultyLevel.hard,
            label: 'Hard',
            color: DesignTokens.warning,
            onTap: () => onSelect(DifficultyLevel.hard),
          ),
        ),
        SizedBox(width: DesignTokens.space2),
        Expanded(
          child: _DifficultyButton(
            difficulty: DifficultyLevel.good,
            label: 'Good',
            color: DesignTokens.info,
            onTap: () => onSelect(DifficultyLevel.good),
          ),
        ),
        SizedBox(width: DesignTokens.space2),
        Expanded(
          child: _DifficultyButton(
            difficulty: DifficultyLevel.easy,
            label: 'Easy',
            color: DesignTokens.success,
            onTap: () => onSelect(DifficultyLevel.easy),
          ),
        ),
      ],
    );
  }
}

class _DifficultyButton extends StatelessWidget {
  final DifficultyLevel difficulty;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _DifficultyButton({

    required this.difficulty,
    required this.label,
    required this.color,
    required this.onTap,
  });

  String _getNextReviewTime() {
    switch (difficulty) {
      case DifficultyLevel.again:
        return '< 10m';
      case DifficultyLevel.hard:
        return '1d';
      case DifficultyLevel.good:
        return '4d';
      case DifficultyLevel.easy:
        return '7d';
    }
  }

  @override
  Widget build(BuildContext context) {
    return HapticButton(
      onTap: onTap,
      hapticType: HapticType.medium,
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: DesignTokens.space3,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(DesignTokens.radiusMD),
          boxShadow: const [DesignTokens.shadowSM],
        ),
        child: Column(
          children: [
            Text(
              label,
              style: DesignTokens.bodyMedium.copyWith(
                color: DesignTokens.neutral0,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: DesignTokens.space1),
            Text(
              _getNextReviewTime(),
              style: DesignTokens.labelSmall.copyWith(
                color: DesignTokens.neutral0.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Next review countdown widget
class NextReviewCountdown extends StatelessWidget {
  final DateTime nextReview;

  const NextReviewCountdown({
    super.key,
    required this.nextReview,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final difference = nextReview.difference(now);

    final isOverdue = difference.isNegative;
    final hours = difference.inHours.abs();
    final minutes = difference.inMinutes.abs() % 60;

    String timeText;
    Color color;

    if (isOverdue) {
      if (hours > 24) {
        timeText = '${(hours / 24).floor()}d overdue';
      } else if (hours > 0) {
        timeText = '${hours}h overdue';
      } else {
        timeText = '${minutes}m overdue';
      }
      color = DesignTokens.error;
    } else {
      if (hours > 24) {
        timeText = 'in ${(hours / 24).floor()}d';
      } else if (hours > 0) {
        timeText = 'in ${hours}h';
      } else {
        timeText = 'in ${minutes}m';
      }
      color = hours < 1
          ? DesignTokens.warning
          : (hours < 24 ? DesignTokens.info : DesignTokens.success);
    }

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: DesignTokens.space3,
        vertical: DesignTokens.space2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(DesignTokens.radiusFull),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOverdue ? Icons.warning : Icons.schedule,
            size: 16,
            color: color,
          ),
          SizedBox(width: DesignTokens.space2),
          Text(
            timeText,
            style: DesignTokens.labelMedium.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Study statistics widget
class StudyStatistics extends StatelessWidget {
  const StudyStatistics({super.key});

  @override
  Widget build(BuildContext context) {
    final scheduler = Provider.of<StudySchedulerService>(context);
    final stats = scheduler.getStudyStats();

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
          Text(
            'Study Statistics',
            style: DesignTokens.titleMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: DesignTokens.space4),
          _StatRow(
            icon: Icons.library_books,
            label: 'Total Cards',
            value: '${stats['totalCards']}',
          ),
          SizedBox(height: DesignTokens.space3),
          _StatRow(
            icon: Icons.repeat,
            label: 'Total Reviews',
            value: '${stats['totalRepetitions']}',
          ),
          SizedBox(height: DesignTokens.space3),
          _StatRow(
            icon: Icons.speed,
            label: 'Average Ease',
            value: '${stats['averageEaseFactor'].toStringAsFixed(2)}x',
          ),
          SizedBox(height: DesignTokens.space3),
          _StatRow(
            icon: Icons.memory,
            label: 'Retention Rate',
            value: '${(stats['averageRetention'] * 100).toInt()}%',
            valueColor: stats['averageRetention'] > 0.8
                ? DesignTokens.success
                : (stats['averageRetention'] > 0.6
                    ? DesignTokens.warning
                    : DesignTokens.error),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _StatRow({

    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 20,
          color: DesignTokens.textSecondary,
        ),
        SizedBox(width: DesignTokens.space3),
        Expanded(
          child: Text(
            label,
            style: DesignTokens.bodyMedium.copyWith(
              color: DesignTokens.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: DesignTokens.bodyLarge.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor ?? DesignTokens.textPrimary,
          ),
        ),
      ],
    );
  }
}
