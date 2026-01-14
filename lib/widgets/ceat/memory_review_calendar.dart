import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../models/ceat/memory_node.dart';

/// Calendar widget showing spaced repetition schedule
class MemoryReviewCalendar extends StatefulWidget {
  final String userId;
  final List<String> conceptsDue;

  const MemoryReviewCalendar({
    super.key,
    required this.userId,
    required this.conceptsDue,
  });

  @override
  State<MemoryReviewCalendar> createState() => _MemoryReviewCalendarState();
}

class _MemoryReviewCalendarState extends State<MemoryReviewCalendar> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<MemoryNode>> _events = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReviewSchedule();
  }

  Future<void> _loadReviewSchedule() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('memory_graph')
          .where('userId', isEqualTo: widget.userId)
          .get();

      final Map<DateTime, List<MemoryNode>> events = {};

      for (final doc in snapshot.docs) {
        final node = MemoryNode.fromMap(doc.data());
        final reviewDate = DateTime(
          node.nextReviewDate.year,
          node.nextReviewDate.month,
          node.nextReviewDate.day,
        );

        if (!events.containsKey(reviewDate)) {
          events[reviewDate] = [];
        }
        events[reviewDate]!.add(node);
      }

      setState(() {
        _events = events;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading review schedule: $e');
      setState(() => _isLoading = false);
    }
  }

  List<MemoryNode> _getEventsForDay(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    return _events[key] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Card(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(40.0),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Review Schedule',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Calendar
            TableCalendar(
              firstDay: DateTime.now().subtract(const Duration(days: 30)),
              lastDay: DateTime.now().add(const Duration(days: 365)),
              focusedDay: _focusedDay,
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              eventLoader: _getEventsForDay,
              calendarStyle: CalendarStyle(
                markersMaxCount: 3,
                markerDecoration: BoxDecoration(
                  color: Colors.blue,
                  shape: BoxShape.circle,
                ),
                todayDecoration: BoxDecoration(
                  color: Colors.purple.shade200,
                  shape: BoxShape.circle,
                ),
                selectedDecoration: const BoxDecoration(
                  color: Colors.purple,
                  shape: BoxShape.circle,
                ),
              ),
              onDaySelected: (selectedDay, focusedDay) {
                setState(() {
                  _selectedDay = selectedDay;
                  _focusedDay = focusedDay;
                });
              },
              onPageChanged: (focusedDay) {
                _focusedDay = focusedDay;
              },
            ),

            const SizedBox(height: 16),

            // Selected day's concepts
            if (_selectedDay != null) ...[
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Reviews for ${_selectedDay!.day}/${_selectedDay!.month}/${_selectedDay!.year}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ..._getEventsForDay(_selectedDay!).map((node) {
                return _buildConceptCard(node);
              }),
            ],

            // Today's concepts if no day selected
            if (_selectedDay == null &&
                _getEventsForDay(DateTime.now()).isNotEmpty) ...[
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                'Due Today',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ..._getEventsForDay(DateTime.now()).take(3).map((node) {
                return _buildConceptCard(node);
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConceptCard(MemoryNode node) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getMasteryColor(node.currentMastery).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: _getMasteryColor(node.currentMastery).withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _getMasteryColor(node.currentMastery),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '${(node.currentMastery * 100).toInt()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  node.conceptName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  'Exposures: ${node.exposureCount} | ${node.isMastered ? 'Mastered' : 'Learning'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: Colors.grey,
          ),
        ],
      ),
    );
  }

  Color _getMasteryColor(double mastery) {
    if (mastery < 0.4) return Colors.red;
    if (mastery < 0.7) return Colors.orange;
    return Colors.green;
  }
}
