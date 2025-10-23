/// Offline data container
class OfflineData {
  OfflineData({
    required this.pendingChanges,
    required this.cachedData,
    required this.lastSync,
    required this.isDirty,
  });

  factory OfflineData.empty() {
    return OfflineData(
      pendingChanges: [],
      cachedData: {},
      lastSync: DateTime.now(),
      isDirty: false,
    );
  }

  factory OfflineData.fromMap(Map<String, dynamic> map) {
    return OfflineData(
      pendingChanges: (map['pendingChanges'] as List<dynamic>)
          .map((c) => PendingChange.fromMap(c))
          .toList(),
      cachedData: map['cachedData'] ?? {},
      lastSync: map['lastSync'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastSync'])
          : DateTime.now(),
      isDirty: map['isDirty'] ?? false,
    );
  }
  final List<PendingChange> pendingChanges;
  final Map<String, dynamic> cachedData;
  final DateTime lastSync;
  final bool isDirty;

  Map<String, dynamic> toMap() {
    return {
      'pendingChanges': pendingChanges.map((c) => c.toMap()).toList(),
      'cachedData': cachedData,
      'lastSync': lastSync.millisecondsSinceEpoch,
      'isDirty': isDirty,
    };
  }
}

/// Pending change for offline sync
class PendingChange {
  PendingChange({
    required this.id,
    required this.type,
    required this.data,
    required this.timestamp,
    required this.retryCount,
  });

  factory PendingChange.fromMap(Map<String, dynamic> map) {
    return PendingChange(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      data: map['data'] ?? {},
      timestamp: map['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['timestamp'])
          : DateTime.now(),
      retryCount: map['retryCount'] ?? 0,
    );
  }
  final String id;
  final String type;
  final Map<String, dynamic> data;
  final DateTime timestamp;
  final int retryCount;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'data': data,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'retryCount': retryCount,
    };
  }
}

/// Offline study session
class OfflineStudySession {
  OfflineStudySession({
    required this.id,
    required this.userId,
    this.subject = '',
    required this.startTime,
    this.endTime,
    this.duration = 0,
    this.status = 'active',
    Map<String, dynamic>? metadata,
    this.synced = false,
    // Compatibility fields for legacy service usage
    this.title,
    this.questionIds,
    Map<String, String>? userAnswers,
    this.isCompleted,
  })  : metadata = metadata ?? {},
        userAnswers = userAnswers ?? <String, String>{};

  factory OfflineStudySession.fromMap(Map<String, dynamic> map) {
    return OfflineStudySession(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      subject: map['subject'] ?? (map['title'] ?? ''),
      startTime: map['startTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['startTime'])
          : DateTime.now(),
      endTime: map['endTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['endTime'])
          : null,
      duration: map['duration'] ?? 0,
      status: map['status'] ??
          (map['isCompleted'] == true ? 'completed' : 'active'),
      metadata: map['metadata'] ?? {},
      synced: map['synced'] ?? (map['isSynced'] ?? false),
      // Compat fields
      title: map['title'],
      questionIds: (map['questionIds'] as List?)?.cast<String>(),
      userAnswers: (map['userAnswers'] as Map?)?.cast<String, String>(),
      isCompleted: map['isCompleted'] as bool?,
    );
  }

  // Backward-compatible alias
  factory OfflineStudySession.fromJson(Map<String, dynamic> json) =>
      OfflineStudySession.fromMap(json);

  final String id;
  final String userId;
  final String subject;
  final DateTime startTime;
  final DateTime? endTime;
  final int duration; // in minutes
  final String status; // 'active', 'completed', 'paused'
  final Map<String, dynamic> metadata;
  final bool synced;

  // Optional compatibility fields
  final String? title;
  final List<String>? questionIds;
  final Map<String, String> userAnswers;
  final bool? isCompleted;

  // Compatibility getters
  bool get isSynced => synced;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'subject': subject.isNotEmpty ? subject : (title ?? ''),
      'startTime': startTime.millisecondsSinceEpoch,
      'endTime': endTime?.millisecondsSinceEpoch,
      'duration': duration,
      'status': status,
      'metadata': metadata,
      'synced': synced,
      // Include compat fields when available
      if (title != null) 'title': title,
      if (questionIds != null) 'questionIds': questionIds,
      if (userAnswers.isNotEmpty) 'userAnswers': userAnswers,
      if (isCompleted != null) 'isCompleted': isCompleted,
      'isSynced': synced,
    };
  }

  // Backward-compatible alias
  Map<String, dynamic> toJson() => toMap();
}

/// Offline flashcard review
class OfflineFlashcardReview {
  OfflineFlashcardReview({
    required this.id,
    required this.userId,
    required this.flashcardId,
    required this.answer,
    required this.isCorrect,
    required this.timestamp,
    required this.timeSpent,
    required this.synced,
  });

  factory OfflineFlashcardReview.fromMap(Map<String, dynamic> map) {
    return OfflineFlashcardReview(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      flashcardId: map['flashcardId'] ?? '',
      answer: map['answer'] ?? '',
      isCorrect: map['isCorrect'] ?? false,
      timestamp: map['timestamp'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['timestamp'])
          : DateTime.now(),
      timeSpent: map['timeSpent'] ?? 0,
      synced: map['synced'] ?? false,
    );
  }
  final String id;
  final String userId;
  final String flashcardId;
  final String answer;
  final bool isCorrect;
  final DateTime timestamp;
  final int timeSpent; // in seconds
  final bool synced;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'flashcardId': flashcardId,
      'answer': answer,
      'isCorrect': isCorrect,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'timeSpent': timeSpent,
      'synced': synced,
    };
  }
}

/// Offline user progress
class OfflineUserProgress {
  OfflineUserProgress({
    required this.userId,
    required this.level,
    required this.totalXP,
    required this.studyCoins,
    required this.streak,
    required this.totalStudyTime,
    required this.subjectProgress,
    required this.lastUpdated,
    required this.synced,
  });

  factory OfflineUserProgress.fromMap(Map<String, dynamic> map) {
    return OfflineUserProgress(
      userId: map['userId'] ?? '',
      level: map['level'] ?? 1,
      totalXP: map['totalXP'] ?? 0,
      studyCoins: map['studyCoins'] ?? 100,
      streak: map['streak'] ?? 0,
      totalStudyTime: map['totalStudyTime'] ?? 0,
      subjectProgress: map['subjectProgress'] ?? {},
      lastUpdated: map['lastUpdated'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastUpdated'])
          : DateTime.now(),
      synced: map['synced'] ?? false,
    );
  }
  final String userId;
  final int level;
  final int totalXP;
  final int studyCoins;
  final int streak;
  final int totalStudyTime;
  final Map<String, dynamic> subjectProgress;
  final DateTime lastUpdated;
  final bool synced;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'level': level,
      'totalXP': totalXP,
      'studyCoins': studyCoins,
      'streak': streak,
      'totalStudyTime': totalStudyTime,
      'subjectProgress': subjectProgress,
      'lastUpdated': lastUpdated.millisecondsSinceEpoch,
      'synced': synced,
    };
  }
}

/// Offline achievement
class OfflineAchievement {
  OfflineAchievement({
    required this.id,
    required this.userId,
    required this.achievementId,
    required this.name,
    required this.description,
    required this.unlockedAt,
    required this.xpReward,
    required this.coinReward,
    required this.synced,
  });

  factory OfflineAchievement.fromMap(Map<String, dynamic> map) {
    return OfflineAchievement(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      achievementId: map['achievementId'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      unlockedAt: map['unlockedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['unlockedAt'])
          : DateTime.now(),
      xpReward: map['xpReward'] ?? 0,
      coinReward: map['coinReward'] ?? 0,
      synced: map['synced'] ?? false,
    );
  }
  final String id;
  final String userId;
  final String achievementId;
  final String name;
  final String description;
  final DateTime unlockedAt;
  final int xpReward;
  final int coinReward;
  final bool synced;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'achievementId': achievementId,
      'name': name,
      'description': description,
      'unlockedAt': unlockedAt.millisecondsSinceEpoch,
      'xpReward': xpReward,
      'coinReward': coinReward,
      'synced': synced,
    };
  }
}

/// Offline study material
class OfflineStudyMaterial {
  OfflineStudyMaterial({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.subject,
    required this.type,
    required this.createdAt,
    required this.updatedAt,
    required this.synced,
  });

  factory OfflineStudyMaterial.fromMap(Map<String, dynamic> map) {
    return OfflineStudyMaterial(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      subject: map['subject'] ?? '',
      type: map['type'] ?? 'text',
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'])
          : DateTime.now(),
      synced: map['synced'] ?? false,
    );
  }
  final String id;
  final String userId;
  final String title;
  final String content;
  final String subject;
  final String type; // 'text', 'pdf', 'image'
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool synced;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'content': content,
      'subject': subject,
      'type': type,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'synced': synced,
    };
  }
}

/// Offline document (for downloads)
class OfflineDocument {
  OfflineDocument({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.downloadedAt,
    this.isSynced = false,
  });

  factory OfflineDocument.fromMap(Map<String, dynamic> map) {
    return OfflineDocument(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      downloadedAt: map['downloadedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['downloadedAt'])
          : DateTime.now(),
      isSynced: map['isSynced'] ?? (map['synced'] ?? false),
    );
  }

  // Backward-compatible alias
  factory OfflineDocument.fromJson(Map<String, dynamic> json) =>
      OfflineDocument.fromMap(json);

  final String id;
  final String userId;
  final String title;
  final String content;
  final DateTime downloadedAt;
  final bool isSynced;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'content': content,
      'downloadedAt': downloadedAt.millisecondsSinceEpoch,
      'isSynced': isSynced,
      'synced': isSynced,
    };
  }

  // Backward-compatible alias
  Map<String, dynamic> toJson() => toMap();
}

/// Offline flashcard
class OfflineFlashcard {
  OfflineFlashcard({
    required this.id,
    required this.userId,
    required this.question,
    required this.answer,
    required this.subject,
    required this.difficulty,
    required this.createdAt,
    required this.updatedAt,
    required this.synced,
  });

  factory OfflineFlashcard.fromMap(Map<String, dynamic> map) {
    return OfflineFlashcard(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      question: map['question'] ?? '',
      answer: map['answer'] ?? '',
      subject: map['subject'] ?? '',
      difficulty: map['difficulty'] ?? 'medium',
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'])
          : DateTime.now(),
      synced: map['synced'] ?? false,
    );
  }
  final String id;
  final String userId;
  final String question;
  final String answer;
  final String subject;
  final String difficulty; // 'easy', 'medium', 'hard'
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool synced;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'question': question,
      'answer': answer,
      'subject': subject,
      'difficulty': difficulty,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'synced': synced,
    };
  }
}
