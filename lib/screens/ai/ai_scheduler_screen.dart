import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/ai_scheduler_integration_service.dart';
import '../../providers/user_provider.dart';
import '../../widgets/common/app_background.dart';

class AISchedulerScreen extends StatefulWidget {
  const AISchedulerScreen({Key? key}) : super(key: key);

  @override
  State<AISchedulerScreen> createState() => _AISchedulerScreenState();
}

class _AISchedulerScreenState extends State<AISchedulerScreen> {
  late final AISchedulerIntegrationService _schedulerService;
  bool isLoading = false;
  bool isOptimizing = false;
  Map<String, dynamic>? weeklySchedule;
  Map<String, dynamic>? learningInsights;
  String selectedDay = _getCurrentDay();

  static String _getCurrentDay() {
    final now = DateTime.now();
    final days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];
    return days[now.weekday - 1];
  }

  @override
  void initState() {
    super.initState();
    _schedulerService = AISchedulerIntegrationService();
    _loadSchedule();
  }

  Future<void> _loadSchedule() async {
    setState(() => isLoading = true);

    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      // Load weekly schedule and insights
      final schedule =
          await _schedulerService.generateWeeklySchedule(userId: userId);
      final insights = await _schedulerService.getLearningInsights(userId);

      if (mounted) {
        setState(() {
          weeklySchedule = schedule;
          learningInsights = insights;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading schedule: $e')),
        );
      }
    }
  }

  Future<void> _optimizeSchedule() async {
    setState(() => isOptimizing = true);

    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      // Re-generate optimized schedule
      await _loadSchedule();

      if (mounted) {
        setState(() => isOptimizing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Schedule optimized successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => isOptimizing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error optimizing: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Study Scheduler'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isLoading ? null : _loadSchedule,
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            onPressed: () => _showHelp(context),
          ),
        ],
      ),
      body: AppBackground(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // AI Info Card
                    _buildAIInfoCard(primaryColor),
                    const SizedBox(height: 24),

                    // Learning Insights
                    if (learningInsights != null) ...[
                      _buildLearningInsights(primaryColor),
                      const SizedBox(height: 24),
                    ],

                    // Day Selector
                    _buildDaySelector(primaryColor),
                    const SizedBox(height: 24),

                    // Schedule for Selected Day
                    _buildDaySchedule(primaryColor),
                    const SizedBox(height: 24),

                    // Weekly Overview Chart
                    _buildWeeklyOverview(primaryColor),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: isOptimizing ? null : _optimizeSchedule,
        icon: isOptimizing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : const Icon(Icons.auto_fix_high),
        label: Text(isOptimizing ? 'Optimizing...' : 'Optimize Schedule'),
        backgroundColor: primaryColor,
      ),
    );
  }

  Widget _buildAIInfoCard(Color primaryColor) {
    return Card(
      color: primaryColor.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.psychology, color: primaryColor, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI-Powered Scheduling',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Your schedule is automatically optimized based on your '
                    'study patterns, performance, and peak productivity hours.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLearningInsights(Color primaryColor) {
    final insights = learningInsights!;
    final peakHours = insights['peakProductivityHours'] as List? ?? [];
    final studyStreak = insights['studyStreak'] as int? ?? 0;
    final avgSessionLength = insights['averageSessionLength'] as int? ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Learning Insights',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildInsightStat(
                        'Study Streak',
                        '$studyStreak days',
                        Icons.local_fire_department,
                        Colors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildInsightStat(
                        'Avg Session',
                        '${avgSessionLength}min',
                        Icons.timer,
                        Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (peakHours.isNotEmpty) ...[
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.trending_up, color: primaryColor, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'Peak Hours: ',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        peakHours.join(', '),
                        style: TextStyle(color: primaryColor),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInsightStat(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDaySelector(Color primaryColor) {
    final days = [
      ('Mon', 'monday'),
      ('Tue', 'tuesday'),
      ('Wed', 'wednesday'),
      ('Thu', 'thursday'),
      ('Fri', 'friday'),
      ('Sat', 'saturday'),
      ('Sun', 'sunday'),
    ];

    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        itemBuilder: (context, index) {
          final day = days[index];
          final isSelected = selectedDay == day.$2;
          final isToday = day.$2 == _getCurrentDay();

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(day.$1),
                  if (isToday)
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) {
                  setState(() => selectedDay = day.$2);
                }
              },
              selectedColor: primaryColor,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : null,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildDaySchedule(Color primaryColor) {
    if (weeklySchedule == null || weeklySchedule!['hasSchedule'] == false) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(Icons.calendar_today, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                weeklySchedule?['message'] ?? 'No schedule available',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _optimizeSchedule,
                icon: const Icon(Icons.add),
                label: const Text('Create Study Plan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final schedule = weeklySchedule!['schedule'] as Map<String, dynamic>?;
    final dayTasks = schedule?[selectedDay] as List? ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Schedule for ${_formatDayName(selectedDay)}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (dayTasks.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 32),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'No tasks scheduled for this day. Enjoy your free time!',
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...dayTasks.asMap().entries.map((entry) {
            final task = entry.value as Map<String, dynamic>;
            return _buildTaskCard(task, primaryColor);
          }),
      ],
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task, Color primaryColor) {
    final topic = task['topic'] as String? ?? 'Study Session';
    final time = task['suggestedTime'] as String? ?? 'Anytime';
    final duration = task['duration'] as int? ?? 30;
    final completed = task['isCompleted'] as bool? ?? false;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: completed ? Colors.green : primaryColor,
          child: Icon(
            completed ? Icons.check : Icons.book,
            color: Colors.white,
          ),
        ),
        title: Text(
          topic,
          style: TextStyle(
            decoration: completed ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text('$time • $duration min'),
        trailing: completed
            ? null
            : IconButton(
                icon: const Icon(Icons.play_circle_outline),
                onPressed: () => _startSession(task),
              ),
      ),
    );
  }

  Widget _buildWeeklyOverview(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Weekly Overview',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: 200,
              child: _buildWeeklyChart(primaryColor),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyChart(Color primaryColor) {
    // Extract actual schedule data from AI-generated weekly schedule
    final schedule = weeklySchedule?['schedule'] as Map<String, dynamic>? ?? {};
    final days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];

    final data = days.asMap().entries.map((entry) {
      final dayTasks = schedule[entry.value] as List? ?? [];
      final totalMinutes = dayTasks.fold<int>(0, (sum, task) {
        return sum + ((task as Map<String, dynamic>)['duration'] as int? ?? 0);
      });
      return BarChartGroupData(
        x: entry.key,
        barRods: [
          BarChartRodData(
            toY: totalMinutes.toDouble(),
            color: primaryColor,
            width: 16,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
          ),
        ],
      );
    }).toList();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 180, // 3 hours max
        barGroups: data,
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  '${value.toInt()}m',
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                return Text(
                  days[value.toInt()],
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 30,
        ),
        borderData: FlBorderData(show: false),
      ),
    );
  }

  void _startSession(Map<String, dynamic> task) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start Study Session'),
        content: Text('Ready to start studying ${task['topic']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);

              // Navigate to study session screen with task context
              Navigator.of(context).pushNamed(
                '/study/flashcard_session',
                arguments: {
                  'subject': task['subject'] ?? 'General',
                  'topic': task['topic'] ?? 'Study Session',
                  'duration': task['duration'] ?? 30,
                  'scheduledTime': task['time'] ?? DateTime.now(),
                  'taskId': task['id'],
                  'isScheduled': true,
                },
              ).then((_) {
                // Reload schedule after session completes
                _loadSchedule();
              });
            },
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }

  String _formatDayName(String day) {
    return day[0].toUpperCase() + day.substring(1);
  }

  void _showHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('AI Scheduler Help'),
        content: const SingleChildScrollView(
          child: Text(
            'The AI Study Scheduler analyzes your study patterns and '
            'performance to create an optimized weekly schedule.\n\n'
            'Features:\n'
            '• Automatic schedule generation\n'
            '• Peak productivity hour detection\n'
            '• Task time suggestions\n'
            '• Weekly progress tracking\n'
            '• One-tap schedule optimization\n\n'
            'Tap "Optimize Schedule" to regenerate your schedule based '
            'on the latest data.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
