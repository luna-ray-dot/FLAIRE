import 'package:cloud_firestore/cloud_firestore.dart';

enum VoiceNoteType {
  studyNote,
  reminder,
  lecture,
  practice,
  summary,
}

class VoiceNote {

  VoiceNote({
    required this.id,
    required this.userId,
    required this.subjectId,
    required this.title,
    this.description,
    required this.type,
    required this.audioUrl,
    this.transcript,
    required this.duration,
    required this.fileSizeBytes,
    required this.createdAt,
    this.lastPlayedAt,
    this.playCount = 0,
    this.tags = const [],
    this.isPublic = false,
    this.sharedWith,
    this.playbackSpeed = 1.0,
    this.isBookmarked = false,
  });

  factory VoiceNote.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VoiceNote(
      id: doc.id,
      userId: data['userId'] ?? '',
      subjectId: data['subjectId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'],
      type: VoiceNoteType.values.firstWhere(
        (e) => e.toString().split('.').last == data['type'],
        orElse: () => VoiceNoteType.studyNote,
      ),
      audioUrl: data['audioUrl'] ?? '',
      transcript: data['transcript'],
      duration: Duration(seconds: data['duration'] ?? 0),
      fileSizeBytes: data['fileSizeBytes'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      lastPlayedAt: data['lastPlayedAt'] != null ? (data['lastPlayedAt'] as Timestamp).toDate() : null,
      playCount: data['playCount'] ?? 0,
      tags: List<String>.from(data['tags'] ?? []),
      isPublic: data['isPublic'] ?? false,
      sharedWith: data['sharedWith'],
      playbackSpeed: (data['playbackSpeed'] ?? 1.0).toDouble(),
      isBookmarked: data['isBookmarked'] ?? false,
    );
  }
  final String id;
  final String userId;
  final String subjectId;
  final String title;
  final String? description;
  final VoiceNoteType type;
  final String audioUrl;
  final String? transcript;
  final Duration duration;
  final int fileSizeBytes;
  final DateTime createdAt;
  final DateTime? lastPlayedAt;
  final int playCount;
  final List<String> tags;
  final bool isPublic;
  final String? sharedWith;
  final double? playbackSpeed;
  final bool isBookmarked;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subjectId': subjectId,
      'title': title,
      'description': description,
      'type': type.toString().split('.').last,
      'audioUrl': audioUrl,
      'transcript': transcript,
      'duration': duration.inSeconds,
      'fileSizeBytes': fileSizeBytes,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastPlayedAt': lastPlayedAt != null ? Timestamp.fromDate(lastPlayedAt!) : null,
      'playCount': playCount,
      'tags': tags,
      'isPublic': isPublic,
      'sharedWith': sharedWith,
      'playbackSpeed': playbackSpeed,
      'isBookmarked': isBookmarked,
    };
  }

  VoiceNote copyWith({
    String? id,
    String? userId,
    String? subjectId,
    String? title,
    String? description,
    VoiceNoteType? type,
    String? audioUrl,
    String? transcript,
    Duration? duration,
    int? fileSizeBytes,
    DateTime? createdAt,
    DateTime? lastPlayedAt,
    int? playCount,
    List<String>? tags,
    bool? isPublic,
    String? sharedWith,
    double? playbackSpeed,
    bool? isBookmarked,
  }) {
    return VoiceNote(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      subjectId: subjectId ?? this.subjectId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      audioUrl: audioUrl ?? this.audioUrl,
      transcript: transcript ?? this.transcript,
      duration: duration ?? this.duration,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      createdAt: createdAt ?? this.createdAt,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      playCount: playCount ?? this.playCount,
      tags: tags ?? this.tags,
      isPublic: isPublic ?? this.isPublic,
      sharedWith: sharedWith ?? this.sharedWith,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }
}
