import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import '../../models/group_event.dart';
import '../../services/group_events_service.dart';
import '../../widgets/groups/calendar_event_card.dart';
import '../../widgets/groups/event_creation_sheet.dart';
import '../../theme/app_theme.dart';

/// Screen displaying group events calendar
class GroupCalendarScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupCalendarScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupCalendarScreen> createState() => _GroupCalendarScreenState();
}

class _GroupCalendarScreenState extends State<GroupCalendarScreen> {
  final GroupEventsService _eventsService = GroupEventsService();

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  List<GroupEvent> _allEvents = [];
  List<GroupEvent> _selectedDateEvents = [];
  bool _isLoading = true;
  String? _errorMessage;

  // Filter options
  bool _showPastEvents = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay;
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Get events for the current month and next month
      final startDate = DateTime(_focusedDay.year, _focusedDay.month - 1, 1);
      final endDate = DateTime(_focusedDay.year, _focusedDay.month + 2, 0);

      final events = await _eventsService.getEventsInRange(
        widget.groupId,
        startDate,
        endDate,
      );

      setState(() {
        _allEvents = events;
        _updateSelectedDateEvents();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to load events: $e';
        _isLoading = false;
      });
    }
  }

  void _updateSelectedDateEvents() {
    if (_selectedDay == null) {
      _selectedDateEvents = [];
      return;
    }

    final selectedDate = DateTime(
      _selectedDay!.year,
      _selectedDay!.month,
      _selectedDay!.day,
    );

    _selectedDateEvents = _allEvents.where((event) {
      final eventDate = DateTime(
        event.startTime.year,
        event.startTime.month,
        event.startTime.day,
      );

      final matchesDate = eventDate.isAtSameMomentAs(selectedDate);
      final matchesPastFilter =
          _showPastEvents || !event.hasEnded || event.isInProgress;

      return matchesDate && matchesPastFilter;
    }).toList();

    // Sort by start time
    _selectedDateEvents.sort((a, b) => a.startTime.compareTo(b.startTime));
  }

  List<GroupEvent> _getEventsForDay(DateTime day) {
    final dayDate = DateTime(day.year, day.month, day.day);

    return _allEvents.where((event) {
      final eventDate = DateTime(
        event.startTime.year,
        event.startTime.month,
        event.startTime.day,
      );
      return eventDate.isAtSameMomentAs(dayDate);
    }).toList();
  }

  Future<void> _showEventCreationSheet() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => EventCreationSheet(
        groupId: widget.groupId,
        initialDate: _selectedDay ?? DateTime.now(),
      ),
    );

    if (result == true) {
      await _loadEvents();
    }
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (!isSameDay(_selectedDay, selectedDay)) {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
        _updateSelectedDateEvents();
      });
    }
  }

  void _onPageChanged(DateTime focusedDay) {
    setState(() {
      _focusedDay = focusedDay;
    });
    _loadEvents(); // Load events for new month
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.groupName),
            Text(
              'Events Calendar',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: 'Go to Today',
            onPressed: () {
              setState(() {
                _focusedDay = DateTime.now();
                _selectedDay = DateTime.now();
                _updateSelectedDateEvents();
              });
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              if (value == 'show_past') {
                setState(() {
                  _showPastEvents = !_showPastEvents;
                  _updateSelectedDateEvents();
                });
              }
            },
            itemBuilder: (context) => [
              CheckedPopupMenuItem(
                value: 'show_past',
                checked: _showPastEvents,
                child: const Text('Show Past Events'),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErrorView()
              : _buildCalendarView(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showEventCreationSheet,
        icon: const Icon(Icons.add),
        label: const Text('New Event'),
        backgroundColor: AppTheme.primaryColor,
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            _errorMessage ?? 'An error occurred',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadEvents,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarView() {
    return Column(
      children: [
        // Calendar widget
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: TableCalendar<GroupEvent>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            calendarFormat: _calendarFormat,
            eventLoader: _getEventsForDay,
            startingDayOfWeek: StartingDayOfWeek.monday,
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: AppTheme.primaryColor,
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                color: AppTheme.accentColor,
                shape: BoxShape.circle,
              ),
              markersMaxCount: 3,
              outsideDaysVisible: false,
            ),
            headerStyle: const HeaderStyle(
              formatButtonVisible: true,
              titleCentered: true,
              formatButtonShowsNext: false,
            ),
            onDaySelected: _onDaySelected,
            onPageChanged: _onPageChanged,
            onFormatChanged: (format) {
              if (_calendarFormat != format) {
                setState(() {
                  _calendarFormat = format;
                });
              }
            },
          ),
        ),

        // Selected date and event count
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            border: Border(
              bottom: BorderSide(
                color: AppTheme.primaryColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedDay != null
                    ? DateFormat('EEEE, MMMM d, y').format(_selectedDay!)
                    : 'Select a date',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_selectedDateEvents.length} ${_selectedDateEvents.length == 1 ? 'event' : 'events'}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Events list for selected date
        Expanded(
          child: _selectedDateEvents.isEmpty
              ? _buildNoEventsView()
              : RefreshIndicator(
                  onRefresh: _loadEvents,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _selectedDateEvents.length,
                    itemBuilder: (context, index) {
                      final event = _selectedDateEvents[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: CalendarEventCard(
                          event: event,
                          onTap: () => _showEventDetails(event),
                          onRsvpChanged: () => _loadEvents(),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildNoEventsView() {
    final isToday = _selectedDay != null &&
        _selectedDay!.year == DateTime.now().year &&
        _selectedDay!.month == DateTime.now().month &&
        _selectedDay!.day == DateTime.now().day;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_note,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            isToday ? 'No events today' : 'No events on this date',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to create an event',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  void _showEventDetails(GroupEvent event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Event header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primaryColor,
                    AppTheme.primaryColor.withValues(alpha: 0.7),
                  ],
                ),
              ),
              child: Row(
                children: [
                  Text(
                    _getEventTypeEmoji(event),
                    style: const TextStyle(fontSize: 32),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getEventStatusText(event),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Event details
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (event.description.isNotEmpty) ...[
                      const Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(event.description),
                      const SizedBox(height: 20),
                    ],

                    _buildDetailRow(
                      Icons.access_time,
                      'Time',
                      '${DateFormat('h:mm a').format(event.startTime)}'
                          '${event.endTime != null ? ' - ${DateFormat('h:mm a').format(event.endTime!)}' : ''}',
                    ),

                    if (event.location != null && event.location!.isNotEmpty)
                      _buildDetailRow(
                        Icons.location_on,
                        'Location',
                        event.location!,
                      ),

                    _buildDetailRow(
                      Icons.person,
                      'Created by',
                      event.createdByName,
                    ),

                    const SizedBox(height: 20),
                    const Divider(),
                    const SizedBox(height: 20),

                    // RSVP section
                    CalendarEventCard(
                      event: event,
                      onRsvpChanged: () {
                        Navigator.pop(context);
                        _loadEvents();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppTheme.primaryColor),
          const SizedBox(width: 12),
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
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getEventTypeEmoji(GroupEvent event) {
    // Basic emoji mapping - can be enhanced based on event metadata
    if (event.metadata['type'] == 'study') return '📚';
    if (event.metadata['type'] == 'exam') return '📝';
    if (event.metadata['type'] == 'tournament') return '🏆';
    if (event.metadata['type'] == 'meeting') return '👥';
    return '📅';
  }

  String _getEventStatusText(GroupEvent event) {
    if (event.isCancelled) return 'Cancelled';
    if (event.hasEnded) return 'Ended';
    if (event.isInProgress) return 'In Progress';
    if (event.isUpcoming) {
      final duration = event.startTime.difference(DateTime.now());
      if (duration.inDays > 0) {
        return 'Starts in ${duration.inDays} ${duration.inDays == 1 ? 'day' : 'days'}';
      } else if (duration.inHours > 0) {
        return 'Starts in ${duration.inHours} ${duration.inHours == 1 ? 'hour' : 'hours'}';
      } else {
        return 'Starts in ${duration.inMinutes} minutes';
      }
    }
    return '';
  }
}
