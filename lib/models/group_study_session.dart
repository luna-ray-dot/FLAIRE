import 'package:cloud_firestore/cloud_firestore.dart';

/// Status of a group study session
enum SessionStatus {
  waiting, // Lobby phase, waiting for host to start
  active, // Session in progress
  completed, // Session finished
  cancelled, // Session cancelled by host
}

/// Individual participant's session data
class SessionParticipant {
  final String userId;
  final String userName;
  final String? userAvatar;
  final DateTime joinedAt;
  final int correctAnswers;
  final int incorrectAnswers;
  final int skippedAnswers;
  final List<String> answeredCardIds;
  final bool isReady;

  const SessionParticipant({
    required this.userId,
    required this.userName,
    this.userAvatar,
    required this.joinedAt,
    this.correctAnswers = 0,
    this.incorrectAnswers = 0,
    this.skippedAnswers = 0,
    this.answeredCardIds = const [],
    this.isReady = false,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userName': userName,
      'userAvatar': userAvatar,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'correctAnswers': correctAnswers,
      'incorrectAnswers': incorrectAnswers,
      'skippedAnswers': skippedAnswers,
      'answeredCardIds': answeredCardIds,
      'isReady': isReady,
    };
  }

  factory SessionParticipant.fromFirestore(Map<String, dynamic> data) {
    return SessionParticipant(
      userId: data['userId'] as String,
      userName: data['userName'] as String,
      userAvatar: data['userAvatar'] as String?,
      joinedAt: (data['joinedAt'] as Timestamp).toDate(),
      correctAnswers: data['correctAnswers'] as int? ?? 0,
      incorrectAnswers: data['incorrectAnswers'] as int? ?? 0,
      skippedAnswers: data['skippedAnswers'] as int? ?? 0,
      answeredCardIds: List<String>.from(data['answeredCardIds'] ?? []),
      isReady: data['isReady'] as bool? ?? false,
    );
  }

  SessionParticipant copyWith({
    String? userId,
    String? userName,
    String? userAvatar,
    DateTime? joinedAt,
    int? correctAnswers,
    int? incorrectAnswers,
    int? skippedAnswers,
    List<String>? answeredCardIds,
    bool? isReady,
  }) {
    return SessionParticipant(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
      joinedAt: joinedAt ?? this.joinedAt,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      incorrectAnswers: incorrectAnswers ?? this.incorrectAnswers,
      skippedAnswers: skippedAnswers ?? this.skippedAnswers,
      answeredCardIds: answeredCardIds ?? this.answeredCardIds,
      isReady: isReady ?? this.isReady,
    );
  }

  double get accuracy {
    final total = correctAnswers + incorrectAnswers;
    if (total == 0) return 0;
    return correctAnswers / total;
  }
}

/// Group study session model
class GroupStudySession {
  final String id;
  final String groupId;
  final String hostId;
  final String deckId;
  final String deckName;
  final String subject;
  final List<String> flashcardIds;
  final int currentCardIndex;
  final SessionStatus status;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final Map<String, SessionParticipant> participants;
  final int maxParticipants;
  final int cardTimeLimit; // seconds per card, 0 = no limit
  final bool autoAdvance; // auto-advance when all answer

  const GroupStudySession({
    required this.id,
    required this.groupId,
    required this.hostId,
    required this.deckId,
    required this.deckName,
    required this.subject,
    required this.flashcardIds,
    this.currentCardIndex = 0,
    this.status = SessionStatus.waiting,
    required this.createdAt,
    this.startedAt,
    this.completedAt,
    this.participants = const {},
    this.maxParticipants = 10,
    this.cardTimeLimit = 30,
    this.autoAdvance = true,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'groupId': groupId,
      'hostId': hostId,
      'deckId': deckId,
      'deckName': deckName,
      'subject': subject,
      'flashcardIds': flashcardIds,
      'currentCardIndex': currentCardIndex,
      'status': status.name,
      'createdAt': Timestamp.fromDate(createdAt),
      'startedAt': startedAt != null ? Timestamp.fromDate(startedAt!) : null,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'participants': participants.map(
        (key, value) => MapEntry(key, value.toFirestore()),
      ),
      'maxParticipants': maxParticipants,
      'cardTimeLimit': cardTimeLimit,
      'autoAdvance': autoAdvance,
    };
  }

  factory GroupStudySession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GroupStudySession(
      id: doc.id,
      groupId: data['groupId'] as String,
      hostId: data['hostId'] as String,
      deckId: data['deckId'] as String,
      deckName: data['deckName'] as String,
      subject: data['subject'] as String,
      flashcardIds: List<String>.from(data['flashcardIds']),
      currentCardIndex: data['currentCardIndex'] as int? ?? 0,
      status: SessionStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => SessionStatus.waiting,
      ),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      startedAt: data['startedAt'] != null
          ? (data['startedAt'] as Timestamp).toDate()
          : null,
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      participants: (data['participants'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(
              key,
              SessionParticipant.fromFirestore(value as Map<String, dynamic>),
            ),
          ) ??
          {},
      maxParticipants: data['maxParticipants'] as int? ?? 10,
      cardTimeLimit: data['cardTimeLimit'] as int? ?? 30,
      autoAdvance: data['autoAdvance'] as bool? ?? true,
    );
  }

  GroupStudySession copyWith({
    String? id,
    String? groupId,
    String? hostId,
    String? deckId,
    String? deckName,
    String? subject,
    List<String>? flashcardIds,
    int? currentCardIndex,
    SessionStatus? status,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? completedAt,
    Map<String, SessionParticipant>? participants,
    int? maxParticipants,
    int? cardTimeLimit,
    bool? autoAdvance,
  }) {
    return GroupStudySession(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      hostId: hostId ?? this.hostId,
      deckId: deckId ?? this.deckId,
      deckName: deckName ?? this.deckName,
      subject: subject ?? this.subject,
      flashcardIds: flashcardIds ?? this.flashcardIds,
      currentCardIndex: currentCardIndex ?? this.currentCardIndex,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      participants: participants ?? this.participants,
      maxParticipants: maxParticipants ?? this.maxParticipants,
      cardTimeLimit: cardTimeLimit ?? this.cardTimeLimit,
      autoAdvance: autoAdvance ?? this.autoAdvance,
    );
  }

  int get participantCount => participants.length;

  bool get isFull => participantCount >= maxParticipants;

  bool isHost(String userId) => hostId == userId;

  int get totalCards => flashcardIds.length;

  bool get isLastCard => currentCardIndex >= totalCards - 1;

  int get answeredCount {
    return participants.values
        .where((p) => p.answeredCardIds.contains(
            flashcardIds.isNotEmpty && currentCardIndex < flashcardIds.length
                ? flashcardIds[currentCardIndex]
                : ''))
        .length;
  }

  bool get allParticipantsAnswered => answeredCount >= participantCount;
}
