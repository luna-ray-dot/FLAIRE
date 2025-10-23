import 'package:cloud_firestore/cloud_firestore.dart';

enum StudyRoomType { public, private }

enum StudyRoomStatus { inactive, active, ended }

class StudyRoom {
  StudyRoom({
    required this.id,
    required this.hostId,
    required this.hostName,
    this.hostProfilePhotoUrl,
    required this.title,
    this.description,
    required this.subjectId,
    required this.subjectName,
    required this.type,
    required this.status,
    required this.maxParticipants,
    required this.durationMinutes,
    required this.roomCode,
    this.participantIds = const [],
    this.participantNames = const [],
    this.tags = const [],
    this.settings = const {},
    required this.createdAt,
  });

  factory StudyRoom.fromFirestore(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? <String, dynamic>{};
    return StudyRoom(
      id: doc.id,
      hostId: data['hostId'] ?? '',
      hostName: data['hostName'] ?? '',
      hostProfilePhotoUrl: data['hostProfilePhotoUrl'] as String?,
      title: data['title'] ?? data['name'] ?? '',
      description: data['description'] as String?,
      subjectId: data['subjectId'] ?? '',
      subjectName: data['subjectName'] ?? '',
      type: StudyRoomType.values.firstWhere(
        (e) =>
            e.toString().split('.').last ==
            (data['type'] ?? (data['isPublic'] == true ? 'public' : 'private')),
        orElse: () => StudyRoomType.public,
      ),
      status: StudyRoomStatus.values.firstWhere(
        (e) => e.toString().split('.').last == (data['status'] ?? 'inactive'),
        orElse: () => StudyRoomStatus.inactive,
      ),
      maxParticipants: (data['maxParticipants'] ?? 0) as int,
      durationMinutes: (data['durationMinutes'] ?? 0) as int,
      roomCode: data['roomCode'] ?? '',
      participantIds: List<String>.from(
          data['participantIds'] ?? data['participants'] ?? const <String>[]),
      participantNames:
          List<String>.from(data['participantNames'] ?? const <String>[]),
      tags: List<String>.from(data['tags'] ?? const <String>[]),
      settings: Map<String, dynamic>.from(
          data['settings'] ?? const <String, dynamic>{}),
      createdAt: (data['createdAt'] is Timestamp)
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.tryParse(data['createdAt']?.toString() ?? '') ??
              DateTime.now(),
    );
  }

  final String id;
  final String hostId;
  final String hostName;
  final String? hostProfilePhotoUrl;
  final String title;
  final String? description;
  final String subjectId;
  final String subjectName;
  final StudyRoomType type;
  final StudyRoomStatus status;
  final int maxParticipants;
  final int durationMinutes;
  final String roomCode;
  final List<String> participantIds;
  final List<String> participantNames;
  final List<String> tags;
  final Map<String, dynamic> settings;
  final DateTime createdAt;

  Map<String, dynamic> toFirestore() {
    return {
      'hostId': hostId,
      'hostName': hostName,
      'hostProfilePhotoUrl': hostProfilePhotoUrl,
      'title': title,
      'description': description,
      'subjectId': subjectId,
      'subjectName': subjectName,
      'type': type.toString().split('.').last,
      'status': status.toString().split('.').last,
      'maxParticipants': maxParticipants,
      'durationMinutes': durationMinutes,
      'roomCode': roomCode,
      'participantIds': participantIds,
      'participantNames': participantNames,
      'tags': tags,
      'settings': settings,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
