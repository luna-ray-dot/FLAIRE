import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/group_event.dart';
import '../utils/logger.dart';
import '../utils/notification_integration.dart';

/// Service for managing group events
class GroupEventService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create a new event
  Future<GroupEvent> createEvent({
    required String groupId,
    required String title,
    required String description,
    required DateTime startTime,
    DateTime? endTime,
    String? location,
    required String createdBy,
    required String createdByName,
  }) async {
    try {
      // Validate
      if (title.trim().isEmpty) {
        throw Exception('Event title is required');
      }

      if (startTime.isBefore(DateTime.now())) {
        throw Exception('Event start time must be in the future');
      }

      if (endTime != null && endTime.isBefore(startTime)) {
        throw Exception('Event end time must be after start time');
      }

      // Create event
      final eventRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc();

      final event = GroupEvent(
        id: eventRef.id,
        groupId: groupId,
        title: title.trim(),
        description: description.trim(),
        startTime: startTime,
        endTime: endTime,
        location: location?.trim(),
        createdBy: createdBy,
        createdByName: createdByName,
        createdAt: DateTime.now(),
      );

      await eventRef.set(event.toFirestore());

      // Notify group members about new event
      await _notifyEventCreated(
        groupId: groupId,
        eventId: event.id,
        title: title,
        startTime: startTime,
      );

      Logger.info('Event created: ${event.id}');
      return event;
    } catch (e) {
      Logger.error('Error creating event: $e');
      rethrow;
    }
  }

  /// Get a single event
  Future<GroupEvent?> getEvent(String groupId, String eventId) async {
    try {
      final doc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc(eventId)
          .get();

      if (!doc.exists) return null;

      return GroupEvent.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting event: $e');
      return null;
    }
  }

  /// Stream group events
  Stream<List<GroupEvent>> streamGroupEvents({
    required String groupId,
    bool upcomingOnly = false,
  }) {
    try {
      var query = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .orderBy('startTime', descending: false);

      if (upcomingOnly) {
        query = query.where('startTime',
            isGreaterThan: Timestamp.fromDate(DateTime.now()));
      }

      return query.snapshots().map((snapshot) {
        return snapshot.docs
            .map((doc) => GroupEvent.fromFirestore(doc))
            .where((event) => !event.isCancelled)
            .toList();
      });
    } catch (e) {
      Logger.error('Error streaming events: $e');
      return Stream.value([]);
    }
  }

  /// RSVP to an event
  Future<void> rsvp({
    required String groupId,
    required String eventId,
    required String userId,
    required String userName,
    required RSVPStatus status,
    String? note,
  }) async {
    try {
      await _firestore.runTransaction((transaction) async {
        // Get event
        final eventRef = _firestore
            .collection('groups')
            .doc(groupId)
            .collection('events')
            .doc(eventId);

        final eventDoc = await transaction.get(eventRef);
        if (!eventDoc.exists) {
          throw Exception('Event not found');
        }

        final event = GroupEvent.fromFirestore(eventDoc);

        // Check if event is cancelled
        if (event.isCancelled) {
          throw Exception('Cannot RSVP to cancelled event');
        }

        // Update RSVP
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

        // Update event
        transaction.update(eventRef, {
          'rsvps': updatedRsvps
              .map((k, v) => MapEntry(k, v.toString().split('.').last)),
          'attendees': updatedAttendees,
        });

        // Save RSVP record
        final rsvpRef = eventRef.collection('rsvps').doc(userId);
        final rsvp = EventRSVP(
          eventId: eventId,
          userId: userId,
          userName: userName,
          status: status,
          respondedAt: DateTime.now(),
          note: note,
        );

        transaction.set(rsvpRef, rsvp.toFirestore());
      });

      Logger.info('RSVP recorded: $eventId - $userId - $status');
    } catch (e) {
      Logger.error('Error recording RSVP: $e');
      rethrow;
    }
  }

  /// Get user's RSVP for an event
  Future<EventRSVP?> getUserRSVP({
    required String groupId,
    required String eventId,
    required String userId,
  }) async {
    try {
      final doc = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc(eventId)
          .collection('rsvps')
          .doc(userId)
          .get();

      if (!doc.exists) return null;

      return EventRSVP.fromFirestore(doc);
    } catch (e) {
      Logger.error('Error getting RSVP: $e');
      return null;
    }
  }

  /// Stream user's RSVP
  Stream<EventRSVP?> streamUserRSVP({
    required String groupId,
    required String eventId,
    required String userId,
  }) {
    try {
      return _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc(eventId)
          .collection('rsvps')
          .doc(userId)
          .snapshots()
          .map((doc) => doc.exists ? EventRSVP.fromFirestore(doc) : null);
    } catch (e) {
      Logger.error('Error streaming RSVP: $e');
      return Stream.value(null);
    }
  }

  /// Get all RSVPs for an event
  Future<List<EventRSVP>> getEventRSVPs({
    required String groupId,
    required String eventId,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc(eventId)
          .collection('rsvps')
          .get();

      return snapshot.docs.map((doc) => EventRSVP.fromFirestore(doc)).toList();
    } catch (e) {
      Logger.error('Error getting event RSVPs: $e');
      return [];
    }
  }

  /// Update event
  Future<void> updateEvent({
    required String groupId,
    required String eventId,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    String? location,
  }) async {
    try {
      final updates = <String, dynamic>{};

      if (title != null && title.trim().isNotEmpty) {
        updates['title'] = title.trim();
      }

      if (description != null) {
        updates['description'] = description.trim();
      }

      if (startTime != null) {
        if (startTime.isBefore(DateTime.now())) {
          throw Exception('Event start time must be in the future');
        }
        updates['startTime'] = Timestamp.fromDate(startTime);
      }

      if (endTime != null) {
        updates['endTime'] = Timestamp.fromDate(endTime);
      }

      if (location != null) {
        updates['location'] = location.trim();
      }

      if (updates.isEmpty) return;

      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc(eventId)
          .update(updates);

      Logger.info('Event updated: $eventId');
    } catch (e) {
      Logger.error('Error updating event: $e');
      rethrow;
    }
  }

  /// Cancel event
  Future<void> cancelEvent({
    required String groupId,
    required String eventId,
  }) async {
    try {
      await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc(eventId)
          .update({'isCancelled': true});

      Logger.info('Event cancelled: $eventId');
    } catch (e) {
      Logger.error('Error cancelling event: $e');
      rethrow;
    }
  }

  /// Delete event
  Future<void> deleteEvent({
    required String groupId,
    required String eventId,
  }) async {
    try {
      // Delete all RSVPs first
      final rsvpsSnapshot = await _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc(eventId)
          .collection('rsvps')
          .get();

      final batch = _firestore.batch();

      for (var doc in rsvpsSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Delete event
      final eventRef = _firestore
          .collection('groups')
          .doc(groupId)
          .collection('events')
          .doc(eventId);

      batch.delete(eventRef);

      await batch.commit();

      Logger.info('Event deleted: $eventId');
    } catch (e) {
      Logger.error('Error deleting event: $e');
      rethrow;
    }
  }

  /// Get event statistics
  Future<Map<String, dynamic>> getEventStats({
    required String groupId,
    required String eventId,
  }) async {
    try {
      final event = await getEvent(groupId, eventId);
      if (event == null) return {};

      final rsvpCounts = event.rsvpCounts;

      return {
        'totalRSVPs': event.rsvps.length,
        'going': rsvpCounts[RSVPStatus.yes] ?? 0,
        'notGoing': rsvpCounts[RSVPStatus.no] ?? 0,
        'maybe': rsvpCounts[RSVPStatus.maybe] ?? 0,
        'hasStarted': event.hasStarted,
        'hasEnded': event.hasEnded,
        'isInProgress': event.isInProgress,
        'isUpcoming': event.isUpcoming,
        'isCancelled': event.isCancelled,
      };
    } catch (e) {
      Logger.error('Error getting event stats: $e');
      return {};
    }
  }

  // ============================================================================
  // NOTIFICATIONS
  // ============================================================================

  /// Notify group members about a new event
  Future<void> _notifyEventCreated({
    required String groupId,
    required String eventId,
    required String title,
    required DateTime startTime,
  }) async {
    try {
      // Get group members
      final groupDoc = await _firestore.collection('groups').doc(groupId).get();
      if (!groupDoc.exists) return;

      final groupData = groupDoc.data();
      final members = List<String>.from(groupData?['members'] ?? []);

      // Notify all members about the new event
      for (final memberId in members) {
        await NotificationIntegration.eventCreated(
          userId: memberId,
          eventId: eventId,
          eventTitle: title,
          eventDate: startTime,
        );
      }

      Logger.info('Event creation notifications sent for event $eventId');
    } catch (e) {
      Logger.error('Error sending event notifications: $e');
      // Don't rethrow - notifications are non-critical
    }
  }
}
