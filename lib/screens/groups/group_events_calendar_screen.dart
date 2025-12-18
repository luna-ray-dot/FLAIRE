import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../models/group.dart';
import '../../models/group_event.dart';
import '../../services/group_event_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/ui/glass_card.dart';
import '../../config/responsive_typography.dart';

/// Screen for viewing and managing group events with calendar
class GroupEventsCalendarScreen extends StatefulWidget {
  const GroupEventsCalendarScreen({
    super.key,
    required this.group,
  });

  final Group group;

  @override
  State<GroupEventsCalendarScreen> createState() =>
      _GroupEventsCalendarScreenState();
}

class _GroupEventsCalendarScreenState extends State<GroupEventsCalendarScreen>
    with SingleTickerProviderStateMixin {
  final GroupEventService _eventService = GroupEventService();
  late TabController _tabController;

  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  CalendarFormat _calendarFormat = CalendarFormat.month;
  Map<DateTime, List<GroupEvent>> _eventsByDate = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final currentUserId = authProvider.user?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Group Events',
              style: ResponsiveTypography.headline2(context),
            ),
            Text(
              widget.group.name,
              style: const TextStyle(fontSize: 13),
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Calendar', icon: Icon(Icons.calendar_month, size: 20)),
            Tab(text: 'Upcoming', icon: Icon(Icons.upcoming, size: 20)),
            Tab(text: 'Past', icon: Icon(Icons.history, size: 20)),
          ],
        ),
        elevation: 0,
      ),
      body: StreamBuilder<List<GroupEvent>>(
        stream: _eventService.streamGroupEvents(groupId: widget.group.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error loading events: ${snapshot.error}'),
            );
          }

          final allEvents = snapshot.data ?? [];
          _buildEventsMap(allEvents);

          return TabBarView(
            controller: _tabController,
            children: [
              _buildCalendarView(allEvents),
              _buildUpcomingView(allEvents, currentUserId),
              _buildPastView(allEvents, currentUserId),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateEventDialog(currentUserId),
        icon: const Icon(Icons.add),
        label: const Text('Create Event'),
      ),
    );
  }

  void _buildEventsMap(List<GroupEvent> events) {
    _eventsByDate.clear();
    for (final event in events) {
      final date = DateTime(
        event.startTime.year,
        event.startTime.month,
        event.startTime.day,
      );

      if (_eventsByDate[date] == null) {
        _eventsByDate[date] = [];
      }
      _eventsByDate[date]!.add(event);
    }
  }

  Widget _buildCalendarView(List<GroupEvent> allEvents) {
    final selectedEvents = _eventsByDate[DateTime(
          _selectedDay.year,
          _selectedDay.month,
          _selectedDay.day,
        )] ??
        [];

    return Column(
      children: [
        GlassCard(
          margin: const EdgeInsets.all(16),
          child: TableCalendar<GroupEvent>(
            firstDay: DateTime.now().subtract(const Duration(days: 365)),
            lastDay: DateTime.now().add(const Duration(days: 365)),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            calendarFormat: _calendarFormat,
            eventLoader: (day) {
              final dateKey = DateTime(day.year, day.month, day.day);
              return _eventsByDate[dateKey] ?? [];
            },
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            onFormatChanged: (format) {
              setState(() {
                _calendarFormat = format;
              });
            },
            onPageChanged: (focusedDay) {
              _focusedDay = focusedDay;
            },
            calendarStyle: CalendarStyle(
              markersMaxCount: 3,
              markerDecoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
            ),
            headerStyle: HeaderStyle(
              formatButtonVisible: true,
              titleCentered: true,
              formatButtonShowsNext: false,
              formatButtonDecoration: BoxDecoration(
                color: Theme.of(context).primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              formatButtonTextStyle: const TextStyle(color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.event, size: 18, color: Colors.grey.shade600),
              const SizedBox(width: 8),
              Text(
                '${selectedEvents.length} event(s) on ${DateFormat.yMMMd().format(_selectedDay)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: selectedEvents.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.event_busy,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No events on this day',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: selectedEvents.length,
                  itemBuilder: (context, index) {
                    final event = selectedEvents[index];
                    return _buildEventCard(event);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildUpcomingView(List<GroupEvent> allEvents, String currentUserId) {
    final upcomingEvents = allEvents.where((e) => e.isUpcoming).toList()
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    if (upcomingEvents.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_available,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No upcoming events',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create an event to get started!',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: upcomingEvents.length,
      itemBuilder: (context, index) {
        final event = upcomingEvents[index];
        return _buildEventCard(event, showRSVP: true);
      },
    );
  }

  Widget _buildPastView(List<GroupEvent> allEvents, String currentUserId) {
    final pastEvents = allEvents.where((e) => e.hasEnded).toList()
      ..sort((a, b) => b.startTime.compareTo(a.startTime));

    if (pastEvents.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              'No past events',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: pastEvents.length,
      itemBuilder: (context, index) {
        final event = pastEvents[index];
        return _buildEventCard(event, isPast: true);
      },
    );
  }

  Widget _buildEventCard(
    GroupEvent event, {
    bool showRSVP = false,
    bool isPast = false,
  }) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final currentUserId = authProvider.user?.id ?? '';
    final userRsvp = event.rsvps[currentUserId];
    final rsvpCounts = event.rsvpCounts;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event header
          Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _getEventColor(event).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        DateFormat.d().format(event.startTime),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: _getEventColor(event),
                        ),
                      ),
                      Text(
                        DateFormat.MMM().format(event.startTime),
                        style: TextStyle(
                          fontSize: 12,
                          color: _getEventColor(event),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 14,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          DateFormat.jm().format(event.startTime),
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        if (event.endTime != null) ...[
                          Text(
                            ' - ${DateFormat.jm().format(event.endTime!)}',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (event.location != null && event.location!.isNotEmpty)
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 14,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              event.location!,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (isPast)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Ended',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          if (event.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              event.description,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 12),
          // RSVP info
          Row(
            children: [
              _buildRsvpChip(
                '✅ ${rsvpCounts[RSVPStatus.yes] ?? 0} Going',
                Colors.green,
              ),
              const SizedBox(width: 8),
              _buildRsvpChip(
                '❓ ${rsvpCounts[RSVPStatus.maybe] ?? 0} Maybe',
                Colors.orange,
              ),
              const SizedBox(width: 8),
              _buildRsvpChip(
                '❌ ${rsvpCounts[RSVPStatus.no] ?? 0} Can\'t Go',
                Colors.red,
              ),
            ],
          ),
          if (showRSVP && !isPast) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildRsvpButton(
                    event,
                    currentUserId,
                    RSVPStatus.yes,
                    'Going',
                    Icons.check_circle,
                    Colors.green,
                    userRsvp == RSVPStatus.yes,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildRsvpButton(
                    event,
                    currentUserId,
                    RSVPStatus.maybe,
                    'Maybe',
                    Icons.help,
                    Colors.orange,
                    userRsvp == RSVPStatus.maybe,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildRsvpButton(
                    event,
                    currentUserId,
                    RSVPStatus.no,
                    'Can\'t Go',
                    Icons.cancel,
                    Colors.red,
                    userRsvp == RSVPStatus.no,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRsvpChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRsvpButton(
    GroupEvent event,
    String currentUserId,
    RSVPStatus status,
    String label,
    IconData icon,
    Color color,
    bool isSelected,
  ) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final userName = authProvider.user?.username ?? 'User';

    return OutlinedButton.icon(
      onPressed: () async {
        try {
          await _eventService.rsvp(
            groupId: widget.group.id,
            eventId: event.id,
            userId: currentUserId,
            userName: userName,
            status: status,
          );

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('RSVP updated to: $label'),
                backgroundColor: color,
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      },
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: OutlinedButton.styleFrom(
        foregroundColor: isSelected ? Colors.white : color,
        backgroundColor: isSelected ? color : color.withValues(alpha: 0.05),
        side: BorderSide(
          color: isSelected ? color : color.withValues(alpha: 0.3),
          width: isSelected ? 2 : 1,
        ),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      ),
    );
  }

  Color _getEventColor(GroupEvent event) {
    // You can implement event type colors here
    if (event.hasEnded) return Colors.grey;
    if (event.isInProgress) return Colors.orange;
    return Colors.blue;
  }

  void _showCreateEventDialog(String currentUserId) {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final locationController = TextEditingController();
    DateTime selectedStartTime = DateTime.now().add(const Duration(hours: 1));
    DateTime? selectedEndTime;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create Event'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'Event Title *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  decoration: const InputDecoration(
                    labelText: 'Description',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: locationController,
                  decoration: const InputDecoration(
                    labelText: 'Location (optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_on),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Start Time'),
                  subtitle:
                      Text(DateFormat.yMd().add_jm().format(selectedStartTime)),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedStartTime,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );

                    if (date != null && context.mounted) {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(selectedStartTime),
                      );

                      if (time != null) {
                        setDialogState(() {
                          selectedStartTime = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          );
                        });
                      }
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: const Text('End Time (optional)'),
                  subtitle: Text(
                    selectedEndTime != null
                        ? DateFormat.yMd().add_jm().format(selectedEndTime!)
                        : 'Not set',
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedEndTime ?? selectedStartTime,
                      firstDate: selectedStartTime,
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );

                    if (date != null && context.mounted) {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(
                            selectedEndTime ?? selectedStartTime),
                      );

                      if (time != null) {
                        setDialogState(() {
                          selectedEndTime = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          );
                        });
                      }
                    }
                  },
                  trailing: selectedEndTime != null
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setDialogState(() {
                              selectedEndTime = null;
                            });
                          },
                        )
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (titleController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter an event title'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  final authProvider =
                      Provider.of<AuthProvider>(context, listen: false);
                  final userName = authProvider.user?.username ?? 'User';

                  await _eventService.createEvent(
                    groupId: widget.group.id,
                    title: titleController.text.trim(),
                    description: descController.text.trim(),
                    startTime: selectedStartTime,
                    endTime: selectedEndTime,
                    location: locationController.text.trim().isEmpty
                        ? null
                        : locationController.text.trim(),
                    createdBy: currentUserId,
                    createdByName: userName,
                  );

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Event created successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error creating event: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}
