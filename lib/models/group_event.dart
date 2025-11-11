import 'package:cloud_firestore/cloud_firestore.dart';

/// RSVP response types for events
enum RSVPStatus { yes, no, maybe }

/// Model for group events
class GroupEvent {
  final String id;
  final String groupId;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime? endTime;
  final String? location;
  final String createdBy;
  final String createdByName;
  final DateTime createdAt;
  final bool isCancelled;
  final Map<String, dynamic> metadata;

  // RSVP tracking
  final Map<String, RSVPStatus> rsvps; // userId -> status
  final List<String> attendees; // Users who said yes

  GroupEvent({
    required this.id,
    required this.groupId,
    required this.title,
    required this.description,
    required this.startTime,
    this.endTime,
    this.location,
    required this.createdBy,
    required this.createdByName,
    required this.createdAt,
    this.isCancelled = false,
    this.metadata = const {},
    this.rsvps = const {},
    this.attendees = const [],
  });

  /// Check if event has already started
  bool get hasStarted => DateTime.now().isAfter(startTime);

  /// Check if event has ended
  bool get hasEnded => endTime != null && DateTime.now().isAfter(endTime!);

  /// Check if event is in progress
  bool get isInProgress {
    final now = DateTime.now();
    return now.isAfter(startTime) &&
        (endTime == null || now.isBefore(endTime!));
  }

  /// Check if event is upcoming
  bool get isUpcoming => DateTime.now().isBefore(startTime) && !isCancelled;

  /// Get event duration in minutes
  int? get durationMinutes {
    if (endTime == null) return null;
    return endTime!.difference(startTime).inMinutes;
  }

  /// Get RSVP counts
  Map<RSVPStatus, int> get rsvpCounts {
    final counts = {
      RSVPStatus.yes: 0,
      RSVPStatus.no: 0,
      RSVPStatus.maybe: 0,
    };

    for (var status in rsvps.values) {
      counts[status] = (counts[status] ?? 0) + 1;
    }

    return counts;
  }

  /// Get list of users by RSVP status
  List<String> getUsersByStatus(RSVPStatus status) {
    return rsvps.entries
        .where((entry) => entry.value == status)
        .map((entry) => entry.key)
        .toList();
  }

  /// Create from Firestore document
  factory GroupEvent.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return GroupEvent(
      id: doc.id,
      groupId: data['groupId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null
          ? (data['endTime'] as Timestamp).toDate()
          : null,
      location: data['location'] as String?,
      createdBy: data['createdBy'] ?? '',
      createdByName: data['createdByName'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      isCancelled: data['isCancelled'] ?? false,
      metadata: data['metadata'] != null
          ? Map<String, dynamic>.from(data['metadata'] as Map)
          : {},
      rsvps: data['rsvps'] != null
          ? Map<String, RSVPStatus>.from(
              (data['rsvps'] as Map).map((k, v) => MapEntry(
                    k.toString(),
                    RSVPStatus.values.firstWhere(
                      (e) => e.toString().split('.').last == v,
                      orElse: () => RSVPStatus.maybe,
                    ),
                  )),
            )
          : {},
      attendees: data['attendees'] != null
          ? List<String>.from(data['attendees'] as List)
          : [],
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'title': title,
      'description': description,
      'startTime': Timestamp.fromDate(startTime),
      if (endTime != null) 'endTime': Timestamp.fromDate(endTime!),
      if (location != null) 'location': location,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'createdAt': Timestamp.fromDate(createdAt),
      'isCancelled': isCancelled,
      'metadata': metadata,
      'rsvps': rsvps.map((k, v) => MapEntry(k, v.toString().split('.').last)),
      'attendees': attendees,
    };
  }

  /// Copy with modifications
  GroupEvent copyWith({
    String? id,
    String? groupId,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    String? location,
    String? createdBy,
    String? createdByName,
    DateTime? createdAt,
    bool? isCancelled,
    Map<String, dynamic>? metadata,
    Map<String, RSVPStatus>? rsvps,
    List<String>? attendees,
  }) {
    return GroupEvent(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      title: title ?? this.title,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      createdBy: createdBy ?? this.createdBy,
      createdByName: createdByName ?? this.createdByName,
      createdAt: createdAt ?? this.createdAt,
      isCancelled: isCancelled ?? this.isCancelled,
      metadata: metadata ?? this.metadata,
      rsvps: rsvps ?? this.rsvps,
      attendees: attendees ?? this.attendees,
    );
  }
}

/// Model for event RSVP
class EventRSVP {
  final String eventId;
  final String userId;
  final String userName;
  final RSVPStatus status;
  final DateTime respondedAt;
  final String? note;

  EventRSVP({
    required this.eventId,
    required this.userId,
    required this.userName,
    required this.status,
    required this.respondedAt,
    this.note,
  });

  factory EventRSVP.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return EventRSVP(
      eventId: data['eventId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      status: RSVPStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => RSVPStatus.maybe,
      ),
      respondedAt: (data['respondedAt'] as Timestamp).toDate(),
      note: data['note'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'userId': userId,
      'userName': userName,
      'status': status.toString().split('.').last,
      'respondedAt': Timestamp.fromDate(respondedAt),
      if (note != null) 'note': note,
    };
  }
}
