import 'package:flutter/material.dart';
import '../../models/group_event.dart';
import '../../services/group_event_service.dart';
import '../../config/responsive_typography.dart';
import 'package:intl/intl.dart';

/// Widget to display an event with RSVP interface
class EventCard extends StatefulWidget {
  final GroupEvent event;
  final String currentUserId;
  final String currentUserName;
  final String groupId;
  final bool isAdmin;
  final VoidCallback? onEventUpdated;

  const EventCard({
    super.key,
    required this.event,
    required this.currentUserId,
    required this.currentUserName,
    required this.groupId,
    this.isAdmin = false,
    this.onEventUpdated,
  });

  @override
  State<EventCard> createState() => _EventCardState();
}

class _EventCardState extends State<EventCard> {
  final GroupEventService _eventService = GroupEventService();
  EventRSVP? _userRSVP;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserRSVP();
  }

  Future<void> _loadUserRSVP() async {
    final rsvp = await _eventService.getUserRSVP(
      groupId: widget.groupId,
      eventId: widget.event.id,
      userId: widget.currentUserId,
    );

    if (mounted) {
      setState(() => _userRSVP = rsvp);
    }
  }

  Future<void> _rsvp(RSVPStatus status) async {
    setState(() => _isLoading = true);

    try {
      await _eventService.rsvp(
        groupId: widget.groupId,
        eventId: widget.event.id,
        userId: widget.currentUserId,
        userName: widget.currentUserName,
        status: status,
      );

      if (mounted) {
        setState(() => _isLoading = false);
        _loadUserRSVP();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('RSVP updated to ${_getStatusText(status)}'),
            backgroundColor: Colors.green,
          ),
        );

        widget.onEventUpdated?.call();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _cancelEvent() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Event'),
        content: const Text('Cancel this event? All RSVPs will be preserved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Cancel Event'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _eventService.cancelEvent(
        groupId: widget.groupId,
        eventId: widget.event.id,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Event cancelled'),
            backgroundColor: Colors.green,
          ),
        );

        widget.onEventUpdated?.call();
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
  }

  String _getStatusText(RSVPStatus status) {
    switch (status) {
      case RSVPStatus.yes:
        return 'Going';
      case RSVPStatus.no:
        return 'Not Going';
      case RSVPStatus.maybe:
        return 'Maybe';
    }
  }

  @override
  Widget build(BuildContext context) {
    final rsvpCounts = widget.event.rsvpCounts;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Icon(
                  Icons.event,
                  color: widget.event.isCancelled
                      ? Colors.grey
                      : Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.event.title,
                        style: ResponsiveTypography.title1(context).copyWith(
                          fontWeight: FontWeight.bold,
                          decoration: widget.event.isCancelled
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'by ${widget.event.createdByName}',
                        style: ResponsiveTypography.caption1(context).copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.isAdmin && !widget.event.isCancelled)
                  PopupMenuButton(
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'cancel',
                        child: Text('Cancel Event'),
                      ),
                    ],
                    onSelected: (value) {
                      if (value == 'cancel') _cancelEvent();
                    },
                  ),
              ],
            ),

            // Status badge
            if (widget.event.isCancelled) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'CANCELLED',
                  style: ResponsiveTypography.caption2(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.red[900],
                  ),
                ),
              ),
            ] else if (widget.event.hasEnded) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'ENDED',
                  style: ResponsiveTypography.caption2(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
              ),
            ] else if (widget.event.isInProgress) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green[100],
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'IN PROGRESS',
                  style: ResponsiveTypography.caption2(context).copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.green[900],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Description
            if (widget.event.description.isNotEmpty) ...[
              Text(
                widget.event.description,
                style: ResponsiveTypography.body2(context),
              ),
              const SizedBox(height: 12),
            ],

            // Date/Time
            Row(
              children: [
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatDateTime(
                        widget.event.startTime, widget.event.endTime),
                    style: ResponsiveTypography.body2(context).copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),

            // Location
            if (widget.event.location != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.location_on,
                    size: 16,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.event.location!,
                      style: ResponsiveTypography.body2(context),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),

            // RSVP counts
            Row(
              children: [
                _buildRSVPCount(
                  Icons.check_circle,
                  rsvpCounts[RSVPStatus.yes] ?? 0,
                  Colors.green,
                  'Going',
                ),
                const SizedBox(width: 16),
                _buildRSVPCount(
                  Icons.help_outline,
                  rsvpCounts[RSVPStatus.maybe] ?? 0,
                  Colors.orange,
                  'Maybe',
                ),
                const SizedBox(width: 16),
                _buildRSVPCount(
                  Icons.cancel,
                  rsvpCounts[RSVPStatus.no] ?? 0,
                  Colors.red,
                  'Not Going',
                ),
              ],
            ),

            // RSVP buttons
            if (!widget.event.isCancelled && widget.event.isUpcoming) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _isLoading ? null : () => _rsvp(RSVPStatus.yes),
                      icon: Icon(
                        Icons.check_circle,
                        color: _userRSVP?.status == RSVPStatus.yes
                            ? Colors.white
                            : Colors.green,
                      ),
                      label: Text('Going'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _userRSVP?.status == RSVPStatus.yes
                            ? Colors.green
                            : null,
                        foregroundColor: _userRSVP?.status == RSVPStatus.yes
                            ? Colors.white
                            : Colors.green,
                        side: BorderSide(color: Colors.green),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _isLoading ? null : () => _rsvp(RSVPStatus.maybe),
                      icon: Icon(
                        Icons.help_outline,
                        color: _userRSVP?.status == RSVPStatus.maybe
                            ? Colors.white
                            : Colors.orange,
                      ),
                      label: Text('Maybe'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _userRSVP?.status == RSVPStatus.maybe
                            ? Colors.orange
                            : null,
                        foregroundColor: _userRSVP?.status == RSVPStatus.maybe
                            ? Colors.white
                            : Colors.orange,
                        side: BorderSide(color: Colors.orange),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : () => _rsvp(RSVPStatus.no),
                      icon: Icon(
                        Icons.cancel,
                        color: _userRSVP?.status == RSVPStatus.no
                            ? Colors.white
                            : Colors.red,
                      ),
                      label: Text('No'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: _userRSVP?.status == RSVPStatus.no
                            ? Colors.red
                            : null,
                        foregroundColor: _userRSVP?.status == RSVPStatus.no
                            ? Colors.white
                            : Colors.red,
                        side: BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRSVPCount(IconData icon, int count, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          '$count',
          style: ResponsiveTypography.label1(context).copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: 2),
        Text(
          label,
          style: ResponsiveTypography.caption2(context).copyWith(
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime start, DateTime? end) {
    final startDate = DateFormat('MMM d, y').format(start);
    final startTime = DateFormat('h:mm a').format(start);

    if (end == null) {
      return '$startDate at $startTime';
    }

    final endDate = DateFormat('MMM d, y').format(end);
    final endTime = DateFormat('h:mm a').format(end);

    if (DateFormat('yMd').format(start) == DateFormat('yMd').format(end)) {
      return '$startDate, $startTime - $endTime';
    } else {
      return '$startDate $startTime - $endDate $endTime';
    }
  }
}
