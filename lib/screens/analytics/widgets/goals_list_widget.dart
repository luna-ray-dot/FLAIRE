import 'package:flutter/material.dart';
import '../../../services/analytics/analytics_insights_service.dart';

/// Goals List Widget
/// Displays creator goals with progress tracking
class GoalsListWidget extends StatelessWidget {
  final List<CreatorGoal> goals;
  final VoidCallback? onAddGoal;
  final Function(CreatorGoal)? onGoalTap;

  const GoalsListWidget({
    super.key,
    required this.goals,
    this.onAddGoal,
    this.onGoalTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Icon(
                  Icons.flag,
                  color: Color(0xFF6366F1),
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Goals',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Spacer(),
                if (onAddGoal != null)
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    color: const Color(0xFF6366F1),
                    onPressed: onAddGoal,
                    tooltip: 'Add Goal',
                  ),
              ],
            ),
          ),

          // Goals List
          if (goals.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      size: 64,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No goals set yet',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Set goals to track your progress',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[500],
                          ),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: goals.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final goal = goals[index];
                return _buildGoalItem(context, goal);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildGoalItem(BuildContext context, CreatorGoal goal) {
    final theme = Theme.of(context);
    final isOverdue =
        goal.deadline.isBefore(DateTime.now()) && !goal.isCompleted;

    return InkWell(
      onTap: () => onGoalTap?.call(goal),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title and Status
            Row(
              children: [
                Expanded(
                  child: Text(
                    goal.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      decoration:
                          goal.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
                _buildStatusBadge(goal, isOverdue),
              ],
            ),

            if (goal.description != null && goal.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                goal.description!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: Colors.grey[600],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],

            const SizedBox(height: 12),

            // Progress Bar
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${goal.progress.toStringAsFixed(0)}% Complete',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${_formatGoalValue(goal.currentValue, goal.type)} / ${_formatGoalValue(goal.targetValue, goal.type)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: goal.progress / 100,
                          minHeight: 8,
                          backgroundColor: Colors.grey[200],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            _getProgressColor(goal),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // Deadline and Type
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: isOverdue ? Colors.red : Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Text(
                  'Due ${_formatDate(goal.deadline)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isOverdue ? Colors.red : Colors.grey[600],
                  ),
                ),
                const SizedBox(width: 16),
                Icon(
                  _getGoalTypeIcon(goal.type),
                  size: 14,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Text(
                  _getGoalTypeLabel(goal.type),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(CreatorGoal goal, bool isOverdue) {
    final (label, color) = switch (goal.status) {
      GoalStatus.completed => ('Completed', Colors.green),
      GoalStatus.expired => ('Expired', Colors.grey),
      GoalStatus.cancelled => ('Cancelled', Colors.orange),
      GoalStatus.active => isOverdue
          ? ('Overdue', Colors.red)
          : ('Active', const Color(0xFF6366F1)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Color _getProgressColor(CreatorGoal goal) {
    if (goal.isCompleted) return Colors.green;
    if (goal.progress >= 75) return const Color(0xFF6366F1);
    if (goal.progress >= 50) return Colors.orange;
    return Colors.red;
  }

  IconData _getGoalTypeIcon(GoalType type) {
    return switch (type) {
      GoalType.revenue => Icons.attach_money,
      GoalType.students => Icons.people,
      GoalType.rating => Icons.star,
      GoalType.completionRate => Icons.check_circle,
    };
  }

  String _getGoalTypeLabel(GoalType type) {
    return switch (type) {
      GoalType.revenue => 'Revenue',
      GoalType.students => 'Students',
      GoalType.rating => 'Rating',
      GoalType.completionRate => 'Completion',
    };
  }

  String _formatGoalValue(double value, GoalType type) {
    return switch (type) {
      GoalType.revenue => '\$${value.toStringAsFixed(0)}',
      GoalType.students => value.toInt().toString(),
      GoalType.rating => value.toStringAsFixed(1),
      GoalType.completionRate => '${value.toStringAsFixed(0)}%',
    };
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now).inDays;

    if (difference < 0) {
      return '${difference.abs()} days ago';
    } else if (difference == 0) {
      return 'Today';
    } else if (difference == 1) {
      return 'Tomorrow';
    } else if (difference < 7) {
      return 'in $difference days';
    } else {
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    }
  }
}
