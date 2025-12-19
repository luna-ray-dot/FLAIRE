import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:add_2_calendar/add_2_calendar.dart';
import '../models/group_event.dart';

/// Service for managing group events
class GroupEventsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Get reference to events collection
  CollectionReference get _eventsCollection =>
      _firestore.collection('groupEvents');

  /// Create a new event
  Future<GroupEvent> createEvent({
    required String groupId,
    required String createdBy,
    required String createdByName,
    required String title,
    required String description,
    required DateTime startTime,
    DateTime? endTime,
    String? location,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final now = DateTime.now();

      final event = GroupEvent(
        id: '', // Will be set by Firestore
        groupId: groupId,
        title: title,
        description: description,
        startTime: startTime,
        endTime: endTime,
        location: location,
        createdBy: createdBy,
        createdByName: createdByName,
        createdAt: now,
        metadata: metadata ?? {},
        rsvps: {},
        attendees: [],
      );

      final docRef = await _eventsCollection.add(event.toFirestore());

      return event.copyWith(id: docRef.id);
    } catch (e) {
      print('❌ Error creating event: $e');
      rethrow;
    }
  }

  /// Update an existing event
  Future<void> updateEvent({
    required String eventId,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    String? location,
    bool? isCancelled,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final updates = <String, dynamic>{};

      if (title != null) updates['title'] = title;
      if (description != null) updates['description'] = description;
      if (startTime != null) {
        updates['startTime'] = Timestamp.fromDate(startTime);
      }
      if (endTime != null) {
        updates['endTime'] = Timestamp.fromDate(endTime);
      }
      if (location != null) updates['location'] = location;
      if (isCancelled != null) updates['isCancelled'] = isCancelled;
      if (metadata != null) updates['metadata'] = metadata;

      await _eventsCollection.doc(eventId).update(updates);
    } catch (e) {
      print('❌ Error updating event: $e');
      rethrow;
    }
  }

  /// Delete an event
  Future<void> deleteEvent(String eventId) async {
    try {
      await _eventsCollection.doc(eventId).delete();
    } catch (e) {
      print('❌ Error deleting event: $e');
      rethrow;
    }
  }

  /// Get a single event by ID
  Future<GroupEvent?> getEvent(String eventId) async {
    try {
      final doc = await _eventsCollection.doc(eventId).get();

      if (!doc.exists) return null;

      return GroupEvent.fromFirestore(doc);
    } catch (e) {
      print('❌ Error getting event: $e');
      return null;
    }
  }

  /// Get all events for a group
  Future<List<GroupEvent>> getGroupEvents(
    String groupId, {
    bool includeExpired = false,
  }) async {
    try {
      Query query = _eventsCollection.where('groupId', isEqualTo: groupId);

      if (!includeExpired) {
        // Only get events that haven't ended yet
        query = query.where(
          'startTime',
          isGreaterThan: Timestamp.fromDate(
            DateTime.now().subtract(const Duration(days: 1)),
          ),
        );
      }

      final snapshot = await query.orderBy('startTime').get();

      return snapshot.docs.map((doc) => GroupEvent.fromFirestore(doc)).toList();
    } catch (e) {
      print('❌ Error getting group events: $e');
      return [];
    }
  }

  /// Get upcoming events for a group
  Future<List<GroupEvent>> getUpcomingEvents(String groupId) async {
    try {
      final now = DateTime.now();

      final snapshot = await _eventsCollection
          .where('groupId', isEqualTo: groupId)
          .where('startTime', isGreaterThan: Timestamp.fromDate(now))
          .where('isCancelled', isEqualTo: false)
          .orderBy('startTime')
          .limit(10)
          .get();

      return snapshot.docs.map((doc) => GroupEvent.fromFirestore(doc)).toList();
    } catch (e) {
      print('❌ Error getting upcoming events: $e');
      return [];
    }
  }

  /// Get events for a specific date range
  Future<List<GroupEvent>> getEventsInRange(
    String groupId,
    DateTime startDate,
    DateTime endDate,
  ) async {
    try {
      final snapshot = await _eventsCollection
          .where('groupId', isEqualTo: groupId)
          .where('startTime',
              isGreaterThanOrEqualTo: Timestamp.fromDate(startDate))
          .where('startTime', isLessThanOrEqualTo: Timestamp.fromDate(endDate))
          .orderBy('startTime')
          .get();

      return snapshot.docs.map((doc) => GroupEvent.fromFirestore(doc)).toList();
    } catch (e) {
      print('❌ Error getting events in range: $e');
      return [];
    }
  }

  /// Stream events for a group
  Stream<List<GroupEvent>> watchGroupEvents(String groupId) {
    return _eventsCollection
        .where('groupId', isEqualTo: groupId)
        .orderBy('startTime')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => GroupEvent.fromFirestore(doc)).toList());
  }

  /// RSVP to an event
  Future<void> rsvpToEvent({
    required String eventId,
    required String userId,
    required RSVPStatus status,
  }) async {
    try {
      // Get current event
      final eventDoc = await _eventsCollection.doc(eventId).get();
      if (!eventDoc.exists) {
        throw Exception('Event not found');
      }

      final event = GroupEvent.fromFirestore(eventDoc);
      final updatedRsvps = Map<String, RSVPStatus>.from(event.rsvps);
      updatedRsvps[userId] = status;

      // Update attendees list
      final updatedAttendees = List<String>.from(event.attendees);
      if (status == RSVPStatus.yes && !updatedAttendees.contains(userId)) {
        updatedAttendees.add(userId);
      } else if (status != RSVPStatus.yes &&
          updatedAttendees.contains(userId)) {
        updatedAttendees.remove(userId);
      }

      // Update Firestore
      await _eventsCollection.doc(eventId).update({
        'rsvps': updatedRsvps
            .map((k, v) => MapEntry(k, v.toString().split('.').last)),
        'attendees': updatedAttendees,
      });
    } catch (e) {
      print('❌ Error RSVPing to event: $e');
      rethrow;
    }
  }

  /// Get user's RSVP status for an event
  Future<RSVPStatus?> getUserRsvpStatus(
    String eventId,
    String userId,
  ) async {
    try {
      final event = await getEvent(eventId);
      return event?.rsvps[userId];
    } catch (e) {
      print('❌ Error getting user RSVP status: $e');
      return null;
    }
  }

  /// Get events user has RSVP'd yes to
  Future<List<GroupEvent>> getUserAttendingEvents(String userId) async {
    try {
      final snapshot = await _eventsCollection
          .where('attendees', arrayContains: userId)
          .where('startTime', isGreaterThan: Timestamp.fromDate(DateTime.now()))
          .orderBy('startTime')
          .get();

      return snapshot.docs.map((doc) => GroupEvent.fromFirestore(doc)).toList();
    } catch (e) {
      print('❌ Error getting user attending events: $e');
      return [];
    }
  }

  /// Cancel an event
  Future<void> cancelEvent(String eventId) async {
    try {
      await _eventsCollection.doc(eventId).update({'isCancelled': true});
    } catch (e) {
      print('❌ Error cancelling event: $e');
      rethrow;
    }
  }

  /// Export event to device calendar
  Future<bool> exportToDeviceCalendar(GroupEvent event) async {
    try {
      final calendarEvent = Event(
        title: event.title,
        description: event.description,
        location: event.location ?? '',
        startDate: event.startTime,
        endDate: event.endTime ?? event.startTime.add(const Duration(hours: 1)),
        iosParams: const IOSParams(
          reminder: Duration(minutes: 30),
        ),
        androidParams: const AndroidParams(
          emailInvites: [],
        ),
      );

      final result = await Add2Calendar.addEvent2Cal(calendarEvent);
      return result;
    } catch (e) {
      print('❌ Error exporting to device calendar: $e');
      return false;
    }
  }

  /// Get events happening today in a group
  Future<List<GroupEvent>> getTodayEvents(String groupId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      return await getEventsInRange(groupId, startOfDay, endOfDay);
    } catch (e) {
      print('❌ Error getting today events: $e');
      return [];
    }
  }

  /// Get events happening this week in a group
  Future<List<GroupEvent>> getWeekEvents(String groupId) async {
    try {
      final now = DateTime.now();
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final startOfWeekDay =
          DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
      final endOfWeek = startOfWeekDay.add(const Duration(days: 7));

      return await getEventsInRange(groupId, startOfWeekDay, endOfWeek);
    } catch (e) {
      print('❌ Error getting week events: $e');
      return [];
    }
  }

  /// Get events happening this month in a group
  Future<List<GroupEvent>> getMonthEvents(String groupId,
      [DateTime? month]) async {
    try {
      final targetMonth = month ?? DateTime.now();
      final startOfMonth = DateTime(targetMonth.year, targetMonth.month, 1);
      final endOfMonth =
          DateTime(targetMonth.year, targetMonth.month + 1, 0, 23, 59, 59);

      return await getEventsInRange(groupId, startOfMonth, endOfMonth);
    } catch (e) {
      print('❌ Error getting month events: $e');
      return [];
    }
  }

  /// Get event count for a group
  Future<int> getEventCount(String groupId) async {
    try {
      final snapshot = await _eventsCollection
          .where('groupId', isEqualTo: groupId)
          .where('isCancelled', isEqualTo: false)
          .get();

      return snapshot.docs.length;
    } catch (e) {
      print('❌ Error getting event count: $e');
      return 0;
    }
  }

  /// Check if user created an event
  bool isEventCreator(GroupEvent event, String userId) {
    return event.createdBy == userId;
  }

  /// Get events created by a user
  Future<List<GroupEvent>> getUserCreatedEvents(String userId) async {
    try {
      final snapshot = await _eventsCollection
          .where('createdBy', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => GroupEvent.fromFirestore(doc)).toList();
    } catch (e) {
      print('❌ Error getting user created events: $e');
      return [];
    }
  }
}
