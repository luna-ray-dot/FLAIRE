import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/automated_insights_service.dart';
import '../../providers/user_provider.dart';

class AutomatedInsightsScreen extends StatefulWidget {
  const AutomatedInsightsScreen({Key? key}) : super(key: key);

  @override
  State<AutomatedInsightsScreen> createState() =>
      _AutomatedInsightsScreenState();
}

class _AutomatedInsightsScreenState extends State<AutomatedInsightsScreen> {
  late final AutomatedInsightsService _insightsService;
  bool isLoading = false;
  bool isRefreshing = false;
  List<Map<String, dynamic>> insights = [];
  List<InsightSchedule> schedules = [];

  @override
  void initState() {
    super.initState();
    _insightsService = AutomatedInsightsService();
    _insightsService.initialize();
    _loadInsights();
  }

  Future<void> _loadInsights() async {
    setState(() => isLoading = true);

    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      // Load recent insights from service
      final recentInsights =
          await _insightsService.getRecentInsights(userId, limit: 10);

      // Load user schedules
      final userSchedules = await _insightsService.getUserSchedules(userId);

      if (mounted) {
        setState(() {
          insights = recentInsights;
          schedules = userSchedules;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading insights: $e')),
        );
      }
    }
  }

  Future<void> _refreshInsights() async {
    setState(() => isRefreshing = true);
    await _loadInsights();
    setState(() => isRefreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Automated Insights'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isRefreshing ? null : _refreshInsights,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => _showScheduleSettings(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshInsights,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info Card
                    _buildInfoCard(primaryColor),
                    const SizedBox(height: 24),

                    // Active Schedules Section
                    _buildSchedulesSection(primaryColor),
                    const SizedBox(height: 24),

                    // Recent Insights Section
                    _buildInsightsSection(primaryColor),
                  ],
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _createNewSchedule(context),
        icon: const Icon(Icons.add),
        label: const Text('New Schedule'),
        backgroundColor: primaryColor,
      ),
    );
  }

  Widget _buildInfoCard(Color primaryColor) {
    return Card(
      color: primaryColor.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.lightbulb, color: primaryColor, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI-Powered Insights',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Get automated insights about your study patterns, '
                    'performance trends, and personalized recommendations.',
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

  Widget _buildSchedulesSection(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Active Schedules',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: () => _showScheduleSettings(context),
              icon: const Icon(Icons.tune, size: 18),
              label: const Text('Manage'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (schedules.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.schedule, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 8),
                  Text(
                    'No active schedules',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: () => _createNewSchedule(context),
                    child: const Text('Create your first schedule'),
                  ),
                ],
              ),
            ),
          )
        else
          ...schedules
              .map((schedule) => _buildScheduleCard(schedule, primaryColor)),
      ],
    );
  }

  Widget _buildScheduleCard(InsightSchedule schedule, Color primaryColor) {
    final type = schedule.type;
    final frequency = schedule.frequency;
    final active = schedule.active;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: active ? primaryColor : Colors.grey,
          child: Icon(
            _getIconForScheduleType(type),
            color: Colors.white,
          ),
        ),
        title: Text(_getScheduleTitle(type)),
        subtitle: Text('Frequency: ${_formatFrequency(frequency)}'),
        trailing: Switch(
          value: active,
          onChanged: (value) => _toggleSchedule(schedule.id, value),
        ),
        onTap: () => _editSchedule(schedule),
      ),
    );
  }

  Widget _buildInsightsSection(Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recent Insights',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (insights.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.insights, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 8),
                  Text(
                    'No insights yet',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Insights will appear here as you use the app',
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          ...insights
              .map((insight) => _buildInsightCard(insight, primaryColor)),
      ],
    );
  }

  Widget _buildInsightCard(Map<String, dynamic> insight, Color primaryColor) {
    final title = insight['title'] as String? ?? 'Insight';
    final message = insight['message'] as String? ?? '';
    final type = insight['type'] as String? ?? 'general';
    final timestamp = insight['createdAt'] as DateTime? ?? DateTime.now();
    final data = insight['data'] as Map<String, dynamic>? ?? {};

    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: _getColorForInsightType(type, primaryColor),
          child: Icon(
            _getIconForInsightType(type),
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          _formatTimestamp(timestamp),
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message),
                if (data.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  _buildInsightData(data, primaryColor),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightData(Map<String, dynamic> data, Color primaryColor) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: data.entries.take(4).map((entry) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _formatKey(entry.key),
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                entry.value.toString(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  void _toggleSchedule(String scheduleId, bool value) async {
    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) return;

      await _insightsService.updateSchedule(scheduleId, active: value);
      await _loadInsights();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Schedule ${value ? 'activated' : 'deactivated'}'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _editSchedule(InsightSchedule schedule) {
    // Implement schedule editing with full dialog
    bool isActive = schedule.active;
    String frequency = schedule.frequency;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit ${_formatScheduleType(schedule.type)} Schedule'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Schedule Type (read-only)
                Text(
                  'Schedule Type:',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(_formatScheduleType(schedule.type)),
                const SizedBox(height: 16),

                // Active Toggle
                SwitchListTile(
                  title: const Text('Active'),
                  subtitle: const Text('Enable or disable this schedule'),
                  value: isActive,
                  onChanged: (value) {
                    setDialogState(() => isActive = value);
                  },
                  contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),

                // Frequency Dropdown
                const Text(
                  'Frequency:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: frequency,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'daily', child: Text('Daily')),
                    DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                    DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => frequency = value);
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Next Run Info
                if (schedule.nextRun != null) ...[
                  const Text(
                    'Next Scheduled:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatDateTime(schedule.nextRun!),
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],

                // Last Run Info
                if (schedule.lastRun != null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Last Run:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatDateTime(schedule.lastRun!),
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                // Delete schedule
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Delete Schedule'),
                    content: const Text(
                      'Are you sure you want to delete this schedule?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );

                if (confirm == true && mounted) {
                  try {
                    await _insightsService.deleteSchedule(schedule.id);
                    Navigator.pop(context);
                    await _loadInsights();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Schedule deleted')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error deleting schedule: $e')),
                      );
                    }
                  }
                }
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
            ElevatedButton(
              onPressed: () async {
                try {
                  // Update schedule
                  await _insightsService.updateSchedule(
                    schedule.id,
                    active: isActive,
                  );

                  // Note: Frequency change would require recreating the schedule
                  // For now, we only support active/inactive toggle
                  if (frequency != schedule.frequency) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Note: Frequency changes require recreating the schedule',
                          ),
                        ),
                      );
                    }
                  }

                  Navigator.pop(context);
                  await _loadInsights();

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Schedule updated')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error updating schedule: $e')),
                    );
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  /// Format schedule type for display
  String _formatScheduleType(String type) {
    switch (type) {
      case 'weekly_summary':
        return 'Weekly Summary';
      case 'monthly_report':
        return 'Monthly Report';
      case 'performance_alert':
        return 'Performance Alert';
      case 'goal_reminder':
        return 'Goal Reminder';
      case 'achievement_digest':
        return 'Achievement Digest';
      default:
        return type.replaceAll('_', ' ').toUpperCase();
    }
  }

  /// Format DateTime for display
  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);

    if (difference.inDays > 0) {
      return '${difference.inDays} day(s) from now';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour(s) from now';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute(s) from now';
    } else if (difference.inSeconds > 0) {
      return 'In a few moments';
    } else {
      final pastDiff = now.difference(dateTime);
      if (pastDiff.inDays > 0) {
        return '${pastDiff.inDays} day(s) ago';
      } else if (pastDiff.inHours > 0) {
        return '${pastDiff.inHours} hour(s) ago';
      } else {
        return 'Just now';
      }
    }
  }

  void _createNewSchedule(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Schedule'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Choose the type of automated insight:'),
              const SizedBox(height: 16),
              ...[
                ('weekly_summary', 'Weekly Summary', Icons.calendar_view_week),
                ('monthly_report', 'Monthly Report', Icons.calendar_month),
                ('performance_alert', 'Performance Alert', Icons.trending_up),
                ('goal_reminder', 'Goal Reminder', Icons.flag),
                (
                  'achievement_digest',
                  'Achievement Digest',
                  Icons.emoji_events
                ),
              ].map((item) => ListTile(
                    leading: Icon(item.$3),
                    title: Text(item.$2),
                    onTap: () async {
                      Navigator.pop(context);
                      await _createScheduleOfType(item.$1);
                    },
                  )),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _createScheduleOfType(String type) async {
    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) return;

      await _insightsService.createSchedule(
        userId: userId,
        type: type,
        frequency: 'weekly',
      );

      await _loadInsights();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Schedule created successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating schedule: $e')),
        );
      }
    }
  }

  void _showScheduleSettings(BuildContext context) {
    // Implement full schedule management UI
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Row(
                children: [
                  Icon(
                    Icons.settings,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Schedule Management',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),

              // Content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    // Schedule Overview Section
                    _buildScheduleOverviewCard(),
                    const SizedBox(height: 16),

                    // Quick Actions
                    const Text(
                      'Quick Actions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildQuickActionButton(
                            'Add Schedule',
                            Icons.add,
                            Colors.blue,
                            () {
                              Navigator.pop(context);
                              _createNewSchedule(context);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildQuickActionButton(
                            'View All',
                            Icons.list,
                            Colors.purple,
                            () {
                              Navigator.pop(context);
                              // Already on the main screen
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildQuickActionButton(
                            'Enable All',
                            Icons.toggle_on,
                            Colors.green,
                            () => _toggleAllSchedules(true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Active Schedules
                    const Text(
                      'Active Schedules',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...schedules.where((s) => s.active).map(
                          (schedule) => Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor:
                                    Colors.green.withValues(alpha: 0.2),
                                child: Icon(
                                  _getIconForScheduleType(schedule.type),
                                  color: Colors.green,
                                ),
                              ),
                              title: Text(_formatScheduleType(schedule.type)),
                              subtitle: Text(
                                'Frequency: ${schedule.frequency}\n'
                                'Next run: ${schedule.nextRun != null ? _formatDateTime(schedule.nextRun!) : "Not scheduled"}',
                              ),
                              trailing: Switch(
                                value: schedule.active,
                                onChanged: (value) async {
                                  await _insightsService.updateSchedule(
                                    schedule.id,
                                    active: value,
                                  );
                                  await _loadInsights();
                                },
                              ),
                              onTap: () {
                                Navigator.pop(context);
                                _editSchedule(schedule);
                              },
                            ),
                          ),
                        ),

                    // Inactive Schedules
                    if (schedules.any((s) => !s.active)) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Inactive Schedules',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...schedules.where((s) => !s.active).map(
                            (schedule) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      Colors.grey.withValues(alpha: 0.2),
                                  child: Icon(
                                    _getIconForScheduleType(schedule.type),
                                    color: Colors.grey,
                                  ),
                                ),
                                title: Text(_formatScheduleType(schedule.type)),
                                subtitle:
                                    Text('Frequency: ${schedule.frequency}'),
                                trailing: Switch(
                                  value: schedule.active,
                                  onChanged: (value) async {
                                    await _insightsService.updateSchedule(
                                      schedule.id,
                                      active: value,
                                    );
                                    await _loadInsights();
                                  },
                                ),
                                onTap: () {
                                  Navigator.pop(context);
                                  _editSchedule(schedule);
                                },
                              ),
                            ),
                          ),
                    ],

                    // Schedule Suggestions
                    const SizedBox(height: 24),
                    _buildScheduleSuggestionsCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScheduleOverviewCard() {
    final activeCount = schedules.where((s) => s.active).length;
    final totalCount = schedules.length;

    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.analytics,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 8),
                Text(
                  'Schedule Overview',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOverviewStat('Total', '$totalCount', Icons.schedule),
                _buildOverviewStat(
                    'Active', '$activeCount', Icons.check_circle),
                _buildOverviewStat(
                  'Inactive',
                  '${totalCount - activeCount}',
                  Icons.cancel,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewStat(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionButton(
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 28),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleSuggestionsCard() {
    // Check which schedule types are missing
    final existingTypes = schedules.map((s) => s.type).toSet();
    final allTypes = [
      'weekly_summary',
      'monthly_report',
      'performance_alert',
      'goal_reminder',
      'achievement_digest',
    ];
    final missingTypes =
        allTypes.where((type) => !existingTypes.contains(type)).toList();

    if (missingTypes.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'You have all recommended schedules set up!',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lightbulb_outline, color: Colors.orange),
                const SizedBox(width: 8),
                const Text(
                  'Suggested Schedules',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Consider adding these schedules for better insights:',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
            const SizedBox(height: 8),
            ...missingTypes.take(3).map(
                  (type) => ListTile(
                    dense: true,
                    leading: Icon(
                      _getIconForScheduleType(type),
                      size: 20,
                    ),
                    title: Text(
                      _formatScheduleType(type),
                      style: const TextStyle(fontSize: 14),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        Navigator.pop(context);
                        await _createScheduleOfType(type);
                      },
                      child: const Text('Add'),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleAllSchedules(bool active) async {
    try {
      for (final schedule in schedules) {
        await _insightsService.updateSchedule(schedule.id, active: active);
      }
      await _loadInsights();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              active ? 'All schedules enabled' : 'All schedules disabled',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error toggling schedules: $e')),
        );
      }
    }
  }

  IconData _getIconForScheduleType(String type) {
    switch (type) {
      case 'weekly_summary':
        return Icons.calendar_view_week;
      case 'monthly_report':
        return Icons.calendar_month;
      case 'performance_alert':
        return Icons.trending_up;
      case 'goal_reminder':
        return Icons.flag;
      case 'achievement_digest':
        return Icons.emoji_events;
      default:
        return Icons.schedule;
    }
  }

  IconData _getIconForInsightType(String type) {
    switch (type) {
      case 'weekly_summary':
        return Icons.summarize;
      case 'monthly_report':
        return Icons.analytics;
      case 'performance_alert':
        return Icons.warning_amber;
      case 'goal_reminder':
        return Icons.notifications;
      case 'achievement_digest':
        return Icons.star;
      default:
        return Icons.lightbulb;
    }
  }

  Color _getColorForInsightType(String type, Color defaultColor) {
    switch (type) {
      case 'performance_alert':
        return Colors.orange;
      case 'goal_reminder':
        return Colors.blue;
      case 'achievement_digest':
        return Colors.amber;
      default:
        return defaultColor;
    }
  }

  String _getScheduleTitle(String type) {
    switch (type) {
      case 'weekly_summary':
        return 'Weekly Summary';
      case 'monthly_report':
        return 'Monthly Report';
      case 'performance_alert':
        return 'Performance Alert';
      case 'goal_reminder':
        return 'Goal Reminder';
      case 'achievement_digest':
        return 'Achievement Digest';
      default:
        return 'Unknown Schedule';
    }
  }

  String _formatFrequency(String frequency) {
    switch (frequency) {
      case 'daily':
        return 'Daily';
      case 'weekly':
        return 'Weekly';
      case 'monthly':
        return 'Monthly';
      default:
        return frequency;
    }
  }

  String _formatKey(String key) {
    return key.replaceAll('_', ' ').split(' ').map((word) {
      return word.isNotEmpty ? word[0].toUpperCase() + word.substring(1) : '';
    }).join(' ');
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 7) {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }
}
