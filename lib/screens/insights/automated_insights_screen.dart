import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/automated_insights_service.dart';
import '../../providers/user_provider.dart';
import '../../widgets/ui/skeleton_loaders.dart';
import '../../utils/animation_utils.dart';

/// Automated Insights Screen
/// Displays AI-generated insights, notifications, and scheduled reports
class AutomatedInsightsScreen extends StatefulWidget {
  const AutomatedInsightsScreen({Key? key}) : super(key: key);

  @override
  State<AutomatedInsightsScreen> createState() =>
      _AutomatedInsightsScreenState();
}

class _AutomatedInsightsScreenState extends State<AutomatedInsightsScreen>
    with SingleTickerProviderStateMixin {
  late final AutomatedInsightsService _insightsService;
  late TabController _tabController;

  bool isLoading = false;
  bool isRefreshing = false;
  List<Map<String, dynamic>> insights = [];
  List<InsightSchedule> schedules = [];
  String selectedCategory = 'all';

  final List<String> categories = [
    'all',
    'weekly_summary',
    'monthly_report',
    'performance_alert',
    'goal_reminder',
    'achievement_digest',
  ];

  @override
  void initState() {
    super.initState();
    _insightsService = AutomatedInsightsService();
    _tabController = TabController(length: 2, vsync: this);
    _initializeAndLoad();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _initializeAndLoad() async {
    setState(() => isLoading = true);
    try {
      await _insightsService.initialize();
      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error initializing: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _loadData() async {
    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) throw Exception('User not logged in');

      final loadedInsights = await _insightsService.getRecentInsights(
        userId,
        limit: 20,
      );
      final loadedSchedules = await _insightsService.getUserSchedules(userId);

      if (mounted) {
        setState(() {
          insights = loadedInsights;
          schedules = loadedSchedules;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading data: $e')),
        );
      }
    }
  }

  Future<void> _refreshData() async {
    setState(() => isRefreshing = true);
    await _loadData();
    setState(() => isRefreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Automated Insights'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.lightbulb_outline), text: 'Insights'),
            Tab(icon: Icon(Icons.schedule), text: 'Schedules'),
          ],
        ),
        actions: [
          IconButton(
            icon: isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            onPressed: isRefreshing ? null : _refreshData,
          ),
        ],
      ),
      body: isLoading
          ? _buildLoadingState()
          : TabBarView(
              controller: _tabController,
              children: [
                _buildInsightsTab(primaryColor),
                _buildSchedulesTab(primaryColor),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateScheduleDialog(context),
        icon: const Icon(Icons.add_alert),
        label: const Text('New Schedule'),
        backgroundColor: primaryColor,
      ),
    );
  }

  Widget _buildLoadingState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: List.generate(
          5,
          (index) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SkeletonCard(height: 120),
          ),
        ),
      ),
    );
  }

  Widget _buildInsightsTab(Color primaryColor) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Card
            FadeInWidget(
              duration: FlaireDurations.medium,
              child: _buildInfoCard(primaryColor),
            ),
            const SizedBox(height: 24),

            // Category Filter
            _buildCategoryFilter(primaryColor),
            const SizedBox(height: 16),

            // Insights List
            _buildInsightsList(primaryColor),
          ],
        ),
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
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  const Icon(Icons.auto_awesome, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI-Powered Insights',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Personalized recommendations delivered automatically',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilter(Color primaryColor) {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selectedCategory == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(_formatCategoryName(category)),
              selected: isSelected,
              onSelected: (selected) {
                setState(() => selectedCategory = category);
              },
              selectedColor: primaryColor.withValues(alpha: 0.2),
              labelStyle: TextStyle(
                color: isSelected ? primaryColor : null,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInsightsList(Color primaryColor) {
    final filteredInsights = selectedCategory == 'all'
        ? insights
        : insights.where((i) => i['type'] == selectedCategory).toList();

    if (filteredInsights.isEmpty) {
      return _buildEmptyState();
    }

    return Column(
      children: filteredInsights.asMap().entries.map((entry) {
        return SlideInWidget(
          delay: Duration(milliseconds: entry.key * 100),
          direction: SlideDirection.right,
          child: _buildInsightCard(entry.value, primaryColor),
        );
      }).toList(),
    );
  }

  Widget _buildInsightCard(Map<String, dynamic> insight, Color primaryColor) {
    final type = insight['type'] as String? ?? 'general';
    final title = insight['title'] as String? ?? 'Insight';
    final message = insight['message'] as String? ?? '';
    final priority = insight['priority'] as String? ?? 'normal';
    final createdAt = insight['createdAt'] as DateTime? ?? DateTime.now();
    final isRead = insight['read'] as bool? ?? false;

    final priorityColor = _getPriorityColor(priority);
    final typeIcon = _getTypeIcon(type);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isRead ? 1 : 3,
      child: InkWell(
        onTap: () => _showInsightDetail(insight),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: priorityColor.withValues(alpha: 0.2),
                    child: Icon(typeIcon, color: priorityColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isRead ? Colors.grey[600] : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: priorityColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _formatCategoryName(type),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: priorityColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _formatTimestamp(createdAt),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!isRead)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSchedulesTab(Color primaryColor) {
    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Schedule Info Card
            _buildScheduleInfoCard(primaryColor),
            const SizedBox(height: 24),

            // Active Schedules
            const Text(
              'Your Schedules',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            if (schedules.isEmpty)
              _buildEmptySchedulesState()
            else
              ...schedules.map(
                (schedule) => _buildScheduleCard(schedule, primaryColor),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleInfoCard(Color primaryColor) {
    return Card(
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.schedule, color: Colors.blue, size: 40),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Automated Delivery',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Set up schedules to receive insights automatically',
                    style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScheduleCard(InsightSchedule schedule, Color primaryColor) {
    final typeIcon = _getTypeIcon(schedule.type);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: schedule.active
              ? primaryColor.withValues(alpha: 0.2)
              : Colors.grey.withValues(alpha: 0.2),
          child: Icon(
            typeIcon,
            color: schedule.active ? primaryColor : Colors.grey,
          ),
        ),
        title: Text(_formatCategoryName(schedule.type)),
        subtitle: Text(
          'Every ${schedule.frequency} • '
          '${schedule.nextRun != null ? "Next: ${_formatShortDate(schedule.nextRun!)}" : "Paused"}',
        ),
        trailing: Switch(
          value: schedule.active,
          onChanged: (value) => _toggleSchedule(schedule, value),
          activeTrackColor: primaryColor.withValues(alpha: 0.5),
          activeThumbColor: primaryColor,
        ),
        onTap: () => _showScheduleOptions(schedule),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(Icons.lightbulb_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No Insights Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Keep studying and insights will appear here!',
              style: TextStyle(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySchedulesState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            Icon(Icons.schedule, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No Schedules Set Up',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the button below to create your first schedule',
              style: TextStyle(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // Helper Methods
  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  IconData _getTypeIcon(String type) {
    switch (type) {
      case 'weekly_summary':
        return Icons.calendar_view_week;
      case 'monthly_report':
        return Icons.calendar_month;
      case 'performance_alert':
        return Icons.warning_amber;
      case 'goal_reminder':
        return Icons.flag;
      case 'achievement_digest':
        return Icons.emoji_events;
      default:
        return Icons.lightbulb;
    }
  }

  String _formatCategoryName(String category) {
    switch (category) {
      case 'all':
        return 'All';
      case 'weekly_summary':
        return 'Weekly';
      case 'monthly_report':
        return 'Monthly';
      case 'performance_alert':
        return 'Alerts';
      case 'goal_reminder':
        return 'Goals';
      case 'achievement_digest':
        return 'Achievements';
      default:
        return category;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 7) {
      return '${timestamp.day}/${timestamp.month}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  String _formatShortDate(DateTime date) {
    return '${date.day}/${date.month}';
  }

  void _showInsightDetail(Map<String, dynamic> insight) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                Text(
                  insight['title'] as String? ?? 'Insight',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),

                // Type & Time
                Row(
                  children: [
                    Chip(
                      label: Text(_formatCategoryName(
                        insight['type'] as String? ?? 'general',
                      )),
                      backgroundColor:
                          Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    ),
                    const Spacer(),
                    Text(
                      _formatTimestamp(
                        insight['createdAt'] as DateTime? ?? DateTime.now(),
                      ),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),

                // Message
                Text(
                  insight['message'] as String? ?? '',
                  style: const TextStyle(fontSize: 16, height: 1.6),
                ),
                const SizedBox(height: 24),

                // Action Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _takeAction(insight);
                    },
                    icon: const Icon(Icons.arrow_forward),
                    label: const Text('Take Action'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _takeAction(Map<String, dynamic> insight) {
    final type = insight['type'] as String? ?? 'general';

    switch (type) {
      case 'weekly_summary':
      case 'monthly_report':
        Navigator.of(context).pushNamed('/analytics/advanced-reports');
        break;
      case 'performance_alert':
        Navigator.of(context).pushNamed('/ai/predictive-interventions');
        break;
      case 'goal_reminder':
        Navigator.of(context).pushNamed('/goals');
        break;
      case 'achievement_digest':
        Navigator.of(context).pushNamed('/achievements');
        break;
      default:
        Navigator.of(context).pushNamed('/dashboard');
    }
  }

  Future<void> _toggleSchedule(InsightSchedule schedule, bool active) async {
    try {
      await _insightsService.updateSchedule(schedule.id, active: active);
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(active ? 'Schedule enabled' : 'Schedule disabled'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating schedule: $e')),
        );
      }
    }
  }

  void _showScheduleOptions(InsightSchedule schedule) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Schedule'),
              onTap: () {
                Navigator.pop(context);
                _showEditScheduleDialog(schedule);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete Schedule',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _deleteSchedule(schedule);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSchedule(InsightSchedule schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Schedule?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _insightsService.deleteSchedule(schedule.id);
        await _loadData();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Schedule deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting: $e')),
          );
        }
      }
    }
  }

  void _showCreateScheduleDialog(BuildContext context) {
    String selectedType = 'weekly_summary';
    String selectedFrequency = 'weekly';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create New Schedule'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Insight Type'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selectedType,
                items: const [
                  DropdownMenuItem(
                      value: 'weekly_summary', child: Text('Weekly Summary')),
                  DropdownMenuItem(
                      value: 'monthly_report', child: Text('Monthly Report')),
                  DropdownMenuItem(
                      value: 'performance_alert',
                      child: Text('Performance Alert')),
                  DropdownMenuItem(
                      value: 'goal_reminder', child: Text('Goal Reminder')),
                  DropdownMenuItem(
                      value: 'achievement_digest',
                      child: Text('Achievement Digest')),
                ],
                onChanged: (value) {
                  setDialogState(() => selectedType = value!);
                },
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Frequency'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selectedFrequency,
                items: const [
                  DropdownMenuItem(value: 'daily', child: Text('Daily')),
                  DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                  DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                ],
                onChanged: (value) {
                  setDialogState(() => selectedFrequency = value!);
                },
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _createSchedule(selectedType, selectedFrequency);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createSchedule(String type, String frequency) async {
    try {
      final userId = Provider.of<UserProvider>(context, listen: false).user?.id;
      if (userId == null) return;

      await _insightsService.createSchedule(
        userId: userId,
        type: type,
        frequency: frequency,
      );
      await _loadData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Schedule created successfully!'),
            backgroundColor: Colors.green,
          ),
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

  void _showEditScheduleDialog(InsightSchedule schedule) {
    // Similar to create but pre-filled
    _showCreateScheduleDialog(context);
  }
}
