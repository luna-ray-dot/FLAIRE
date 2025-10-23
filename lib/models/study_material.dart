import 'package:cloud_firestore/cloud_firestore.dart';

// Study Material Model
class StudyMaterial {

  const StudyMaterial({
    required this.id,
    required this.userId,
    required this.name,
    required this.fileName,
    required this.fileUrl,
    required this.fileType,
    required this.fileSize,
    required this.pageCount,
    required this.subject,
    this.chapter,
    this.topic,
    this.description,
    required this.isCovered,
    this.coveredAt,
    this.studyNotes,
    required this.uploadedAt,
    required this.updatedAt,
    this.metadata,
    required this.stats,
  });

  factory StudyMaterial.fromMap(Map<String, dynamic> map) {
    return StudyMaterial(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      name: map['name'] ?? '',
      fileName: map['fileName'] ?? '',
      fileUrl: map['fileUrl'] ?? '',
      fileType: map['fileType'] ?? '',
      fileSize: map['fileSize'] ?? 0,
      pageCount: map['pageCount'] ?? 0,
      subject: map['subject'] ?? '',
      chapter: map['chapter'],
      topic: map['topic'],
      description: map['description'],
      isCovered: map['isCovered'] ?? false,
      coveredAt: (map['coveredAt'] as Timestamp?)?.toDate(),
      studyNotes: map['studyNotes'],
      uploadedAt: (map['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: map['metadata'],
      stats: StudyMaterialStats.fromMap(map['stats'] ?? {}),
    );
  }
  final String id;
  final String userId;
  final String name;
  final String fileName;
  final String fileUrl;
  final String fileType;
  final int fileSize;
  final int pageCount;
  final String subject;
  final String? chapter;
  final String? topic;
  final String? description;
  final bool isCovered;
  final DateTime? coveredAt;
  final String? studyNotes;
  final DateTime uploadedAt;
  final DateTime updatedAt;
  final Map<String, dynamic>? metadata;
  final StudyMaterialStats stats;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'fileName': fileName,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'fileSize': fileSize,
      'pageCount': pageCount,
      'subject': subject,
      'chapter': chapter,
      'topic': topic,
      'description': description,
      'isCovered': isCovered,
      'coveredAt': coveredAt != null ? Timestamp.fromDate(coveredAt!) : null,
      'studyNotes': studyNotes,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'metadata': metadata,
      'stats': stats.toMap(),
    };
  }

  StudyMaterial copyWith({
    String? id,
    String? userId,
    String? name,
    String? fileName,
    String? fileUrl,
    String? fileType,
    int? fileSize,
    int? pageCount,
    String? subject,
    String? chapter,
    String? topic,
    String? description,
    bool? isCovered,
    DateTime? coveredAt,
    String? studyNotes,
    DateTime? uploadedAt,
    DateTime? updatedAt,
    Map<String, dynamic>? metadata,
    StudyMaterialStats? stats,
  }) {
    return StudyMaterial(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      fileName: fileName ?? this.fileName,
      fileUrl: fileUrl ?? this.fileUrl,
      fileType: fileType ?? this.fileType,
      fileSize: fileSize ?? this.fileSize,
      pageCount: pageCount ?? this.pageCount,
      subject: subject ?? this.subject,
      chapter: chapter ?? this.chapter,
      topic: topic ?? this.topic,
      description: description ?? this.description,
      isCovered: isCovered ?? this.isCovered,
      coveredAt: coveredAt ?? this.coveredAt,
      studyNotes: studyNotes ?? this.studyNotes,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      metadata: metadata ?? this.metadata,
      stats: stats ?? this.stats,
    );
  }

  // Getters
  String get fileSizeDisplay {
    if (fileSize < 1024) return '${fileSize}B';
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).toStringAsFixed(1)}KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  String get displayName => name.isNotEmpty ? name : fileName;
  
  bool get canUseInBattle => isCovered && stats.totalQuestions > 0;
  
  String get coverageStatus {
    if (!isCovered) return 'Not studied';
    if (stats.totalQuestions == 0) return 'Generating questions...';
    return 'Ready for battles';
  }

  String get lastUsedDisplay {
    if (stats.lastUsedAt == null) return 'Never used';
    final now = DateTime.now();
    final difference = now.difference(stats.lastUsedAt!);
    
    if (difference.inDays < 1) return 'Today';
    if (difference.inDays < 7) return '${difference.inDays} days ago';
    if (difference.inDays < 30) return '${(difference.inDays / 7).floor()} weeks ago';
    return '${(difference.inDays / 30).floor()} months ago';
  }
}

// Study Material Stats Model
class StudyMaterialStats {

  const StudyMaterialStats({
    required this.totalQuestions,
    required this.usedQuestions,
    required this.availableQuestions,
    required this.timesUsed,
    required this.reviewCount,
    this.lastUsedAt,
    this.lastReviewedAt,
    required this.averageScore,
    required this.difficultyBreakdown,
    this.analytics,
  });

  factory StudyMaterialStats.fromMap(Map<String, dynamic> map) {
    return StudyMaterialStats(
      totalQuestions: map['totalQuestions'] ?? 0,
      usedQuestions: map['usedQuestions'] ?? 0,
      availableQuestions: map['availableQuestions'] ?? 0,
      timesUsed: map['timesUsed'] ?? 0,
      reviewCount: map['reviewCount'] ?? 0,
      lastUsedAt: (map['lastUsedAt'] as Timestamp?)?.toDate(),
      lastReviewedAt: (map['lastReviewedAt'] as Timestamp?)?.toDate(),
      averageScore: (map['averageScore'] ?? 0.0).toDouble(),
      difficultyBreakdown: Map<String, int>.from(map['difficultyBreakdown'] ?? {}),
      analytics: map['analytics'],
    );
  }
  final int totalQuestions;
  final int usedQuestions;
  final int availableQuestions;
  final int timesUsed;
  final int reviewCount;
  final DateTime? lastUsedAt;
  final DateTime? lastReviewedAt;
  final double averageScore;
  final Map<String, int> difficultyBreakdown;
  final Map<String, dynamic>? analytics;

  Map<String, dynamic> toMap() {
    return {
      'totalQuestions': totalQuestions,
      'usedQuestions': usedQuestions,
      'availableQuestions': availableQuestions,
      'timesUsed': timesUsed,
      'reviewCount': reviewCount,
      'lastUsedAt': lastUsedAt != null ? Timestamp.fromDate(lastUsedAt!) : null,
      'lastReviewedAt': lastReviewedAt != null ? Timestamp.fromDate(lastReviewedAt!) : null,
      'averageScore': averageScore,
      'difficultyBreakdown': difficultyBreakdown,
      'analytics': analytics,
    };
  }

  StudyMaterialStats copyWith({
    int? totalQuestions,
    int? usedQuestions,
    int? availableQuestions,
    int? timesUsed,
    int? reviewCount,
    DateTime? lastUsedAt,
    DateTime? lastReviewedAt,
    double? averageScore,
    Map<String, int>? difficultyBreakdown,
    Map<String, dynamic>? analytics,
  }) {
    return StudyMaterialStats(
      totalQuestions: totalQuestions ?? this.totalQuestions,
      usedQuestions: usedQuestions ?? this.usedQuestions,
      availableQuestions: availableQuestions ?? this.availableQuestions,
      timesUsed: timesUsed ?? this.timesUsed,
      reviewCount: reviewCount ?? this.reviewCount,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      averageScore: averageScore ?? this.averageScore,
      difficultyBreakdown: difficultyBreakdown ?? this.difficultyBreakdown,
      analytics: analytics ?? this.analytics,
    );
  }

  // Getters
  double get usagePercentage => totalQuestions > 0 ? (usedQuestions / totalQuestions) * 100 : 0.0;
  bool get hasUnusedQuestions => availableQuestions > 0;
  bool get isExhausted => availableQuestions == 0 && totalQuestions > 0;
  
  String get usageStatus {
    if (totalQuestions == 0) return 'No questions generated';
    if (availableQuestions == 0) return 'All questions used';
    if (usagePercentage < 25) return 'Mostly unused';
    if (usagePercentage < 50) return 'Partially used';
    if (usagePercentage < 75) return 'Well used';
    return 'Heavily used';
  }
}

// Question Pool Model
class QuestionPool {

  const QuestionPool({
    required this.id,
    required this.materialId,
    required this.question,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.difficulty,
    required this.subject,
    required this.timeLimit,
    required this.points,
    this.hint,
    required this.timesUsed,
    this.lastUsedAt,
    required this.usedInBattles,
    required this.createdAt,
    this.metadata,
  });

  factory QuestionPool.fromMap(Map<String, dynamic> map) {
    return QuestionPool(
      id: map['id'] ?? '',
      materialId: map['materialId'] ?? '',
      question: map['question'] ?? '',
      options: List<String>.from(map['options'] ?? []),
      correctAnswer: map['correctAnswer'] ?? '',
      explanation: map['explanation'] ?? '',
      difficulty: map['difficulty'] ?? 'medium',
      subject: map['subject'] ?? '',
      timeLimit: map['timeLimit'] ?? 30,
      points: map['points'] ?? 10,
      hint: map['hint'],
      timesUsed: map['timesUsed'] ?? 0,
      lastUsedAt: (map['lastUsedAt'] as Timestamp?)?.toDate(),
      usedInBattles: List<String>.from(map['usedInBattles'] ?? []),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: map['metadata'],
    );
  }
  final String id;
  final String materialId;
  final String question;
  final List<String> options;
  final String correctAnswer;
  final String explanation;
  final String difficulty;
  final String subject;
  final int timeLimit;
  final int points;
  final String? hint;
  final int timesUsed;
  final DateTime? lastUsedAt;
  final List<String> usedInBattles;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'materialId': materialId,
      'question': question,
      'options': options,
      'correctAnswer': correctAnswer,
      'explanation': explanation,
      'difficulty': difficulty,
      'subject': subject,
      'timeLimit': timeLimit,
      'points': points,
      'hint': hint,
      'timesUsed': timesUsed,
      'lastUsedAt': lastUsedAt != null ? Timestamp.fromDate(lastUsedAt!) : null,
      'usedInBattles': usedInBattles,
      'createdAt': Timestamp.fromDate(createdAt),
      'metadata': metadata,
    };
  }

  QuestionPool copyWith({
    String? id,
    String? materialId,
    String? question,
    List<String>? options,
    String? correctAnswer,
    String? explanation,
    String? difficulty,
    String? subject,
    int? timeLimit,
    int? points,
    String? hint,
    int? timesUsed,
    DateTime? lastUsedAt,
    List<String>? usedInBattles,
    DateTime? createdAt,
    Map<String, dynamic>? metadata,
  }) {
    return QuestionPool(
      id: id ?? this.id,
      materialId: materialId ?? this.materialId,
      question: question ?? this.question,
      options: options ?? this.options,
      correctAnswer: correctAnswer ?? this.correctAnswer,
      explanation: explanation ?? this.explanation,
      difficulty: difficulty ?? this.difficulty,
      subject: subject ?? this.subject,
      timeLimit: timeLimit ?? this.timeLimit,
      points: points ?? this.points,
      hint: hint ?? this.hint,
      timesUsed: timesUsed ?? this.timesUsed,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      usedInBattles: usedInBattles ?? this.usedInBattles,
      createdAt: createdAt ?? this.createdAt,
      metadata: metadata ?? this.metadata,
    );
  }

  // Getters
  bool get isUnused => timesUsed == 0;
  bool get isRecentlyUsed {
    if (lastUsedAt == null) return false;
    return DateTime.now().difference(lastUsedAt!).inDays < 7;
  }
  
  String get usageStatus {
    if (timesUsed == 0) return 'Unused';
    if (timesUsed == 1) return 'Used once';
    if (timesUsed < 5) return 'Used $timesUsed times';
    return 'Heavily used ($timesUsed times)';
  }
}

// Study Session Model
class StudySession {

  const StudySession({
    required this.id,
    required this.userId,
    required this.materialId,
    required this.startedAt,
    this.endedAt,
    required this.questionsAnswered,
    required this.correctAnswers,
    required this.score,
    required this.duration,
    required this.type,
    this.analytics,
  });

  factory StudySession.fromMap(Map<String, dynamic> map) {
    return StudySession(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      materialId: map['materialId'] ?? '',
      startedAt: (map['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endedAt: (map['endedAt'] as Timestamp?)?.toDate(),
      questionsAnswered: map['questionsAnswered'] ?? 0,
      correctAnswers: map['correctAnswers'] ?? 0,
      score: (map['score'] ?? 0.0).toDouble(),
      duration: Duration(seconds: map['duration'] ?? 0),
      type: StudySessionType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => StudySessionType.practice,
      ),
      analytics: map['analytics'],
    );
  }
  final String id;
  final String userId;
  final String materialId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int questionsAnswered;
  final int correctAnswers;
  final double score;
  final Duration duration;
  final StudySessionType type;
  final Map<String, dynamic>? analytics;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'materialId': materialId,
      'startedAt': Timestamp.fromDate(startedAt),
      'endedAt': endedAt != null ? Timestamp.fromDate(endedAt!) : null,
      'questionsAnswered': questionsAnswered,
      'correctAnswers': correctAnswers,
      'score': score,
      'duration': duration.inSeconds,
      'type': type.name,
      'analytics': analytics,
    };
  }

  StudySession copyWith({
    String? id,
    String? userId,
    String? materialId,
    DateTime? startedAt,
    DateTime? endedAt,
    int? questionsAnswered,
    int? correctAnswers,
    double? score,
    Duration? duration,
    StudySessionType? type,
    Map<String, dynamic>? analytics,
  }) {
    return StudySession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      materialId: materialId ?? this.materialId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      questionsAnswered: questionsAnswered ?? this.questionsAnswered,
      correctAnswers: correctAnswers ?? this.correctAnswers,
      score: score ?? this.score,
      duration: duration ?? this.duration,
      type: type ?? this.type,
      analytics: analytics ?? this.analytics,
    );
  }

  // Getters
  double get accuracy => questionsAnswered > 0 ? correctAnswers / questionsAnswered : 0.0;
  bool get isCompleted => endedAt != null;
  String get durationDisplay {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '${minutes}m ${seconds}s';
  }
}

enum StudySessionType { practice, review, battle, quiz }
