// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'package:provider/provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/study_goals_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../providers/gradient_theme_provider.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../theme/app_theme.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../utils/theme_helper.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../models/study_goal.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/animations/animated_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import 'create_goal_dialog.dart';
import '../../widgets/universal/gradient_scaffold.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/universal/gradient_scaffold.dart';

class StudyGoalsScreen extends StatefulWidget {
  const StudyGoalsScreen({super.key});

  @override
  State<StudyGoalsScreen> createState() => _StudyGoalsScreenState();
}

class _StudyGoalsScreenState extends State<StudyGoalsScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadGoals();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadGoals() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.user != null) {
      final goalsProvider =
          Provider.of<StudyGoalsProvider>(context, listen: false);
      await goalsProvider.loadGoals(authProvider.user!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gradientProvider = context.watch<GradientThemeProvider>();

    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          'Study Goals',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: context.overlayTextColor,
          ),
        ),
        elevation: 0,
        iconTheme: IconThemeData(color: context.overlayIconColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _showCreateGoalDialog,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Today'),
            Tab(text: 'Completed'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: gradientProvider.currentGradient,
        ),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildGoalsList(GoalStatus.active),
            _buildTodaysGoals(),
            _buildGoalsList(GoalStatus.completed),
            _buildAllGoals(),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateGoalDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildGoalsList(GoalStatus status) {
    return Consumer<StudyGoalsProvider>(
      builder: (context, goalsProvider, child) {
        if (goalsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final goals = goalsProvider.getGoalsByStatus(status);

        if (goals.isEmpty) {
          return _buildEmptyState(status);
        }

        return RefreshIndicator(
          onRefresh: _loadGoals,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              return AnimatedListCard(
                index: index,
                child: _buildGoalCard(goal),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildTodaysGoals() {
    return Consumer<StudyGoalsProvider>(
      builder: (context, goalsProvider, child) {
        if (goalsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final todaysGoals = goalsProvider.getTodaysGoals();

        if (todaysGoals.isEmpty) {
          return _buildEmptyState(null, message: 'No goals for today');
        }

        return RefreshIndicator(
          onRefresh: _loadGoals,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: todaysGoals.length,
            itemBuilder: (context, index) {
              final goal = todaysGoals[index];
              return AnimatedListCard(
                index: index,
                child: _buildGoalCard(goal),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildAllGoals() {
    return Consumer<StudyGoalsProvider>(
      builder: (context, goalsProvider, child) {
        if (goalsProvider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final goals = goalsProvider.goals;

        if (goals.isEmpty) {
          return _buildEmptyState(null, message: 'No goals created yet');
        }

        return RefreshIndicator(
          onRefresh: _loadGoals,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              return AnimatedListCard(
                index: index,
                child: _buildGoalCard(goal),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildGoalCard(StudyGoal goal) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                    color: _getCategoryColor(goal.category),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getCategoryIcon(goal.category),
                    color: context.onPrimaryColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        goal.title,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                      Text(
                        goal.description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete'),
                    ),
                  ],
                  onSelected: (value) {
                    switch (value) {
                      case 'edit':
                        _showEditGoalDialog(goal);
                        break;
                      case 'delete':
                        _showDeleteGoalDialog(goal);
                        break;
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Progress
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progress',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      '${goal.currentValue}/${goal.targetValue} (${goal.progressPercentage.round()}%)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: goal.progressPercentage / 100,
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _getCategoryColor(goal.category),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Goal details
            Row(
              children: [
                _buildGoalDetail(
                  icon: Icons.schedule,
                  label: 'Type',
                  value: goal.type.toString().split('.').last.capitalize(),
                ),
                const SizedBox(width: 16),
                _buildGoalDetail(
                  icon: Icons.calendar_today,
                  label: 'Days Left',
                  value: '${goal.daysRemaining}',
                ),
                const SizedBox(width: 16),
                _buildGoalDetail(
                  icon: Icons.trending_up,
                  label: 'Daily Avg',
                  value: '${goal.currentDailyAverage.round()}',
                ),
              ],
            ),

            if (goal.isOverdue) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.warning,
                      size: 16,
                      color: AppTheme.errorColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Overdue',
                      style: TextStyle(
                        color: AppTheme.errorColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGoalDetail({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Column(
        children: [
          Icon(
            icon,
            size: 16,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(GoalStatus? status, {String? message}) {
    String title;
    String subtitle;
    IconData icon;

    if (message != null) {
      title = message;
      subtitle = 'Create your first goal to get started!';
      icon = Icons.flag_outlined;
    } else {
      switch (status) {
        case GoalStatus.active:
          title = 'No active goals';
          subtitle = 'Create a new goal to start tracking your progress!';
          icon = Icons.play_circle_outline;
          break;
        case GoalStatus.completed:
          title = 'No completed goals';
          subtitle = 'Complete some goals to see them here!';
          icon = Icons.check_circle_outline;
          break;
        default:
          title = 'No goals yet';
          subtitle = 'Create your first goal to get started!';
          icon = Icons.flag_outlined;
      }
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: context.textSecondary,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: context.textSecondary,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.textSecondary,
                ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateGoalDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Goal'),
          ),
        ],
      ),
    );
  }

  void _showCreateGoalDialog() {
    showDialog(
      context: context,
      builder: (context) => const CreateGoalDialog(),
    );
  }

  void _showEditGoalDialog(StudyGoal goal) {
    showDialog(
      context: context,
      builder: (context) => CreateGoalDialog(goal: goal),
    );
  }

  void _showDeleteGoalDialog(StudyGoal goal) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Goal'),
        content: Text('Are you sure you want to delete "${goal.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteGoal(goal);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Goals'),
        content: SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'all', label: Text('All')),
            ButtonSegment(value: 'study_time', label: Text('Study Time')),
            ButtonSegment(value: 'flashcards', label: Text('Flashcards')),
            ButtonSegment(value: 'battles', label: Text('Battles')),
          ],
          selected: {_selectedFilter},
          onSelectionChanged: (selection) {
            setState(() {
              _selectedFilter = selection.first;
            });
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  Future<void> _deleteGoal(StudyGoal goal) async {
    try {
      final goalsProvider =
          Provider.of<StudyGoalsProvider>(context, listen: false);
      await goalsProvider.deleteGoal(goal.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Goal "${goal.title}" deleted successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting goal: ${e.toString()}')),
        );
      }
    }
  }

  Color _getCategoryColor(GoalCategory category) {
    switch (category) {
      case GoalCategory.studyTime:
        return AppTheme.primaryColor;
      case GoalCategory.flashcards:
        return AppTheme.successColor;
      case GoalCategory.battles:
        return Colors.orange;
      case GoalCategory.subjects:
        return Colors.purple;
      case GoalCategory.streaks:
        return AppTheme.errorColor;
      case GoalCategory.custom:
        return Colors.teal;
    }
  }

  IconData _getCategoryIcon(GoalCategory category) {
    switch (category) {
      case GoalCategory.studyTime:
        return Icons.schedule;
      case GoalCategory.flashcards:
        return Icons.quiz;
      case GoalCategory.battles:
        return Icons.sports_esports;
      case GoalCategory.subjects:
        return Icons.book;
      case GoalCategory.streaks:
        return Icons.local_fire_department;
      case GoalCategory.custom:
        return Icons.flag;
    }
  }
}

extension StringExtension on String {
  String capitalize() {
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}
