// ignore_for_file: duplicate_import
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/advanced_ai_service.dart';
import '../../models/ai_models.dart';
import '../../widgets/ui/glass_card.dart';
import '../../widgets/ui/loading_widget.dart';
import '../../widgets/ui/error_widget.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/ui/glass_card.dart';

class SmartStudySchedulingScreen extends StatefulWidget {
  const SmartStudySchedulingScreen({super.key});

  @override
  State<SmartStudySchedulingScreen> createState() =>
      _SmartStudySchedulingScreenState();
}

class _SmartStudySchedulingScreenState
    extends State<SmartStudySchedulingScreen> {
  DateTime _selectedDate = DateTime.now();
  String _selectedSubject = 'all';
  // Removed unused _studyDuration field
  String _preferredTime = 'morning';

  @override
  void initState() {
    super.initState();
    _loadStudySchedule();
  }

  Future<void> _loadStudySchedule() async {
    final service = context.read<AdvancedAIService>();
    await service.getStudySchedule();
  }

  @override
  Widget build(BuildContext context) {
    // Uses onboarding gradient via Theme colorScheme directly

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Smart Study Scheduling',
          style: glassTextStyle(
            ResponsiveTypography.headline1(context),
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: _showCreateScheduleDialog,
          ),
        ],
      ),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.08),
              Theme.of(context).colorScheme.tertiary.withValues(alpha: 0.08),
            ],
          ),
        ),
        child: Column(
          children: [
            _buildDateSelector(),
            _buildFilters(),
            Expanded(
              child: Consumer<AdvancedAIService>(
                builder: (context, service, child) {
                  if (service.isLoading) {
                    return const LoadingWidget();
                  }

                  if (service.hasError) {
                    return ErrorDisplay(
                      message: service.errorMessage ??
                          'Failed to load study schedule',
                      onRetry: _loadStudySchedule,
                    );
                  }

                  final schedule = _filterSchedule(service.studySchedule);

                  if (schedule.isEmpty) {
                    return _buildEmptyState();
                  }

                  return RefreshIndicator(
                    onRefresh: _loadStudySchedule,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: schedule.length,
                      itemBuilder: (context, index) {
                        final session = schedule[index];
                        return _buildScheduleItem(session);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Selected Date: ${_formatDate(_selectedDate)}',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          ElevatedButton.icon(
            onPressed: _selectDate,
            icon: const Icon(Icons.calendar_today),
            label: const Text('Change Date'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _selectedSubject,
              decoration: const InputDecoration(
                labelText: 'Subject',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Subjects')),
                DropdownMenuItem(value: 'math', child: Text('Mathematics')),
                DropdownMenuItem(value: 'science', child: Text('Science')),
                DropdownMenuItem(value: 'history', child: Text('History')),
                DropdownMenuItem(
                    value: 'literature', child: Text('Literature')),
                DropdownMenuItem(value: 'language', child: Text('Language')),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedSubject = value ?? 'all';
                });
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<String>(
              initialValue: _preferredTime,
              decoration: const InputDecoration(
                labelText: 'Time',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
              items: const [
                DropdownMenuItem(value: 'morning', child: Text('Morning')),
                DropdownMenuItem(value: 'afternoon', child: Text('Afternoon')),
                DropdownMenuItem(value: 'evening', child: Text('Evening')),
                DropdownMenuItem(value: 'night', child: Text('Night')),
              ],
              onChanged: (value) {
                setState(() {
                  _preferredTime = value ?? 'morning';
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.schedule_outlined,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Study Sessions Scheduled',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Let AI create an optimal study schedule for you based on your learning patterns',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showCreateScheduleDialog,
            icon: const Icon(Icons.add),
            label: const Text('Create Schedule'),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleItem(StudySession session) {
    final isCompleted = session.status == 'completed';
    final isInProgress = session.status == 'in_progress';
    final isUpcoming = session.status == 'scheduled';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openSession(session),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: _getStatusColor(session.status)
                          .withValues(alpha: 0.1),
                    ),
                    child: Icon(
                      _getStatusIcon(session.status),
                      color: _getStatusColor(session.status),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.subject,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                        Text(
                          session.topic,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.grey[600],
                                  ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(session.status)
                          .withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      session.status.toUpperCase(),
                      style: TextStyle(
                        color: _getStatusColor(session.status),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Time and duration
              Row(
                children: [
                  Icon(
                    Icons.schedule,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${_formatTime(session.startTime)} - ${_formatTime(session.endTime)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.timer,
                    size: 16,
                    color: Colors.grey[600],
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${session.duration} min',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // AI recommendations
              if (session.aiRecommendations.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            size: 16,
                            color: Colors.blue[600],
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'AI Recommendations:',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue[700],
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      ...session.aiRecommendations
                          .map((recommendation) => Padding(
                                padding: const EdgeInsets.only(bottom: 2),
                                child: Text(
                                  '• $recommendation',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Colors.blue[600],
                                      ),
                                ),
                              )),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Progress bar for in-progress sessions
              if (isInProgress) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Progress',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                        ),
                        Text(
                          '${session.progress}%',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: session.progress / 100,
                      backgroundColor: Colors.grey[300],
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Colors.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // Action buttons
              Row(
                children: [
                  if (isUpcoming) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _startSession(session),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Start'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _rescheduleSession(session),
                        icon: const Icon(Icons.schedule),
                        label: const Text('Reschedule'),
                      ),
                    ),
                  ] else if (isInProgress) ...[
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _continueSession(session),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Continue'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pauseSession(session),
                        icon: const Icon(Icons.pause),
                        label: const Text('Pause'),
                      ),
                    ),
                  ] else if (isCompleted) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _reviewSession(session),
                        icon: const Icon(Icons.rate_review),
                        label: const Text('Review'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _repeatSession(session),
                        icon: const Icon(Icons.repeat),
                        label: const Text('Repeat'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreateScheduleDialog() {
    final topicController = TextEditingController();
    String subject = 'math';
    int duration = 60;
    String timePreference = 'morning';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create Study Session'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: subject,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'math', child: Text('Mathematics')),
                  DropdownMenuItem(value: 'science', child: Text('Science')),
                  DropdownMenuItem(value: 'history', child: Text('History')),
                  DropdownMenuItem(
                      value: 'literature', child: Text('Literature')),
                  DropdownMenuItem(value: 'language', child: Text('Language')),
                ],
                onChanged: (value) {
                  subject = value ?? 'math';
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: topicController,
                decoration: const InputDecoration(
                  labelText: 'Topic',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Duration: '),
                  Expanded(
                    child: Slider(
                      value: duration.toDouble(),
                      min: 15,
                      max: 180,
                      divisions: 11,
                      label: '$duration min',
                      onChanged: (value) {
                        setState(() {
                          duration = value.round();
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: timePreference,
                decoration: const InputDecoration(
                  labelText: 'Time Preference',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'morning', child: Text('Morning')),
                  DropdownMenuItem(
                      value: 'afternoon', child: Text('Afternoon')),
                  DropdownMenuItem(value: 'evening', child: Text('Evening')),
                  DropdownMenuItem(value: 'night', child: Text('Night')),
                ],
                onChanged: (value) {
                  timePreference = value ?? 'morning';
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _createSession(
              subject,
              topicController.text.trim(),
              duration,
              timePreference,
            ),
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );

    if (date != null) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  Future<void> _createSession(
      String subject, String topic, int duration, String timePreference) async {
    if (topic.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a topic')),
      );
      return;
    }

    final service = context.read<AdvancedAIService>();

    try {
      await service.createStudySession(
        subject: subject,
        topic: topic,
        duration: duration,
        preferredTime: timePreference,
        date: _selectedDate,
      );

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Study session created successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create session: $e')),
        );
      }
    }
  }

  Future<void> _startSession(StudySession session) async {
    final service = context.read<AdvancedAIService>();

    try {
      await service.startStudySession(session.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Study session started!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start session: $e')),
        );
      }
    }
  }

  Future<void> _continueSession(StudySession session) async {
    // Navigate to study session screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Continuing study session...')),
    );
  }

  Future<void> _pauseSession(StudySession session) async {
    final service = context.read<AdvancedAIService>();

    try {
      await service.pauseStudySession(session.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Study session paused')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to pause session: $e')),
        );
      }
    }
  }

  void _rescheduleSession(StudySession session) {
    showDialog(
      context: context,
      builder: (context) => _RescheduleDialog(
        session: session,
        onReschedule: (newDateTime) async {
          try {
            final service = context.read<AdvancedAIService>();
            await service.rescheduleStudySession(session.id, newDateTime);

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text('Session rescheduled successfully!')),
              );
              Navigator.of(context).pop();
              _loadStudySchedule(); // Refresh the schedule
            }
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Failed to reschedule session: $e')),
              );
            }
          }
        },
      ),
    );
  }

  void _reviewSession(StudySession session) {
    Navigator.of(context).pushNamed('/session-review', arguments: session);
  }

  void _repeatSession(StudySession session) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Repeat Session'),
        content: const Text('Create a new session based on this one?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              try {
                final service = context.read<AdvancedAIService>();
                await service.repeatStudySession(session.id);

                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('New session created!')),
                  );
                  _loadStudySchedule(); // Refresh the schedule
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text('Failed to create repeat session: $e')),
                  );
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _openSession(StudySession session) {
    Navigator.of(context).pushNamed('/session-detail', arguments: session);
  }

  List<StudySession> _filterSchedule(List<StudySession> schedule) {
    var filteredSchedule = schedule;

    // Filter by date
    filteredSchedule = filteredSchedule
        .where((session) =>
            session.startTime.year == _selectedDate.year &&
            session.startTime.month == _selectedDate.month &&
            session.startTime.day == _selectedDate.day)
        .toList();

    // Filter by subject
    if (_selectedSubject != 'all') {
      filteredSchedule = filteredSchedule
          .where((session) => session.subject.toLowerCase() == _selectedSubject)
          .toList();
    }

    // Sort by start time
    filteredSchedule.sort((a, b) => a.startTime.compareTo(b.startTime));

    return filteredSchedule;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'in_progress':
        return Colors.blue;
      case 'scheduled':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Icons.check_circle;
      case 'in_progress':
        return Icons.play_circle;
      case 'scheduled':
        return Icons.schedule;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

class _RescheduleDialog extends StatefulWidget {
  const _RescheduleDialog({
    required this.session,
    required this.onReschedule,
  });
  final StudySession session;
  final Function(DateTime) onReschedule;

  @override
  State<_RescheduleDialog> createState() => _RescheduleDialogState();
}

class _RescheduleDialogState extends State<_RescheduleDialog> {
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.session.startTime;
    _selectedTime = TimeOfDay.fromDateTime(widget.session.startTime);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reschedule Session'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('Date'),
            subtitle: Text(
                '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}'),
            trailing: const Icon(Icons.calendar_today),
            onTap: _selectDate,
          ),
          ListTile(
            title: const Text('Time'),
            subtitle: Text(_selectedTime.format(context)),
            trailing: const Icon(Icons.access_time),
            onTap: _selectTime,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final newDateTime = DateTime(
              _selectedDate.year,
              _selectedDate.month,
              _selectedDate.day,
              _selectedTime.hour,
              _selectedTime.minute,
            );
            widget.onReschedule(newDateTime);
            Navigator.of(context).pop();
          },
          child: const Text('Reschedule'),
        ),
      ],
    );
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() {
        _selectedDate = date;
      });
    }
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );

    if (time != null) {
      setState(() {
        _selectedTime = time;
      });
    }
  }
}
