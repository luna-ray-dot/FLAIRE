import 'package:cloud_firestore/cloud_firestore.dart';

enum FriendStatus {
  pending,
  accepted,
  blocked,
}

class Friend {

  Friend({
    required this.id,
    required this.userId,
    required this.friendId,
    required this.friendDisplayName,
    this.friendProfilePhotoUrl,
    required this.status,
    required this.createdAt,
    this.acceptedAt,
    this.lastInteractionAt,
    this.studySessionsTogether = 0,
    this.battlesTogether = 0,
    this.compatibilityScore = 0.0,
  });

  factory Friend.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Friend(
      id: doc.id,
      userId: data['userId'] ?? '',
      friendId: data['friendId'] ?? '',
      friendDisplayName: data['friendDisplayName'] ?? '',
      friendProfilePhotoUrl: data['friendProfilePhotoUrl'],
      status: FriendStatus.values.firstWhere(
        (e) => e.toString().split('.').last == data['status'],
        orElse: () => FriendStatus.pending,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      acceptedAt: data['acceptedAt'] != null ? (data['acceptedAt'] as Timestamp).toDate() : null,
      lastInteractionAt: data['lastInteractionAt'] != null ? (data['lastInteractionAt'] as Timestamp).toDate() : null,
      studySessionsTogether: data['studySessionsTogether'] ?? 0,
      battlesTogether: data['battlesTogether'] ?? 0,
      compatibilityScore: (data['compatibilityScore'] ?? 0.0).toDouble(),
    );
  }
  final String id;
  final String userId;
  final String friendId;
  final String friendDisplayName;
  final String? friendProfilePhotoUrl;
  final FriendStatus status;
  final DateTime createdAt;
  final DateTime? acceptedAt;
  final DateTime? lastInteractionAt;
  final int studySessionsTogether;
  final int battlesTogether;
  final double compatibilityScore;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'friendId': friendId,
      'friendDisplayName': friendDisplayName,
      'friendProfilePhotoUrl': friendProfilePhotoUrl,
      'status': status.toString().split('.').last,
      'createdAt': Timestamp.fromDate(createdAt),
      'acceptedAt': acceptedAt != null ? Timestamp.fromDate(acceptedAt!) : null,
      'lastInteractionAt': lastInteractionAt != null ? Timestamp.fromDate(lastInteractionAt!) : null,
      'studySessionsTogether': studySessionsTogether,
      'battlesTogether': battlesTogether,
      'compatibilityScore': compatibilityScore,
    };
  }

  Friend copyWith({
    String? id,
    String? userId,
    String? friendId,
    String? friendDisplayName,
    String? friendProfilePhotoUrl,
    FriendStatus? status,
    DateTime? createdAt,
    DateTime? acceptedAt,
    DateTime? lastInteractionAt,
    int? studySessionsTogether,
    int? battlesTogether,
    double? compatibilityScore,
  }) {
    return Friend(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      friendId: friendId ?? this.friendId,
      friendDisplayName: friendDisplayName ?? this.friendDisplayName,
      friendProfilePhotoUrl: friendProfilePhotoUrl ?? this.friendProfilePhotoUrl,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      lastInteractionAt: lastInteractionAt ?? this.lastInteractionAt,
      studySessionsTogether: studySessionsTogether ?? this.studySessionsTogether,
      battlesTogether: battlesTogether ?? this.battlesTogether,
      compatibilityScore: compatibilityScore ?? this.compatibilityScore,
    );
  }
}
