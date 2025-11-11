import 'package:flutter/material.dart';
import '../../services/group_event_service.dart';
import '../../config/responsive_typography.dart';
import 'package:intl/intl.dart';

/// Dialog to create a new event
class CreateEventDialog extends StatefulWidget {
  final String groupId;
  final String userId;
  final String userName;

  const CreateEventDialog({
    super.key,
    required this.groupId,
    required this.userId,
    required this.userName,
  });

  @override
  State<CreateEventDialog> createState() => _CreateEventDialogState();
}

class _CreateEventDialogState extends State<CreateEventDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final GroupEventService _eventService = GroupEventService();

  DateTime? _startDateTime;
  DateTime? _endDateTime;
  bool _isCreating = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _selectStartDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: now.hour + 1, minute: 0),
    );

    if (time != null && mounted) {
      setState(() {
        _startDateTime = DateTime(
          date.year,
          date.month,
          date.day,
          time.hour,
          time.minute,
        );

        // Clear end time if it's before start time
        if (_endDateTime != null && _endDateTime!.isBefore(_startDateTime!)) {
          _endDateTime = null;
        }
      });
    }
  }

  Future<void> _selectEndDateTime() async {
    if (_startDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select start time first'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final date = await showDatePicker(
      context: context,
      initialDate: _startDateTime!,
      firstDate: _startDateTime!,
      lastDate: _startDateTime!.add(const Duration(days: 30)),
    );

    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        _startDateTime!.add(const Duration(hours: 1)),
      ),
    );

    if (time != null && mounted) {
      final endTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );

      if (endTime.isBefore(_startDateTime!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('End time must be after start time'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() => _endDateTime = endTime);
    }
  }

  Future<void> _createEvent() async {
    if (!_formKey.currentState!.validate()) return;

    if (_startDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select start time'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isCreating = true);

    try {
      final event = await _eventService.createEvent(
        groupId: widget.groupId,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        startTime: _startDateTime!,
        endTime: _endDateTime,
        location: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        createdBy: widget.userId,
        createdByName: widget.userName,
      );

      if (mounted) {
        Navigator.pop(context, event);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Event created!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500, maxHeight: 600),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Icon(
                        Icons.event,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Create Event',
                          style: ResponsiveTypography.headline3(context),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Title
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(
                      labelText: 'Event Title',
                      hintText: 'Study Session, Group Meet-up, etc.',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.title),
                    ),
                    maxLength: 100,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter event title';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'What is this event about?',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.description),
                    ),
                    maxLines: 3,
                    maxLength: 500,
                  ),

                  const SizedBox(height: 16),

                  // Location
                  TextFormField(
                    controller: _locationController,
                    decoration: const InputDecoration(
                      labelText: 'Location (Optional)',
                      hintText: 'Library, Zoom link, etc.',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    maxLength: 200,
                  ),

                  const SizedBox(height: 16),

                  // Start Date/Time
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.access_time),
                    title: const Text('Start Time'),
                    subtitle: Text(
                      _startDateTime == null
                          ? 'Tap to select'
                          : DateFormat('MMM d, y • h:mm a')
                              .format(_startDateTime!),
                    ),
                    trailing: _startDateTime == null
                        ? const Icon(Icons.chevron_right)
                        : IconButton(
                            onPressed: () {
                              setState(() => _startDateTime = null);
                            },
                            icon: const Icon(Icons.clear),
                          ),
                    onTap: _selectStartDateTime,
                  ),

                  const Divider(),

                  // End Date/Time
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_available),
                    title: const Text('End Time (Optional)'),
                    subtitle: Text(
                      _endDateTime == null
                          ? 'Tap to select'
                          : DateFormat('MMM d, y • h:mm a')
                              .format(_endDateTime!),
                    ),
                    trailing: _endDateTime == null
                        ? const Icon(Icons.chevron_right)
                        : IconButton(
                            onPressed: () {
                              setState(() => _endDateTime = null);
                            },
                            icon: const Icon(Icons.clear),
                          ),
                    onTap: _selectEndDateTime,
                  ),

                  const SizedBox(height: 24),

                  // Create button
                  ElevatedButton(
                    onPressed: _isCreating ? null : _createEvent,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                    child: _isCreating
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Create Event'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
