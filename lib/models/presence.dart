import 'package:cloud_firestore/cloud_firestore.dart';

/// Presence participant model for collaborative editing
class PresenceParticipant {
  PresenceParticipant({
    required this.userId,
    required this.displayName,
    required this.color,
    required this.active,
    required this.lastSeen,
  });

  factory PresenceParticipant.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PresenceParticipant(
      userId: data['userId'] ?? doc.id,
      displayName: data['displayName'] ?? 'Unknown',
      color: data['color'] ?? '#6B7280', // default gray
      active: data['active'] ?? true,
      lastSeen: (data['lastSeen'] is Timestamp)
          ? (data['lastSeen'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  final String userId;
  final String displayName;
  final String color; // Hex string like #RRGGBB
  final bool active;
  final DateTime lastSeen;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'displayName': displayName,
      'color': color,
      'active': active,
      'lastSeen': Timestamp.fromDate(lastSeen),
    };
  }
}
