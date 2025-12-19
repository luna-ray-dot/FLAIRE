import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../models/group_event.dart';
import '../../services/group_events_service.dart';
import '../../theme/app_theme.dart';

/// Widget displaying a calendar event with RSVP functionality
class CalendarEventCard extends StatefulWidget {
  final GroupEvent event;
  final VoidCallback? onTap;
  final VoidCallback? onRsvpChanged;

  const CalendarEventCard({
    super.key,
    required this.event,
    this.onTap,
    this.onRsvpChanged,
  });

  @override
  State<CalendarEventCard> createState() => _CalendarEventCardState();
}

class _CalendarEventCardState extends State<CalendarEventCard> {
  final GroupEventsService _eventsService = GroupEventsService();
  final String? _currentUserId = FirebaseAuth.instance.currentUser?.uid;

  bool _isUpdating = false;

  RSVPStatus? get _userRsvpStatus {
    if (_currentUserId == null) return null;
    return widget.event.rsvps[_currentUserId];
  }

  Future<void> _handleRsvp(RSVPStatus status) async {
    if (_currentUserId == null) return;

    setState(() {
      _isUpdating = true;
    });

    try {
      await _eventsService.rsvpToEvent(
        eventId: widget.event.id,
        userId: _currentUserId!,
        status: status,
      );

      widget.onRsvpChanged?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('RSVP updated to: ${_getRsvpStatusText(status)}'),
            backgroundColor: _getRsvpStatusColor(status),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update RSVP: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: _getEventStatusColor(widget.event),
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Event header
              Row(
                children: [
                  // Event type emoji/icon
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _getEventTypeColor(widget.event),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        _getEventTypeEmoji(widget.event),
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Event title and time
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.event.title,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 14,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatEventTime(widget.event),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Event status badge
                  _buildStatusBadge(widget.event),
                ],
              ),

              // Location (if exists)
              if (widget.event.location != null &&
                  widget.event.location!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 14,
                      color: Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.event.location!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],

              // Description preview (if exists)
              if (widget.event.description.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  widget.event.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[700],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // RSVP section
              Row(
                children: [
                  // RSVP counts
                  Expanded(
                    child: _buildRsvpCounts(widget.event),
                  ),

                  // RSVP buttons
                  if (!widget.event.hasEnded && !widget.event.isCancelled)
                    _buildRsvpButtons(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(GroupEvent event) {
    String text;
    Color color;
    IconData icon;

    if (event.isCancelled) {
      text = 'Cancelled';
      color = Colors.red;
      icon = Icons.cancel;
    } else if (event.hasEnded) {
      text = 'Ended';
      color = Colors.grey;
      icon = Icons.check_circle;
    } else if (event.isInProgress) {
      text = 'Live';
      color = Colors.green;
      icon = Icons.live_tv;
    } else {
      text = 'Upcoming';
      color = AppTheme.primaryColor;
      icon = Icons.schedule;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRsvpCounts(GroupEvent event) {
    final counts = event.rsvpCounts;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRsvpCount(
          RSVPStatus.yes,
          counts[RSVPStatus.yes] ?? 0,
          Icons.check_circle,
        ),
        const SizedBox(width: 12),
        _buildRsvpCount(
          RSVPStatus.maybe,
          counts[RSVPStatus.maybe] ?? 0,
          Icons.help_outline,
        ),
        const SizedBox(width: 12),
        _buildRsvpCount(
          RSVPStatus.no,
          counts[RSVPStatus.no] ?? 0,
          Icons.cancel,
        ),
      ],
    );
  }

  Widget _buildRsvpCount(RSVPStatus status, int count, IconData icon) {
    final color = _getRsvpStatusColor(status);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildRsvpButtons() {
    if (_isUpdating) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRsvpButton(
          RSVPStatus.yes,
          Icons.check_circle,
          Colors.green,
        ),
        const SizedBox(width: 8),
        _buildRsvpButton(
          RSVPStatus.maybe,
          Icons.help_outline,
          Colors.orange,
        ),
        const SizedBox(width: 8),
        _buildRsvpButton(
          RSVPStatus.no,
          Icons.cancel,
          Colors.red,
        ),
      ],
    );
  }

  Widget _buildRsvpButton(RSVPStatus status, IconData icon, Color color) {
    final isSelected = _userRsvpStatus == status;

    return InkWell(
      onTap: () => _handleRsvp(status),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isSelected ? color : Colors.grey[600],
        ),
      ),
    );
  }

  Color _getEventStatusColor(GroupEvent event) {
    if (event.isCancelled) return Colors.red;
    if (event.hasEnded) return Colors.grey;
    if (event.isInProgress) return Colors.green;
    return AppTheme.primaryColor;
  }

  Color _getEventTypeColor(GroupEvent event) {
    final type = event.metadata['type'] as String?;
    switch (type) {
      case 'study':
        return Colors.blue.withValues(alpha: 0.2);
      case 'exam':
        return Colors.orange.withValues(alpha: 0.2);
      case 'tournament':
        return Colors.purple.withValues(alpha: 0.2);
      case 'meeting':
        return Colors.teal.withValues(alpha: 0.2);
      default:
        return Colors.grey.withValues(alpha: 0.2);
    }
  }

  String _getEventTypeEmoji(GroupEvent event) {
    final type = event.metadata['type'] as String?;
    switch (type) {
      case 'study':
        return '📚';
      case 'exam':
        return '📝';
      case 'tournament':
        return '🏆';
      case 'meeting':
        return '👥';
      default:
        return '📅';
    }
  }

  String _formatEventTime(GroupEvent event) {
    final start = DateFormat('h:mm a').format(event.startTime);
    if (event.endTime != null) {
      final end = DateFormat('h:mm a').format(event.endTime!);
      return '$start - $end';
    }
    return start;
  }

  Color _getRsvpStatusColor(RSVPStatus status) {
    switch (status) {
      case RSVPStatus.yes:
        return Colors.green;
      case RSVPStatus.no:
        return Colors.red;
      case RSVPStatus.maybe:
        return Colors.orange;
    }
  }

  String _getRsvpStatusText(RSVPStatus status) {
    switch (status) {
      case RSVPStatus.yes:
        return 'Going';
      case RSVPStatus.no:
        return 'Not Going';
      case RSVPStatus.maybe:
        return 'Maybe';
    }
  }
}
