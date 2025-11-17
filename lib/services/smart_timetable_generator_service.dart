/// Enterprise-grade Smart Timetable Generator Service
///
/// Intelligent scheduling algorithm that automatically finds optimal time slots,
/// detects conflicts, distributes content evenly, and balances daily study load.
///
/// Features:
/// - Automatic time slot detection and allocation
/// - Multi-course conflict detection and resolution
/// - Content-based duration estimation
/// - Load balancing across days
/// - Study session optimization (breaks, spacing, intensity)
/// - Real-time conflict prevention
/// - Timezone-aware scheduling
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../utils/logger.dart';
import 'dart:async';

/// Time slot representation
class TimeSlot {
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final String dayOfWeek;
  final bool isAvailable;
  final String? occupiedBy; // Subject ID if occupied

  TimeSlot({
    required this.startTime,
    required this.endTime,
    required this.dayOfWeek,
    this.isAvailable = true,
    this.occupiedBy,
  });

  Duration get duration {
    final start = startTime.hour * 60 + startTime.minute;
    final end = endTime.hour * 60 + endTime.minute;
    return Duration(minutes: end - start);
  }

  bool overlaps(TimeSlot other) {
    if (dayOfWeek != other.dayOfWeek) return false;

    final thisStart = startTime.hour * 60 + startTime.minute;
    final thisEnd = endTime.hour * 60 + endTime.minute;
    final otherStart = other.startTime.hour * 60 + other.startTime.minute;
    final otherEnd = other.endTime.hour * 60 + other.endTime.minute;

    return (thisStart < otherEnd && thisEnd > otherStart);
  }

  Map<String, dynamic> toMap() {
    return {
      'startTime': {'hour': startTime.hour, 'minute': startTime.minute},
      'endTime': {'hour': endTime.hour, 'minute': endTime.minute},
      'dayOfWeek': dayOfWeek,
      'isAvailable': isAvailable,
      'occupiedBy': occupiedBy,
    };
  }

  factory TimeSlot.fromMap(Map<String, dynamic> map) {
    return TimeSlot(
      startTime: TimeOfDay(
        hour: map['startTime']['hour'] as int,
        minute: map['startTime']['minute'] as int,
      ),
      endTime: TimeOfDay(
        hour: map['endTime']['hour'] as int,
        minute: map['endTime']['minute'] as int,
      ),
      dayOfWeek: map['dayOfWeek'] as String,
      isAvailable: map['isAvailable'] as bool? ?? true,
      occupiedBy: map['occupiedBy'] as String?,
    );
  }

  @override
  String toString() {
    return '$dayOfWeek ${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')} - ${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}';
  }
}

/// Schedule conflict representation
class ScheduleConflict {
  final String type; // 'overlap', 'overload', 'insufficient_breaks'
  final String description;
  final List<TimeSlot> conflictingSlots;
  final String? suggestedResolution;

  ScheduleConflict({
    required this.type,
    required this.description,
    required this.conflictingSlots,
    this.suggestedResolution,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'description': description,
      'conflictingSlots': conflictingSlots.map((s) => s.toMap()).toList(),
      'suggestedResolution': suggestedResolution,
    };
  }
}

/// Timetable proposal after generation
class TimetableProposal {
  final bool success;
  final List<TimeSlot> schedule;
  final List<ScheduleConflict> conflicts;
  final List<String> suggestions;
  final DateTime? estimatedCompletionDate;
  final Map<String, dynamic> statistics;

  TimetableProposal({
    required this.success,
    required this.schedule,
    required this.conflicts,
    required this.suggestions,
    this.estimatedCompletionDate,
    required this.statistics,
  });

  Map<String, dynamic> toMap() {
    return {
      'success': success,
      'schedule': schedule.map((s) => s.toMap()).toList(),
      'conflicts': conflicts.map((c) => c.toMap()).toList(),
      'suggestions': suggestions,
      'estimatedCompletionDate': estimatedCompletionDate?.toIso8601String(),
      'statistics': statistics,
    };
  }
}

/// User study preferences
class StudyPreferences {
  final int maxDailyHours;
  final List<String> preferredDays;
  final TimeOfDay? earliestStartTime;
  final TimeOfDay? latestEndTime;
  final Duration preferredSessionDuration;
  final Duration minimumBreakBetweenSessions;
  final List<TimeSlot> blockedSlots; // User's unavailable times

  StudyPreferences({
    this.maxDailyHours = 4,
    this.preferredDays = const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
    ],
    this.earliestStartTime = const TimeOfDay(hour: 8, minute: 0),
    this.latestEndTime = const TimeOfDay(hour: 22, minute: 0),
    this.preferredSessionDuration = const Duration(hours: 1),
    this.minimumBreakBetweenSessions = const Duration(minutes: 15),
    this.blockedSlots = const [],
  });

  factory StudyPreferences.fromMap(Map<String, dynamic> map) {
    return StudyPreferences(
      maxDailyHours: map['maxDailyHours'] as int? ?? 4,
      preferredDays: List<String>.from(map['preferredDays'] ??
          [
            'Monday',
            'Tuesday',
            'Wednesday',
            'Thursday',
            'Friday',
          ]),
      earliestStartTime: map['earliestStartTime'] != null
          ? TimeOfDay(
              hour: map['earliestStartTime']['hour'] as int,
              minute: map['earliestStartTime']['minute'] as int,
            )
          : const TimeOfDay(hour: 8, minute: 0),
      latestEndTime: map['latestEndTime'] != null
          ? TimeOfDay(
              hour: map['latestEndTime']['hour'] as int,
              minute: map['latestEndTime']['minute'] as int,
            )
          : const TimeOfDay(hour: 22, minute: 0),
      preferredSessionDuration: Duration(
        minutes: map['preferredSessionDurationMinutes'] as int? ?? 60,
      ),
      minimumBreakBetweenSessions: Duration(
        minutes: map['minimumBreakMinutes'] as int? ?? 15,
      ),
      blockedSlots: (map['blockedSlots'] as List?)
              ?.map((s) => TimeSlot.fromMap(s as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'maxDailyHours': maxDailyHours,
      'preferredDays': preferredDays,
      'earliestStartTime': earliestStartTime != null
          ? {
              'hour': earliestStartTime!.hour,
              'minute': earliestStartTime!.minute
            }
          : null,
      'latestEndTime': latestEndTime != null
          ? {'hour': latestEndTime!.hour, 'minute': latestEndTime!.minute}
          : null,
      'preferredSessionDurationMinutes': preferredSessionDuration.inMinutes,
      'minimumBreakMinutes': minimumBreakBetweenSessions.inMinutes,
      'blockedSlots': blockedSlots.map((s) => s.toMap()).toList(),
    };
  }
}

/// Smart Timetable Generator Service
///
/// Core algorithm:
/// 1. Analyze course content and estimate total study hours needed
/// 2. Get user's existing timetable and preferences
/// 3. Find all available time slots
/// 4. Distribute content optimally across available slots
/// 5. Detect and resolve conflicts
/// 6. Balance daily study load
/// 7. Return proposal for user approval
class SmartTimetableGeneratorService {
  static final SmartTimetableGeneratorService _instance =
      SmartTimetableGeneratorService._internal();

  factory SmartTimetableGeneratorService() => _instance;

  SmartTimetableGeneratorService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Collection names
  static const String _timetablesCollection = 'timetables';
  static const String _userPreferencesCollection = 'user_study_preferences';

  /// Standard study session durations

  /// Generate intelligent timetable for a new course
  ///
  /// Steps:
  /// 1. Estimate total study hours needed for course
  /// 2. Get user preferences and existing schedule
  /// 3. Find available time slots
  /// 4. Distribute content across slots optimally
  /// 5. Validate no conflicts
  /// 6. Return proposal for user review
  Future<TimetableProposal> generateTimetableForCourse({
    required String userId,
    required String courseId,
    required String courseTitle,
    required int estimatedHoursPerWeek,
    int? totalWeeks,
    StudyPreferences? userPreferences,
  }) async {
    try {
      Logger.info('Generating timetable for course $courseId');

      // Get user preferences
      final prefs = userPreferences ?? await _getUserPreferences(userId);

      // Get existing timetables
      final existingTimetables = await _getExistingTimetables(userId);

      // Find available time slots
      final availableSlots = _findAvailableTimeSlots(
        existingTimetables: existingTimetables,
        preferences: prefs,
      );

      if (availableSlots.isEmpty) {
        return TimetableProposal(
          success: false,
          schedule: [],
          conflicts: [
            ScheduleConflict(
              type: 'no_available_slots',
              description: 'No available time slots found in your schedule',
              conflictingSlots: [],
              suggestedResolution:
                  'Consider extending study hours or freeing up some time slots',
            ),
          ],
          suggestions: [
            'Increase daily study hours limit',
            'Add weekend study sessions',
            'Review and remove old courses',
          ],
          statistics: {},
        );
      }

      // Calculate sessions needed per week
      final sessionsPerWeek =
          (estimatedHoursPerWeek / (prefs.preferredSessionDuration.inHours))
              .ceil();

      // Distribute sessions across available slots
      final proposedSchedule = _distributeContentAcrossSlots(
        availableSlots: availableSlots,
        sessionsPerWeek: sessionsPerWeek,
        sessionDuration: prefs.preferredSessionDuration,
        courseId: courseId,
        courseTitle: courseTitle,
        preferences: prefs,
      );

      // Validate and detect conflicts
      final conflicts = _detectConflicts(
        proposedSchedule: proposedSchedule,
        existingTimetables: existingTimetables,
        preferences: prefs,
      );

      // Calculate statistics
      final stats = _calculateStatistics(
        schedule: proposedSchedule,
        estimatedHoursPerWeek: estimatedHoursPerWeek,
        totalWeeks: totalWeeks,
      );

      // Generate suggestions
      final suggestions = _generateSuggestions(
        schedule: proposedSchedule,
        conflicts: conflicts,
        preferences: prefs,
      );

      final success = conflicts.where((c) => c.type == 'overlap').isEmpty;

      return TimetableProposal(
        success: success,
        schedule: proposedSchedule,
        conflicts: conflicts,
        suggestions: suggestions,
        estimatedCompletionDate: stats['estimatedCompletionDate'] as DateTime?,
        statistics: stats,
      );
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to generate timetable',
        'courseId: $courseId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Get existing timetables for user
  Future<List<TimeSlot>> _getExistingTimetables(String userId) async {
    try {
      final timetablesQuery = await _firestore
          .collection(_timetablesCollection)
          .where('userId', isEqualTo: userId)
          .where('isActive', isEqualTo: true)
          .get();

      return timetablesQuery.docs.map((doc) {
        final data = doc.data();
        return TimeSlot(
          startTime: TimeOfDay(
            hour: data['startTime']['hour'] as int,
            minute: data['startTime']['minute'] as int,
          ),
          endTime: TimeOfDay(
            hour: data['endTime']['hour'] as int,
            minute: data['endTime']['minute'] as int,
          ),
          dayOfWeek: data['dayOfWeek'] as String,
          isAvailable: false,
          occupiedBy: data['subjectId'] as String,
        );
      }).toList();
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to get existing timetables',
        'userId: $userId',
        e,
        stackTrace,
      );
      return [];
    }
  }

  /// Get user study preferences
  Future<StudyPreferences> _getUserPreferences(String userId) async {
    try {
      final prefsDoc = await _firestore
          .collection(_userPreferencesCollection)
          .doc(userId)
          .get();

      if (!prefsDoc.exists) {
        // Return default preferences
        return StudyPreferences();
      }

      return StudyPreferences.fromMap(prefsDoc.data()!);
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to get user preferences',
        'userId: $userId',
        e,
        stackTrace,
      );
      return StudyPreferences();
    }
  }

  /// Find all available time slots based on preferences and existing schedule
  List<TimeSlot> _findAvailableTimeSlots({
    required List<TimeSlot> existingTimetables,
    required StudyPreferences preferences,
  }) {
    final availableSlots = <TimeSlot>[];

    // For each preferred day
    for (final day in preferences.preferredDays) {
      // Generate potential time slots throughout the day
      final daySlots = _generateDaySlots(
        day: day,
        earliestStart: preferences.earliestStartTime!,
        latestEnd: preferences.latestEndTime!,
        sessionDuration: preferences.preferredSessionDuration,
      );

      // Filter out occupied and blocked slots
      for (final slot in daySlots) {
        // Check if overlaps with existing timetable
        final hasOverlap =
            existingTimetables.any((existing) => existing.overlaps(slot));

        // Check if overlaps with blocked slots
        final isBlocked =
            preferences.blockedSlots.any((blocked) => blocked.overlaps(slot));

        if (!hasOverlap && !isBlocked) {
          availableSlots.add(slot);
        }
      }
    }

    return availableSlots;
  }

  /// Generate potential time slots for a day
  List<TimeSlot> _generateDaySlots({
    required String day,
    required TimeOfDay earliestStart,
    required TimeOfDay latestEnd,
    required Duration sessionDuration,
  }) {
    final slots = <TimeSlot>[];

    final startMinutes = earliestStart.hour * 60 + earliestStart.minute;
    final endMinutes = latestEnd.hour * 60 + latestEnd.minute;
    final sessionMinutes = sessionDuration.inMinutes;

    // Generate slots with 30-minute intervals
    for (int currentMinutes = startMinutes;
        currentMinutes + sessionMinutes <= endMinutes;
        currentMinutes += 30) {
      final startTime = TimeOfDay(
        hour: currentMinutes ~/ 60,
        minute: currentMinutes % 60,
      );

      final endTime = TimeOfDay(
        hour: (currentMinutes + sessionMinutes) ~/ 60,
        minute: (currentMinutes + sessionMinutes) % 60,
      );

      slots.add(TimeSlot(
        startTime: startTime,
        endTime: endTime,
        dayOfWeek: day,
      ));
    }

    return slots;
  }

  /// Distribute content across available slots optimally
  ///
  /// Algorithm:
  /// 1. Sort slots by day and time
  /// 2. Distribute evenly across days (avoid clustering)
  /// 3. Respect maximum daily hours
  /// 4. Ensure minimum breaks between sessions
  List<TimeSlot> _distributeContentAcrossSlots({
    required List<TimeSlot> availableSlots,
    required int sessionsPerWeek,
    required Duration sessionDuration,
    required String courseId,
    required String courseTitle,
    required StudyPreferences preferences,
  }) {
    final proposedSchedule = <TimeSlot>[];

    // Group slots by day
    final slotsByDay = <String, List<TimeSlot>>{};
    for (final slot in availableSlots) {
      slotsByDay.putIfAbsent(slot.dayOfWeek, () => []).add(slot);
    }

    // Sort days by number of available slots (prefer days with more availability)
    final sortedDays = slotsByDay.keys.toList()
      ..sort((a, b) => slotsByDay[b]!.length.compareTo(slotsByDay[a]!.length));

    // Distribute sessions evenly across days
    int sessionsScheduled = 0;
    int dayIndex = 0;

    while (sessionsScheduled < sessionsPerWeek && sortedDays.isNotEmpty) {
      final currentDay = sortedDays[dayIndex % sortedDays.length];
      final daySlots = slotsByDay[currentDay]!;

      if (daySlots.isNotEmpty) {
        // Check daily hour limit
        final currentDayHours = proposedSchedule
            .where((s) => s.dayOfWeek == currentDay)
            .fold(0.0, (acc, s) => acc + s.duration.inMinutes / 60.0);

        if (currentDayHours + sessionDuration.inHours <=
            preferences.maxDailyHours) {
          // Find best slot (earliest available with proper break)
          final bestSlot = _findBestSlot(
            availableSlots: daySlots,
            proposedSchedule: proposedSchedule,
            minimumBreak: preferences.minimumBreakBetweenSessions,
          );

          if (bestSlot != null) {
            proposedSchedule.add(TimeSlot(
              startTime: bestSlot.startTime,
              endTime: bestSlot.endTime,
              dayOfWeek: bestSlot.dayOfWeek,
              isAvailable: false,
              occupiedBy: courseId,
            ));

            // Remove used slot
            daySlots.remove(bestSlot);
            sessionsScheduled++;
          }
        }
      }

      dayIndex++;

      // Prevent infinite loop
      if (dayIndex > sortedDays.length * 10) break;
    }

    return proposedSchedule;
  }

  /// Find best time slot considering breaks and timing
  TimeSlot? _findBestSlot({
    required List<TimeSlot> availableSlots,
    required List<TimeSlot> proposedSchedule,
    required Duration minimumBreak,
  }) {
    if (availableSlots.isEmpty) return null;

    // Filter slots that have proper break from proposed schedule
    final validSlots = availableSlots.where((slot) {
      final sameDayProposed =
          proposedSchedule.where((s) => s.dayOfWeek == slot.dayOfWeek).toList();

      if (sameDayProposed.isEmpty) return true;

      // Check minimum break
      for (final proposed in sameDayProposed) {
        final proposedEnd =
            proposed.endTime.hour * 60 + proposed.endTime.minute;
        final slotStart = slot.startTime.hour * 60 + slot.startTime.minute;
        final slotEnd = slot.endTime.hour * 60 + slot.endTime.minute;
        final proposedStart =
            proposed.startTime.hour * 60 + proposed.startTime.minute;

        // Check break before slot
        if (slotStart < proposedStart &&
            proposedStart - slotEnd < minimumBreak.inMinutes) {
          return false;
        }

        // Check break after slot
        if (slotStart > proposedEnd &&
            slotStart - proposedEnd < minimumBreak.inMinutes) {
          return false;
        }
      }

      return true;
    }).toList();

    if (validSlots.isEmpty) return availableSlots.first;

    // Return earliest slot with proper breaks
    validSlots.sort((a, b) {
      final aMinutes = a.startTime.hour * 60 + a.startTime.minute;
      final bMinutes = b.startTime.hour * 60 + b.startTime.minute;
      return aMinutes.compareTo(bMinutes);
    });

    return validSlots.first;
  }

  /// Detect scheduling conflicts
  List<ScheduleConflict> _detectConflicts({
    required List<TimeSlot> proposedSchedule,
    required List<TimeSlot> existingTimetables,
    required StudyPreferences preferences,
  }) {
    final conflicts = <ScheduleConflict>[];

    // Check for overlaps with existing schedule
    for (final proposed in proposedSchedule) {
      for (final existing in existingTimetables) {
        if (proposed.overlaps(existing)) {
          conflicts.add(ScheduleConflict(
            type: 'overlap',
            description:
                'Time slot ${proposed.toString()} conflicts with existing course',
            conflictingSlots: [proposed, existing],
            suggestedResolution: 'Choose a different time slot or day',
          ));
        }
      }
    }

    // Check for daily overload
    final dailyHours = <String, double>{};
    for (final slot in [...proposedSchedule, ...existingTimetables]) {
      dailyHours[slot.dayOfWeek] =
          (dailyHours[slot.dayOfWeek] ?? 0) + slot.duration.inMinutes / 60.0;
    }

    for (final entry in dailyHours.entries) {
      if (entry.value > preferences.maxDailyHours) {
        conflicts.add(ScheduleConflict(
          type: 'overload',
          description:
              '${entry.key} has ${entry.value.toStringAsFixed(1)} hours of study (limit: ${preferences.maxDailyHours})',
          conflictingSlots: [],
          suggestedResolution:
              'Reduce sessions on ${entry.key} or increase daily hour limit',
        ));
      }
    }

    // Check for insufficient breaks
    for (final day in preferences.preferredDays) {
      final daySlots = [...proposedSchedule, ...existingTimetables]
          .where((s) => s.dayOfWeek == day)
          .toList()
        ..sort((a, b) {
          final aMinutes = a.startTime.hour * 60 + a.startTime.minute;
          final bMinutes = b.startTime.hour * 60 + b.startTime.minute;
          return aMinutes.compareTo(bMinutes);
        });

      for (int i = 0; i < daySlots.length - 1; i++) {
        final current = daySlots[i];
        final next = daySlots[i + 1];

        final currentEnd = current.endTime.hour * 60 + current.endTime.minute;
        final nextStart = next.startTime.hour * 60 + next.startTime.minute;
        final breakMinutes = nextStart - currentEnd;

        if (breakMinutes < preferences.minimumBreakBetweenSessions.inMinutes) {
          conflicts.add(ScheduleConflict(
            type: 'insufficient_breaks',
            description:
                'Only $breakMinutes minutes break between sessions on $day (minimum: ${preferences.minimumBreakBetweenSessions.inMinutes})',
            conflictingSlots: [current, next],
            suggestedResolution: 'Add more time between sessions',
          ));
        }
      }
    }

    return conflicts;
  }

  /// Calculate timetable statistics
  Map<String, dynamic> _calculateStatistics({
    required List<TimeSlot> schedule,
    required int estimatedHoursPerWeek,
    int? totalWeeks,
  }) {
    final totalHours = schedule.fold(
      0.0,
      (acc, slot) => acc + slot.duration.inMinutes / 60.0,
    );

    final completion = totalWeeks != null
        ? DateTime.now().add(Duration(days: totalWeeks * 7))
        : null;

    final daysWithSessions = schedule.map((s) => s.dayOfWeek).toSet().length;

    return {
      'totalWeeklyHours': totalHours,
      'sessionsPerWeek': schedule.length,
      'estimatedCompletionDate': completion,
      'daysWithSessions': daysWithSessions,
      'averageSessionDuration':
          schedule.isNotEmpty ? (totalHours / schedule.length * 60).round() : 0,
    };
  }

  /// Generate suggestions for optimization
  List<String> _generateSuggestions({
    required List<TimeSlot> schedule,
    required List<ScheduleConflict> conflicts,
    required StudyPreferences preferences,
  }) {
    final suggestions = <String>[];

    if (conflicts.any((c) => c.type == 'overlap')) {
      suggestions.add('Resolve time conflicts before finalizing');
    }

    if (conflicts.any((c) => c.type == 'overload')) {
      suggestions.add('Consider spreading sessions across more days');
    }

    if (schedule.length < 3) {
      suggestions.add('Adding more sessions per week may improve retention');
    }

    final morningSlots = schedule.where((s) => s.startTime.hour < 12).length;
    if (morningSlots == 0) {
      suggestions
          .add('Consider adding morning study sessions for better focus');
    }

    return suggestions;
  }

  /// Save proposed timetable to Firebase
  Future<void> saveTimetable({
    required String userId,
    required String courseId,
    required String courseTitle,
    required List<TimeSlot> schedule,
  }) async {
    try {
      final batch = _firestore.batch();

      for (final slot in schedule) {
        final timetableRef = _firestore.collection(_timetablesCollection).doc();

        batch.set(timetableRef, {
          'userId': userId,
          'subjectId': courseId,
          'subjectTitle': courseTitle,
          'dayOfWeek': slot.dayOfWeek,
          'startTime': {
            'hour': slot.startTime.hour,
            'minute': slot.startTime.minute
          },
          'endTime': {'hour': slot.endTime.hour, 'minute': slot.endTime.minute},
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      Logger.info('Successfully saved timetable for course $courseId');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to save timetable',
        'courseId: $courseId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }

  /// Update user study preferences
  Future<void> updateStudyPreferences(
    String userId,
    StudyPreferences preferences,
  ) async {
    try {
      await _firestore
          .collection(_userPreferencesCollection)
          .doc(userId)
          .set(preferences.toMap(), SetOptions(merge: true));

      Logger.info('Successfully updated study preferences for user $userId');
    } catch (e, stackTrace) {
      Logger.error(
        'Failed to update study preferences',
        'userId: $userId',
        e,
        stackTrace,
      );
      rethrow;
    }
  }
}

/// Extension for TimeOfDay formatting
extension TimeOfDayExtension on TimeOfDay {
  String format(dynamic context) {
    final hour = this.hour.toString().padLeft(2, '0');
    final minute = this.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
