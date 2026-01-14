import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:ui';

/// WhatsApp/Telegram-style message scheduler
/// Allows users to schedule messages for future delivery
class MessageSchedulerSheet extends StatefulWidget {
  final DateTime? initialDateTime;
  final Function(DateTime scheduledTime) onSchedule;
  final VoidCallback onCancel;
  final DateTime? minDateTime;
  final Duration maxScheduleDuration;

  const MessageSchedulerSheet({
    super.key,
    this.initialDateTime,
    required this.onSchedule,
    required this.onCancel,
    this.minDateTime,
    this.maxScheduleDuration = const Duration(days: 365),
  });

  @override
  State<MessageSchedulerSheet> createState() => _MessageSchedulerSheetState();
}

class _MessageSchedulerSheetState extends State<MessageSchedulerSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  int _selectedPresetIndex = -1;

  final List<_SchedulePreset> _presets = [
    _SchedulePreset(
      label: 'Tonight',
      icon: Icons.nightlight_round,
      time: TimeOfDay(hour: 21, minute: 0),
      isToday: true,
    ),
    _SchedulePreset(
      label: 'Tomorrow morning',
      icon: Icons.wb_sunny,
      time: TimeOfDay(hour: 9, minute: 0),
      daysOffset: 1,
    ),
    _SchedulePreset(
      label: 'Tomorrow evening',
      icon: Icons.nights_stay,
      time: TimeOfDay(hour: 18, minute: 0),
      daysOffset: 1,
    ),
    _SchedulePreset(
      label: 'Next Monday',
      icon: Icons.calendar_today,
      time: TimeOfDay(hour: 9, minute: 0),
      nextWeekday: DateTime.monday,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();

    final now = DateTime.now();
    _selectedDate = widget.initialDateTime ?? now;
    _selectedTime = widget.initialDateTime != null
        ? TimeOfDay.fromDateTime(widget.initialDateTime!)
        : TimeOfDay(hour: now.hour + 1, minute: 0);

    // Ensure selected time is in the future
    _validateDateTime();
  }

  void _validateDateTime() {
    final now = DateTime.now();
    final selectedDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    if (selectedDateTime.isBefore(now)) {
      // Move to next valid time
      if (_selectedDate.day == now.day) {
        _selectedTime = TimeOfDay(hour: now.hour + 1, minute: 0);
        if (_selectedTime.hour >= 24) {
          _selectedDate = _selectedDate.add(const Duration(days: 1));
          _selectedTime = const TimeOfDay(hour: 9, minute: 0);
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final maxDate = now.add(widget.maxScheduleDuration);

    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now,
      lastDate: maxDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: Colors.blue.shade400,
              surface: Colors.grey.shade900,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (date != null) {
      setState(() {
        _selectedDate = date;
        _selectedPresetIndex = -1;
        _validateDateTime();
      });
    }
  }

  Future<void> _selectTime() async {
    HapticFeedback.selectionClick();

    final time = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.dark(
              primary: Colors.blue.shade400,
              surface: Colors.grey.shade900,
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (time != null) {
      setState(() {
        _selectedTime = time;
        _selectedPresetIndex = -1;
        _validateDateTime();
      });
    }
  }

  void _selectPreset(int index) {
    HapticFeedback.selectionClick();
    final preset = _presets[index];
    final now = DateTime.now();

    DateTime date;
    if (preset.isToday) {
      date = now;
    } else if (preset.daysOffset != null) {
      date = now.add(Duration(days: preset.daysOffset!));
    } else if (preset.nextWeekday != null) {
      date = now;
      while (date.weekday != preset.nextWeekday) {
        date = date.add(const Duration(days: 1));
      }
    } else {
      date = now;
    }

    setState(() {
      _selectedDate = date;
      _selectedTime = preset.time;
      _selectedPresetIndex = index;
      _validateDateTime();
    });
  }

  void _scheduleMessage() {
    HapticFeedback.mediumImpact();
    final scheduledTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    widget.onSchedule(scheduledTime);
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return 'Today';
    } else if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      return 'Tomorrow';
    } else {
      final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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
      return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
    }
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0,
              MediaQuery.of(context).size.height * 0.5 * _slideAnimation.value),
          child: child,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade900.withValues(alpha: 0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.1),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Header
                _buildHeader(),

                // Presets
                _buildPresets(),

                // Custom date/time picker
                _buildCustomPicker(),

                // Preview
                _buildPreview(),

                // Actions
                _buildActions(),

                SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.schedule,
              color: Colors.blue.shade300,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Schedule Message',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Message will be sent at the scheduled time',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: widget.onCancel,
            icon: Icon(
              Icons.close,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresets() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick select',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(_presets.length, (index) {
              final preset = _presets[index];
              final isSelected = _selectedPresetIndex == index;

              return GestureDetector(
                onTap: () => _selectPreset(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.blue.withValues(alpha: 0.3)
                        : Colors.white.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? Colors.blue.shade400
                          : Colors.white.withValues(alpha: 0.1),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        preset.icon,
                        size: 16,
                        color: isSelected
                            ? Colors.blue.shade300
                            : Colors.white.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        preset.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                          color: isSelected
                              ? Colors.blue.shade200
                              : Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomPicker() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _selectDate,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 20,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Date',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                          Text(
                            _formatDate(_selectedDate),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _selectTime,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 20,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Time',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.5),
                            ),
                          ),
                          Text(
                            _formatTime(_selectedTime),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    final scheduledDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    final duration = scheduledDateTime.difference(DateTime.now());

    String durationText;
    if (duration.inDays > 0) {
      durationText =
          'in ${duration.inDays} day${duration.inDays > 1 ? 's' : ''}';
    } else if (duration.inHours > 0) {
      durationText =
          'in ${duration.inHours} hour${duration.inHours > 1 ? 's' : ''}';
    } else if (duration.inMinutes > 0) {
      durationText =
          'in ${duration.inMinutes} minute${duration.inMinutes > 1 ? 's' : ''}';
    } else {
      durationText = 'now';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.blue.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.schedule_send,
            color: Colors.blue.shade300,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 14),
                children: [
                  TextSpan(
                    text: 'Will be sent ',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  TextSpan(
                    text: durationText,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.blue.shade300,
                    ),
                  ),
                  TextSpan(
                    text:
                        ' (${_formatDate(_selectedDate)} at ${_formatTime(_selectedTime)})',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.5),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: widget.onCancel,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _scheduleMessage,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.schedule_send, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Schedule Message',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SchedulePreset {
  final String label;
  final IconData icon;
  final TimeOfDay time;
  final bool isToday;
  final int? daysOffset;
  final int? nextWeekday;

  _SchedulePreset({
    required this.label,
    required this.icon,
    required this.time,
    this.isToday = false,
    this.daysOffset,
    this.nextWeekday,
  });
}

/// Scheduled message indicator badge
class ScheduledMessageBadge extends StatelessWidget {
  final DateTime scheduledTime;
  final VoidCallback? onTap;
  final VoidCallback? onCancel;
  final bool isCompact;

  const ScheduledMessageBadge({
    super.key,
    required this.scheduledTime,
    this.onTap,
    this.onCancel,
    this.isCompact = false,
  });

  String _formatScheduledTime() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final scheduledDay = DateTime(
      scheduledTime.year,
      scheduledTime.month,
      scheduledTime.day,
    );

    String dayText;
    if (scheduledDay == today) {
      dayText = 'Today';
    } else if (scheduledDay == tomorrow) {
      dayText = 'Tomorrow';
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
      dayText = '${scheduledTime.day} ${months[scheduledTime.month - 1]}';
    }

    final hour = scheduledTime.hour % 12 == 0 ? 12 : scheduledTime.hour % 12;
    final minute = scheduledTime.minute.toString().padLeft(2, '0');
    final period = scheduledTime.hour < 12 ? 'AM' : 'PM';

    return '$dayText at $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    if (isCompact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.schedule,
              size: 12,
              color: Colors.orange.shade300,
            ),
            const SizedBox(width: 4),
            Text(
              _formatScheduledTime(),
              style: TextStyle(
                fontSize: 11,
                color: Colors.orange.shade300,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.orange.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.schedule,
                size: 18,
                color: Colors.orange.shade400,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Scheduled',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.orange.shade300,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    _formatScheduledTime(),
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (onCancel != null)
              IconButton(
                onPressed: onCancel,
                icon: Icon(
                  Icons.close,
                  size: 18,
                  color: Colors.orange.shade300,
                ),
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
              ),
          ],
        ),
      ),
    );
  }
}

/// List of scheduled messages
class ScheduledMessagesList extends StatelessWidget {
  final List<ScheduledMessageItem> messages;
  final Function(String messageId) onEdit;
  final Function(String messageId) onCancel;
  final Function(String messageId) onSendNow;

  const ScheduledMessagesList({
    super.key,
    required this.messages,
    required this.onEdit,
    required this.onCancel,
    required this.onSendNow,
  });

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.schedule,
              size: 64,
              color: Colors.white.withValues(alpha: 0.2),
            ),
            const SizedBox(height: 16),
            Text(
              'No scheduled messages',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return _buildMessageCard(context, message);
      },
    );
  }

  Widget _buildMessageCard(BuildContext context, ScheduledMessageItem message) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade900.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  Icons.schedule,
                  size: 16,
                  color: Colors.orange.shade300,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatDateTime(message.scheduledTime),
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.orange.shade300,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  _timeUntil(message.scheduledTime),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
          // Message preview
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              message.content,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Actions
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => onCancel(message.id),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.red.shade300,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => onEdit(message.id),
                  child: const Text('Edit'),
                ),
                TextButton(
                  onPressed: () => onSendNow(message.id),
                  child: Text(
                    'Send Now',
                    style: TextStyle(
                      color: Colors.blue.shade300,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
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
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour < 12 ? 'AM' : 'PM';
    return '${dt.day} ${months[dt.month - 1]} at $hour:$minute $period';
  }

  String _timeUntil(DateTime dt) {
    final duration = dt.difference(DateTime.now());
    if (duration.inDays > 0) {
      return 'in ${duration.inDays}d';
    } else if (duration.inHours > 0) {
      return 'in ${duration.inHours}h';
    } else if (duration.inMinutes > 0) {
      return 'in ${duration.inMinutes}m';
    } else {
      return 'soon';
    }
  }
}

/// Data class for scheduled message
class ScheduledMessageItem {
  final String id;
  final String content;
  final DateTime scheduledTime;
  final String? recipientId;
  final String? groupId;

  ScheduledMessageItem({
    required this.id,
    required this.content,
    required this.scheduledTime,
    this.recipientId,
    this.groupId,
  });
}
