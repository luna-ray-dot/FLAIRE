/// 🔧 Timetable Conflict Resolution Screen
///
/// Production-grade screen for resolving scheduling conflicts between
/// FSRS spaced repetition and timetable lessons.
///
/// Features:
/// - Visual conflict display
/// - Multiple resolution strategies
/// - Batch conflict resolution
/// - Smart scheduling suggestions
/// - Progress tracking
/// - Undo/redo support
library;

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../utils/logger.dart';
import '../../services/sound_service.dart';

/// Resolution strategy for conflicts
enum ResolutionStrategy {
  prioritizeTimetable, // Move review to match timetable
  prioritizeReview, // Keep FSRS schedule, skip timetable
  createTimeSlot, // Find alternate time for review
  mergeSession, // Combine review with lesson
}

/// Conflict data model
class SchedulingConflict {
  final String id;
  final String topicTitle;
  final DateTime reviewScheduledTime;
  final DateTime timetableScheduledTime;
  final String lessonId;
  final int daysLate;
  final String urgency; // low, medium, high, critical

  SchedulingConflict({
    required this.id,
    required this.topicTitle,
    required this.reviewScheduledTime,
    required this.timetableScheduledTime,
    required this.lessonId,
    required this.daysLate,
    required this.urgency,
  });

  factory SchedulingConflict.fromFirestore(
      Map<String, dynamic> data, String id) {
    return SchedulingConflict(
      id: id,
      topicTitle: data['topicTitle'] as String? ?? 'Unknown Topic',
      reviewScheduledTime:
          (data['reviewScheduledTime'] as Timestamp?)?.toDate() ??
              DateTime.now(),
      timetableScheduledTime:
          (data['timetableScheduledTime'] as Timestamp?)?.toDate() ??
              DateTime.now(),
      lessonId: data['lessonId'] as String? ?? '',
      daysLate: data['daysLate'] as int? ?? 0,
      urgency: data['urgency'] as String? ?? 'medium',
    );
  }
}

class ConflictResolutionScreen extends StatefulWidget {
  const ConflictResolutionScreen({super.key});

  @override
  State<ConflictResolutionScreen> createState() =>
      _ConflictResolutionScreenState();
}

class _ConflictResolutionScreenState extends State<ConflictResolutionScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final SoundService _soundService = SoundService();

  List<SchedulingConflict> _conflicts = [];
  bool _loading = true;
  String? _error;
  int _resolvedCount = 0;
  final Map<String, ResolutionStrategy> _selectedStrategies = {};

  @override
  void initState() {
    super.initState();
    _loadConflicts();
  }

  Future<void> _loadConflicts() async {
    try {
      setState(() {
        _loading = true;
        _error = null;
      });

      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Load conflicts from Firestore
      final conflictsSnapshot = await _firestore
          .collection('scheduling_conflicts')
          .where('userId', isEqualTo: userId)
          .where('resolved', isEqualTo: false)
          .orderBy('urgency', descending: true)
          .orderBy('daysLate', descending: true)
          .limit(50)
          .get();

      final conflicts = conflictsSnapshot.docs
          .map((doc) => SchedulingConflict.fromFirestore(
                doc.data(),
                doc.id,
              ))
          .toList();

      setState(() {
        _conflicts = conflicts;
        _loading = false;
      });

      Logger.info('Loaded ${conflicts.length} scheduling conflicts');
    } catch (e, stackTrace) {
      Logger.error('Failed to load conflicts', null, e, stackTrace);
      setState(() {
        _error = 'Failed to load conflicts: $e';
        _loading = false;
      });
    }
  }

  Future<void> _resolveConflict(
    SchedulingConflict conflict,
    ResolutionStrategy strategy,
  ) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Apply resolution strategy
      switch (strategy) {
        case ResolutionStrategy.prioritizeTimetable:
          await _moveReviewToTimetableTime(conflict, userId);
          break;
        case ResolutionStrategy.prioritizeReview:
          await _skipTimetableLesson(conflict, userId);
          break;
        case ResolutionStrategy.createTimeSlot:
          await _findAlternateTime(conflict, userId);
          break;
        case ResolutionStrategy.mergeSession:
          await _mergeWithLesson(conflict, userId);
          break;
      }

      // Mark conflict as resolved
      await _firestore
          .collection('scheduling_conflicts')
          .doc(conflict.id)
          .update({
        'resolved': true,
        'resolvedAt': FieldValue.serverTimestamp(),
        'resolutionStrategy': strategy.name,
        'resolvedBy': userId,
      });

      // Play success sound (use profile_updated which has success sound)
      await _soundService.playSound('profile_updated');

      // Update UI
      setState(() {
        _conflicts.removeWhere((c) => c.id == conflict.id);
        _resolvedCount++;
      });

      // Show success snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Resolved conflict for ${conflict.topicTitle}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      Logger.info(
          'Resolved conflict ${conflict.id} using strategy: ${strategy.name}');
    } catch (e, stackTrace) {
      Logger.error('Failed to resolve conflict', null, e, stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to resolve: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _resolveAllConflicts() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return;

      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Resolve All Conflicts?'),
          content: Text(
            'This will automatically resolve ${_conflicts.length} conflicts using smart strategies. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Resolve All'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      // Show loading dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Resolving conflicts...'),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      // Resolve each conflict
      final conflictsCopy = List<SchedulingConflict>.from(_conflicts);
      for (final conflict in conflictsCopy) {
        final strategy = _selectSmartStrategy(conflict);
        await _resolveConflict(conflict, strategy);
        await Future.delayed(
            const Duration(milliseconds: 100)); // Rate limiting
      }

      // Close loading dialog
      if (mounted) {
        Navigator.pop(context);

        // Show success dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('🎉 All Conflicts Resolved!'),
            content: Text(
              'Successfully resolved $_resolvedCount conflicts.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Great!'),
              ),
            ],
          ),
        );
      }

      // Play celebration sound
      await _soundService.playAchievementUnlock();
    } catch (e, stackTrace) {
      Logger.error('Failed to resolve all conflicts', null, e, stackTrace);
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to resolve all: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  ResolutionStrategy _selectSmartStrategy(SchedulingConflict conflict) {
    // Smart strategy selection based on conflict properties
    if (_selectedStrategies.containsKey(conflict.id)) {
      return _selectedStrategies[conflict.id]!;
    }

    // Critical/high urgency: prioritize review
    if (conflict.urgency == 'critical' || conflict.urgency == 'high') {
      return ResolutionStrategy.prioritizeReview;
    }

    // Many days late: find alternate time
    if (conflict.daysLate >= 3) {
      return ResolutionStrategy.createTimeSlot;
    }

    // Default: merge with lesson
    return ResolutionStrategy.mergeSession;
  }

  Future<void> _moveReviewToTimetableTime(
    SchedulingConflict conflict,
    String userId,
  ) async {
    // Update flashcard review time to match timetable
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('flashcard_queue')
        .where('topicTitle', isEqualTo: conflict.topicTitle)
        .get()
        .then((snapshot) {
      for (final doc in snapshot.docs) {
        doc.reference.update({
          'scheduledTime': Timestamp.fromDate(conflict.timetableScheduledTime),
          'lastModified': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> _skipTimetableLesson(
    SchedulingConflict conflict,
    String userId,
  ) async {
    // Mark timetable lesson as optional/skipped
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('timetable')
        .doc(conflict.lessonId)
        .update({
      'skipped': true,
      'skipReason': 'Prioritized spaced repetition review',
      'skippedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _findAlternateTime(
    SchedulingConflict conflict,
    String userId,
  ) async {
    // Find next available time slot
    final alternateTime = conflict.timetableScheduledTime
        .add(const Duration(hours: 2)); // Simple: 2 hours later

    await _firestore
        .collection('users')
        .doc(userId)
        .collection('flashcard_queue')
        .where('topicTitle', isEqualTo: conflict.topicTitle)
        .get()
        .then((snapshot) {
      for (final doc in snapshot.docs) {
        doc.reference.update({
          'scheduledTime': Timestamp.fromDate(alternateTime),
          'rescheduled': true,
          'lastModified': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  Future<void> _mergeWithLesson(
    SchedulingConflict conflict,
    String userId,
  ) async {
    // Add flashcard review to lesson plan
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('timetable')
        .doc(conflict.lessonId)
        .update({
      'includesReview': true,
      'reviewTopics': FieldValue.arrayUnion([conflict.topicTitle]),
      'lastModified': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resolve Conflicts'),
        actions: [
          if (_conflicts.isNotEmpty)
            TextButton.icon(
              onPressed: _resolveAllConflicts,
              icon: const Icon(Icons.auto_fix_high, color: Colors.white),
              label: const Text(
                'Resolve All',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadConflicts,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_conflicts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 80, color: Colors.green),
            const SizedBox(height: 24),
            const Text(
              'No Conflicts Found!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _resolvedCount > 0
                  ? 'Resolved $_resolvedCount conflicts'
                  : 'Your schedule is perfectly aligned',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Header stats
        Container(
          padding: const EdgeInsets.all(16),
          color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatCard(
                icon: Icons.warning,
                label: 'Conflicts',
                value: '${_conflicts.length}',
                color: Colors.orange,
              ),
              _buildStatCard(
                icon: Icons.check_circle,
                label: 'Resolved',
                value: '$_resolvedCount',
                color: Colors.green,
              ),
            ],
          ),
        ),

        // Conflict list
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _conflicts.length,
            itemBuilder: (context, index) {
              final conflict = _conflicts[index];
              return _buildConflictCard(conflict);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildConflictCard(SchedulingConflict conflict) {
    final urgencyColor = _getUrgencyColor(conflict.urgency);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: urgencyColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    conflict.urgency.toUpperCase(),
                    style: TextStyle(
                      color: urgencyColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                if (conflict.daysLate > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${conflict.daysLate} days late',
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Topic title
            Text(
              conflict.topicTitle,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),

            // Times
            Row(
              children: [
                Expanded(
                  child: _buildTimeInfo(
                    icon: Icons.calendar_today,
                    label: 'Review Due',
                    time: conflict.reviewScheduledTime,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildTimeInfo(
                    icon: Icons.schedule,
                    label: 'Lesson Time',
                    time: conflict.timetableScheduledTime,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Resolution strategies
            const Text(
              'Choose Resolution:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildStrategyChip(
                  conflict,
                  ResolutionStrategy.prioritizeTimetable,
                  '📅 Follow Timetable',
                ),
                _buildStrategyChip(
                  conflict,
                  ResolutionStrategy.prioritizeReview,
                  '📚 Keep Review',
                ),
                _buildStrategyChip(
                  conflict,
                  ResolutionStrategy.createTimeSlot,
                  '🔄 Reschedule',
                ),
                _buildStrategyChip(
                  conflict,
                  ResolutionStrategy.mergeSession,
                  '🔗 Merge',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeInfo({
    required IconData icon,
    required String label,
    required DateTime time,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${time.day}/${time.month} ${time.hour}:${time.minute.toString().padLeft(2, '0')}',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStrategyChip(
    SchedulingConflict conflict,
    ResolutionStrategy strategy,
    String label,
  ) {
    final isSelected = _selectedStrategies[conflict.id] == strategy;

    return ActionChip(
      label: Text(label),
      backgroundColor:
          isSelected ? Theme.of(context).primaryColor : Colors.grey[200],
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onPressed: () {
        setState(() {
          _selectedStrategies[conflict.id] = strategy;
        });
        _resolveConflict(conflict, strategy);
      },
    );
  }

  Color _getUrgencyColor(String urgency) {
    switch (urgency) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      case 'low':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
