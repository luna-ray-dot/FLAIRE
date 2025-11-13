import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/group.dart';
import '../../services/scheduled_message_service.dart';
import '../../services/auth_service.dart';
import '../../config/responsive_typography.dart';
import '../../widgets/animations/animated_card.dart';
import '../../utils/logger.dart';

/// Screen for managing scheduled messages in a group
///
/// Features:
/// - View all pending scheduled messages
/// - Create new scheduled messages
/// - Edit/cancel/delete scheduled messages
/// - View sent/cancelled history
class ScheduledMessagesScreen extends StatefulWidget {
  final Group group;

  const ScheduledMessagesScreen({
    super.key,
    required this.group,
  });

  @override
  State<ScheduledMessagesScreen> createState() =>
      _ScheduledMessagesScreenState();
}

class _ScheduledMessagesScreenState extends State<ScheduledMessagesScreen>
    with SingleTickerProviderStateMixin {
  final ScheduledMessageService _scheduledMessageService =
      ScheduledMessageService();
  final AuthService _authService = AuthService();

  late TabController _tabController;
  String? _currentUserId;
  bool _isLoading = true;

  List<Map<String, dynamic>> _pendingMessages = [];
  List<Map<String, dynamic>> _historyMessages = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      _currentUserId = _authService.currentUser?.uid;

      if (_currentUserId != null) {
        // Load pending messages
        _pendingMessages =
            await _scheduledMessageService.getPendingScheduledMessages(
          groupId: widget.group.id,
          userId: _currentUserId,
        );

        // Load history
        _historyMessages =
            await _scheduledMessageService.getScheduledMessagesHistory(
          groupId: widget.group.id,
          userId: _currentUserId,
        );
      }
    } catch (e) {
      Logger.error('Error loading scheduled messages: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scheduled Messages'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              icon: const Icon(Icons.schedule),
              text: 'Pending (${_pendingMessages.length})',
            ),
            Tab(
              icon: const Icon(Icons.history),
              text: 'History',
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildPendingTab(),
                _buildHistoryTab(),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showScheduleMessageDialog,
        icon: const Icon(Icons.add),
        label: const Text('Schedule Message'),
      ),
    );
  }

  Widget _buildPendingTab() {
    if (_pendingMessages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.schedule_send,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No Scheduled Messages',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap the + button to schedule a message',
              style: ResponsiveTypography.body2(context)
                  .copyWith(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingMessages.length,
      itemBuilder: (context, index) {
        final message = _pendingMessages[index];
        return _buildScheduledMessageCard(message, isPending: true);
      },
    );
  }

  Widget _buildHistoryTab() {
    if (_historyMessages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No History',
              style: ResponsiveTypography.title1(context),
            ),
            const SizedBox(height: 8),
            Text(
              'Sent and cancelled messages will appear here',
              style: ResponsiveTypography.body2(context)
                  .copyWith(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _historyMessages.length,
      itemBuilder: (context, index) {
        final message = _historyMessages[index];
        return _buildScheduledMessageCard(message, isPending: false);
      },
    );
  }

  Widget _buildScheduledMessageCard(
    Map<String, dynamic> message, {
    required bool isPending,
  }) {
    final scheduledFor = (message['scheduledFor'] as Timestamp).toDate();
    final status = message['status'] as String;
    final content = message['content'] as String;

    // Status color
    Color statusColor;
    IconData statusIcon;
    switch (status) {
      case 'pending':
        statusColor = Colors.orange;
        statusIcon = Icons.schedule;
        break;
      case 'sent':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'cancelled':
        statusColor = Colors.red;
        statusIcon = Icons.cancel;
        break;
      case 'failed':
        statusColor = Colors.red;
        statusIcon = Icons.error;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help;
    }

    return AnimatedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with status
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(statusIcon, color: statusColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDateTime(scheduledFor),
                  style: ResponsiveTypography.body2(context)
                      .copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Message content
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              content,
              style: ResponsiveTypography.body1(context),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Time remaining (for pending)
          if (isPending) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(Icons.timer, size: 16, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    _getTimeRemaining(scheduledFor),
                    style: ResponsiveTypography.body2(context)
                        .copyWith(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ],

          // Actions (for pending)
          if (isPending) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _editScheduledMessage(message),
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Edit'),
                  ),
                  TextButton.icon(
                    onPressed: () => _cancelScheduledMessage(message),
                    icon: const Icon(Icons.cancel, size: 18, color: Colors.red),
                    label: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, end: 0);
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = dateTime.difference(now);

    if (difference.inDays == 0) {
      return 'Today ${DateFormat.jm().format(dateTime)}';
    } else if (difference.inDays == 1) {
      return 'Tomorrow ${DateFormat.jm().format(dateTime)}';
    } else if (difference.inDays < 7) {
      return '${DateFormat.E().format(dateTime)} ${DateFormat.jm().format(dateTime)}';
    } else {
      return DateFormat('MMM d, y h:mm a').format(dateTime);
    }
  }

  String _getTimeRemaining(DateTime scheduledFor) {
    final now = DateTime.now();
    final difference = scheduledFor.difference(now);

    if (difference.isNegative) {
      return 'Sending now...';
    }

    if (difference.inDays > 0) {
      return 'in ${difference.inDays} day${difference.inDays > 1 ? "s" : ""}';
    } else if (difference.inHours > 0) {
      return 'in ${difference.inHours} hour${difference.inHours > 1 ? "s" : ""}';
    } else if (difference.inMinutes > 0) {
      return 'in ${difference.inMinutes} minute${difference.inMinutes > 1 ? "s" : ""}';
    } else {
      return 'in less than a minute';
    }
  }

  void _showScheduleMessageDialog() {
    final TextEditingController contentController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(hours: 1));
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(selectedDate);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Schedule Message'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Message content
                TextField(
                  controller: contentController,
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    hintText: 'Type your message...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                  maxLength: 1000,
                ),

                const SizedBox(height: 16),

                // Date picker
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Date'),
                  subtitle: Text(DateFormat.yMMMd().format(selectedDate)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        selectedDate = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                          selectedTime.hour,
                          selectedTime.minute,
                        );
                      });
                    }
                  },
                ),

                // Time picker
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Time'),
                  subtitle: Text(selectedTime.format(context)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (picked != null) {
                      setDialogState(() {
                        selectedTime = picked;
                        selectedDate = DateTime(
                          selectedDate.year,
                          selectedDate.month,
                          selectedDate.day,
                          picked.hour,
                          picked.minute,
                        );
                      });
                    }
                  },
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
                if (contentController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please enter a message')),
                  );
                  return;
                }

                Navigator.pop(context);
                await _createScheduledMessage(
                  contentController.text.trim(),
                  selectedDate,
                );
              },
              child: const Text('Schedule'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createScheduledMessage(
    String content,
    DateTime scheduledFor,
  ) async {
    if (_currentUserId == null) return;

    try {
      await _scheduledMessageService.scheduleMessage(
        groupId: widget.group.id,
        senderId: _currentUserId!,
        senderName: _authService.currentUser?.displayName ?? 'User',
        content: content,
        scheduledFor: scheduledFor,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Message scheduled successfully'),
            backgroundColor: Colors.green,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _editScheduledMessage(Map<String, dynamic> message) {
    final TextEditingController contentController =
        TextEditingController(text: message['content']);
    DateTime selectedDate = (message['scheduledFor'] as Timestamp).toDate();
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(selectedDate);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Edit Scheduled Message'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: contentController,
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 4,
                  maxLength: 1000,
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Date'),
                  subtitle: Text(DateFormat.yMMMd().format(selectedDate)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) {
                      setDialogState(() {
                        selectedDate = DateTime(
                          picked.year,
                          picked.month,
                          picked.day,
                          selectedTime.hour,
                          selectedTime.minute,
                        );
                      });
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('Time'),
                  subtitle: Text(selectedTime.format(context)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (picked != null) {
                      setDialogState(() {
                        selectedTime = picked;
                        selectedDate = DateTime(
                          selectedDate.year,
                          selectedDate.month,
                          selectedDate.day,
                          picked.hour,
                          picked.minute,
                        );
                      });
                    }
                  },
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
                Navigator.pop(context);
                await _updateScheduledMessage(
                  message['id'],
                  contentController.text.trim(),
                  selectedDate,
                );
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateScheduledMessage(
    String messageId,
    String newContent,
    DateTime newScheduledFor,
  ) async {
    if (_currentUserId == null) return;

    try {
      await _scheduledMessageService.updateScheduledMessage(
        groupId: widget.group.id,
        messageId: messageId,
        userId: _currentUserId!,
        newContent: newContent,
        newScheduledFor: newScheduledFor,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Scheduled message updated'),
            backgroundColor: Colors.green,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _cancelScheduledMessage(Map<String, dynamic> message) async {
    if (_currentUserId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Scheduled Message?'),
        content: const Text(
          'Are you sure you want to cancel this scheduled message?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _scheduledMessageService.cancelScheduledMessage(
        groupId: widget.group.id,
        messageId: message['id'],
        userId: _currentUserId!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Scheduled message cancelled'),
            backgroundColor: Colors.orange,
          ),
        );
        _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
}
