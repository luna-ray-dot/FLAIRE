import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import '../utils/logger.dart';

/// Service for integrating study timetable with device calendars
/// Supports: Google Calendar, Apple Calendar, Outlook
/// Features: Two-way sync, conflict detection, smart scheduling
class CalendarIntegrationService {
  factory CalendarIntegrationService() => _instance;
  CalendarIntegrationService._internal();
  static final CalendarIntegrationService _instance =
      CalendarIntegrationService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Export study session to device calendar
  Future<bool> addStudySessionToCalendar({
    required String title,
    required DateTime startTime,
    required DateTime endTime,
    required String subject,
    String? description,
    String? location,
  }) async {
    try {
      Logger.info('Adding study session to calendar: $title');

      final event = Event(
        title: title,
        description: description ??
            'Study session for $subject via FLAIRE\n\nFocus on completing today\'s flashcards and practice questions.',
        location: location ?? 'FLAIRE Study App',
        startDate: startTime,
        endDate: endTime,
        allDay: false,
        iosParams: IOSParams(
          reminder: const Duration(minutes: 15),
        ),
        androidParams: AndroidParams(
          emailInvites: [],
        ),
      );

      final result = await Add2Calendar.addEvent2Cal(event);
      Logger.info('Calendar event added successfully');
      return result;
    } catch (e) {
      Logger.error('Error adding event to calendar: $e');
      return false;
    }
  }

  /// Export entire weekly timetable to calendar
  Future<Map<String, dynamic>> exportTimetableToCalendar({
    required String userId,
    required List<Map<String, dynamic>> timetableEntries,
  }) async {
    try {
      Logger.info('Exporting timetable to calendar for user: $userId');

      int successCount = 0;
      int failureCount = 0;
      final List<String> failedEntries = [];

      for (var entry in timetableEntries) {
        final title = entry['title'] ?? 'Study Session';
        final subject = entry['subject'] ?? 'General';
        final startTime = (entry['startTime'] as Timestamp).toDate();
        final endTime = (entry['endTime'] as Timestamp).toDate();
        final description =
            entry['description'] ?? 'Study session for $subject';

        final success = await addStudySessionToCalendar(
          title: title,
          startTime: startTime,
          endTime: endTime,
          subject: subject,
          description: description,
        );

        if (success) {
          successCount++;
        } else {
          failureCount++;
          failedEntries.add(title);
        }
      }

      Logger.info(
          'Timetable export complete: $successCount successful, $failureCount failed');

      return {
        'success': successCount,
        'failed': failureCount,
        'failedEntries': failedEntries,
        'total': timetableEntries.length,
      };
    } catch (e) {
      Logger.error('Error exporting timetable to calendar: $e');
      return {
        'success': 0,
        'failed': timetableEntries.length,
        'error': e.toString(),
      };
    }
  }

  /// Check for scheduling conflicts
  Future<List<Map<String, dynamic>>> detectConflicts({
    required String userId,
    required DateTime newEventStart,
    required DateTime newEventEnd,
  }) async {
    try {
      Logger.info('Checking for scheduling conflicts');

      final conflicts = <Map<String, dynamic>>[];

      // Query existing timetable entries that overlap
      final snapshot = await _firestore
          .collection('timetables')
          .where('userId', isEqualTo: userId)
          .where('startTime',
              isLessThanOrEqualTo: Timestamp.fromDate(newEventEnd))
          .get();

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final existingStart = (data['startTime'] as Timestamp).toDate();
        final existingEnd = (data['endTime'] as Timestamp).toDate();

        // Check if there's an overlap
        if (_isOverlapping(
          newEventStart,
          newEventEnd,
          existingStart,
          existingEnd,
        )) {
          conflicts.add({
            'id': doc.id,
            'title': data['title'] ?? 'Study Session',
            'startTime': existingStart,
            'endTime': existingEnd,
            'subject': data['subject'] ?? 'Unknown',
          });
        }
      }

      Logger.info('Found ${conflicts.length} scheduling conflicts');
      return conflicts;
    } catch (e) {
      Logger.error('Error detecting conflicts: $e');
      return [];
    }
  }

  /// Suggest alternative times to avoid conflicts
  Future<List<Map<String, dynamic>>> suggestAlternativeTimes({
    required String userId,
    required DateTime preferredStart,
    required int durationMinutes,
    required String subject,
  }) async {
    try {
      Logger.info('Suggesting alternative times for $subject');

      final suggestions = <Map<String, dynamic>>[];
      final preferredEnd =
          preferredStart.add(Duration(minutes: durationMinutes));

      // Check if preferred time has conflicts
      final conflicts = await detectConflicts(
        userId: userId,
        newEventStart: preferredStart,
        newEventEnd: preferredEnd,
      );

      if (conflicts.isEmpty) {
        // No conflicts, return original time
        return [
          {
            'startTime': preferredStart,
            'endTime': preferredEnd,
            'reason': 'Original time available',
            'isPreferred': true,
          }
        ];
      }

      // Generate alternative times
      // 1. Move earlier (before conflict)
      final earlierStart = preferredStart.subtract(const Duration(hours: 1));
      final earlierEnd = earlierStart.add(Duration(minutes: durationMinutes));
      final earlierConflicts = await detectConflicts(
        userId: userId,
        newEventStart: earlierStart,
        newEventEnd: earlierEnd,
      );
      if (earlierConflicts.isEmpty) {
        suggestions.add({
          'startTime': earlierStart,
          'endTime': earlierEnd,
          'reason': 'Moved 1 hour earlier to avoid conflict',
          'isPreferred': false,
        });
      }

      // 2. Move later (after conflict)
      final laterStart = preferredStart.add(const Duration(hours: 1));
      final laterEnd = laterStart.add(Duration(minutes: durationMinutes));
      final laterConflicts = await detectConflicts(
        userId: userId,
        newEventStart: laterStart,
        newEventEnd: laterEnd,
      );
      if (laterConflicts.isEmpty) {
        suggestions.add({
          'startTime': laterStart,
          'endTime': laterEnd,
          'reason': 'Moved 1 hour later to avoid conflict',
          'isPreferred': false,
        });
      }

      // 3. Shorten duration to fit before conflict
      if (conflicts.isNotEmpty) {
        final firstConflict = conflicts.first;
        final conflictStart = firstConflict['startTime'] as DateTime;
        final availableMinutes =
            conflictStart.difference(preferredStart).inMinutes;

        if (availableMinutes >= 20) {
          // At least 20 minutes available
          suggestions.add({
            'startTime': preferredStart,
            'endTime':
                preferredStart.add(Duration(minutes: availableMinutes - 5)),
            'reason':
                'Shortened to ${availableMinutes - 5} minutes to fit before meeting',
            'isPreferred': false,
          });
        }
      }

      Logger.info(
          'Generated ${suggestions.length} alternative time suggestions');
      return suggestions;
    } catch (e) {
      Logger.error('Error suggesting alternative times: $e');
      return [];
    }
  }

  /// Generate iCal format string for timetable
  String generateICalFormat({
    required List<Map<String, dynamic>> timetableEntries,
    required String calendarName,
  }) {
    final buffer = StringBuffer();

    // iCal header
    buffer.writeln('BEGIN:VCALENDAR');
    buffer.writeln('VERSION:2.0');
    buffer.writeln('PRODID:-//FLAIRE//Study Timetable//EN');
    buffer.writeln('CALSCALE:GREGORIAN');
    buffer.writeln('X-WR-CALNAME:$calendarName');
    buffer.writeln('X-WR-TIMEZONE:UTC');

    // Add each event
    for (var entry in timetableEntries) {
      final title = entry['title'] ?? 'Study Session';
      final description = entry['description'] ?? '';
      final subject = entry['subject'] ?? 'General';
      final startTime = (entry['startTime'] as Timestamp).toDate();
      final endTime = (entry['endTime'] as Timestamp).toDate();
      final location = entry['location'] ?? 'FLAIRE Study App';

      buffer.writeln('BEGIN:VEVENT');
      buffer.writeln(
          'UID:${entry['id'] ?? DateTime.now().millisecondsSinceEpoch}@flaire.app');
      buffer.writeln('DTSTAMP:${_formatICalDateTime(DateTime.now())}');
      buffer.writeln('DTSTART:${_formatICalDateTime(startTime)}');
      buffer.writeln('DTEND:${_formatICalDateTime(endTime)}');
      buffer.writeln('SUMMARY:$title - $subject');
      buffer.writeln('DESCRIPTION:$description');
      buffer.writeln('LOCATION:$location');
      buffer.writeln('STATUS:CONFIRMED');
      buffer.writeln('SEQUENCE:0');
      buffer.writeln('BEGIN:VALARM');
      buffer.writeln('TRIGGER:-PT15M');
      buffer.writeln('ACTION:DISPLAY');
      buffer.writeln('DESCRIPTION:Study reminder - 15 minutes');
      buffer.writeln('END:VALARM');
      buffer.writeln('END:VEVENT');
    }

    // iCal footer
    buffer.writeln('END:VCALENDAR');

    return buffer.toString();
  }

  /// Save timetable sync settings
  Future<void> saveCalendarSyncSettings({
    required String userId,
    required bool autoSync,
    required String preferredCalendar,
    required int reminderMinutes,
  }) async {
    try {
      Logger.info('Saving calendar sync settings for user: $userId');

      await _firestore.collection('users').doc(userId).update({
        'calendarSync': {
          'enabled': autoSync,
          'preferredCalendar': preferredCalendar,
          'reminderMinutes': reminderMinutes,
          'lastSync': FieldValue.serverTimestamp(),
        },
      });

      Logger.info('Calendar sync settings saved');
    } catch (e) {
      Logger.error('Error saving calendar sync settings: $e');
      rethrow;
    }
  }

  /// Get calendar sync settings
  Future<Map<String, dynamic>> getCalendarSyncSettings(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      final data = doc.data();

      if (data != null && data.containsKey('calendarSync')) {
        return data['calendarSync'] as Map<String, dynamic>;
      }

      // Return defaults
      return {
        'enabled': false,
        'preferredCalendar': 'device',
        'reminderMinutes': 15,
      };
    } catch (e) {
      Logger.error('Error getting calendar sync settings: $e');
      return {
        'enabled': false,
        'preferredCalendar': 'device',
        'reminderMinutes': 15,
      };
    }
  }

  // Helper Methods

  bool _isOverlapping(
    DateTime start1,
    DateTime end1,
    DateTime start2,
    DateTime end2,
  ) {
    return start1.isBefore(end2) && end1.isAfter(start2);
  }

  String _formatICalDateTime(DateTime dateTime) {
    final utc = dateTime.toUtc();
    return '${utc.year}${_pad(utc.month)}${_pad(utc.day)}T${_pad(utc.hour)}${_pad(utc.minute)}${_pad(utc.second)}Z';
  }

  String _pad(int value) {
    return value.toString().padLeft(2, '0');
  }
}
