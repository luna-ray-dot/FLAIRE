import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/study_goals_provider.dart';
import '../providers/auth_provider.dart';
import '../models/study_goal.dart';
import '../screens/settings/study_goals_screen.dart';
import '../widgets/animated_progress_indicator.dart';
import '../utils/logger.dart';

class StudyGoalsWidget extends StatefulWidget {
  const StudyGoalsWidget({super.key});

  @override
  State<StudyGoalsWidget> createState() => _StudyGoalsWidgetState();
}

class _StudyGoalsWidgetState extends State<StudyGoalsWidget> {
  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final goalsProvider =
          Provider.of<StudyGoalsProvider>(context, listen: false);

      if (authProvider.user != null) {
        await goalsProvider.loadGoals(authProvider.user!.id);
      }
    } catch (e) {
      Logger.error('Error loading study goals: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<AuthProvider, StudyGoalsProvider>(
      builder: (context, authProvider, goalsProvider, child) {
        if (authProvider.user == null) {
          return const SizedBox.shrink();
        }

        final activeGoals = goalsProvider.goals
            .where((goal) => !goal.isCompleted)
            .take(3)
            .toList();
        final completedToday = goalsProvider.goals
            .where((goal) =>
                goal.isCompleted &&
                goal.updatedAt
                    .isAfter(DateTime.now().subtract(const Duration(days: 1))))
            .length;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flag, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Study Goals',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const StudyGoalsScreen(),
                          ),
                        );
                      },
                      child: const Text('View All'),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Quick stats
                Row(
                  children: [
                    Expanded(
                      child: _buildStatItem(
                        'Active',
                        '${activeGoals.length}',
                        Icons.trending_up,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildStatItem(
                        'Completed Today',
                        '$completedToday',
                        Icons.check_circle,
                        Colors.green,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Active goals list
                if (activeGoals.isEmpty)
                  _buildEmptyState()
                else
                  ...activeGoals.asMap().entries.map((entry) {
                    final index = entry.key;
                    final goal = entry.value;
                    return _buildGoalItem(goal, index);
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatItem(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(
            Icons.flag_outlined,
            size: 32,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 8),
          Text(
            'No active goals',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Set your first study goal to stay motivated!',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const StudyGoalsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.add, size: 16),
            label: const Text('Create Goal'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGoalItem(StudyGoal goal, int index) {
    final progress =
        goal.targetValue > 0 ? goal.currentValue / goal.targetValue : 0.0;
    final daysLeft = goal.endDate.difference(DateTime.now()).inDays;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              if (daysLeft > 0)
                Text(
                  '$daysLeft days left',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: daysLeft <= 3 ? Colors.red : Colors.orange,
                        fontWeight: FontWeight.w500,
                      ),
                ),
            ],
          ),

          if (goal.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              goal.description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                  ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],

          const SizedBox(height: 8),

          // Progress bar
          Row(
            children: [
              Expanded(
                child: AnimatedProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  height: 4,
                  color: progress >= 1.0
                      ? Colors.green
                      : Theme.of(context).colorScheme.primary,
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${goal.currentValue}/${goal.targetValue} ${goal.unit}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Progress percentage
          Text(
            '${(progress * 100).round()}% complete',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
          ),
        ],
      ),
    )
        .animate(delay: Duration(milliseconds: index * 100))
        .fadeIn(duration: 300.ms)
        .slideX(begin: 0.3, end: 0, duration: 300.ms);
  }
}
