// DEPRECATION NOTICE
// Temporary social learning models are superseded by `lib/models/social_learning.dart`.
// Avoid using this file in new code.
import 'package:cloud_firestore/cloud_firestore.dart';

/// Virtual study room model
class VirtualStudyRoom {
  VirtualStudyRoom({
    required this.id,
    required this.name,
    required this.description,
    required this.subject,
    required this.hostId,
    required this.participants,
    required this.maxParticipants,
    required this.isPublic,
    this.password,
    required this.isActive,
    required this.startTime,
    this.endTime,
    required this.currentActivity,
    required this.sharedResources,
    required this.chatMessages,
    required this.createdAt,
    required this.updatedAt,
  });

  factory VirtualStudyRoom.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VirtualStudyRoom(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      subject: data['subject'] ?? '',
      hostId: data['hostId'] ?? '',
      participants: List<String>.from(data['participants'] ?? []),
      maxParticipants: data['maxParticipants'] ?? 10,
      isPublic: data['isPublic'] ?? true,
      password: data['password'],
      isActive: data['isActive'] ?? true,
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null
          ? (data['endTime'] as Timestamp).toDate()
          : null,
      currentActivity: data['currentActivity'] ?? 'waiting',
      sharedResources: List<String>.from(data['sharedResources'] ?? []),
      chatMessages: List<String>.from(data['chatMessages'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String name;
  final String description;
  final String subject;
  final String hostId;
  final List<String> participants;
  final int maxParticipants;
  final bool isPublic;
  final String? password;
  final bool isActive;
  final DateTime startTime;
  final DateTime? endTime;
  final String currentActivity; // 'waiting', 'studying', 'break', 'discussion'
  final List<String> sharedResources;
  final List<String> chatMessages;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'subject': subject,
      'hostId': hostId,
      'participants': participants,
      'maxParticipants': maxParticipants,
      'isPublic': isPublic,
      'password': password,
      'isActive': isActive,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'currentActivity': currentActivity,
      'sharedResources': sharedResources,
      'chatMessages': chatMessages,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

/// Chat message model
class ChatMessage {
  ChatMessage({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.message,
    this.replyToMessageId,
    required this.timestamp,
    required this.isEdited,
    required this.isDeleted,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      roomId: data['roomId'] ?? '',
      senderId: data['senderId'] ?? '',
      message: data['message'] ?? '',
      replyToMessageId: data['replyToMessageId'],
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      isEdited: data['isEdited'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
    );
  }
  final String id;
  final String roomId;
  final String senderId;
  final String message;
  final String? replyToMessageId;
  final DateTime timestamp;
  final bool isEdited;
  final bool isDeleted;

  Map<String, dynamic> toMap() {
    return {
      'roomId': roomId,
      'senderId': senderId,
      'message': message,
      'replyToMessageId': replyToMessageId,
      'timestamp': Timestamp.fromDate(timestamp),
      'isEdited': isEdited,
      'isDeleted': isDeleted,
    };
  }
}
