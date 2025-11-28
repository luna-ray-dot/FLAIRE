import 'package:cloud_firestore/cloud_firestore.dart';

/// AI-generated study schedule
class StudySchedule {
  StudySchedule({
    required this.id,
    required this.userId,
    required this.startDate,
    required this.endDate,
    required this.sessions,
    required this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StudySchedule.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StudySchedule(
      id: doc.id,
      userId: data['userId'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      sessions: (data['sessions'] as List<dynamic>)
          .map((s) => StudySession.fromMap(s))
          .toList(),
      metadata: data['metadata'] ?? {},
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  factory StudySchedule.fromAIResponse(String aiResponse, String userId) {
    // Parse AI response and create schedule
    final now = DateTime.now();
    return StudySchedule(
      id: 'schedule_${now.millisecondsSinceEpoch}',
      userId: userId,
      startDate: now,
      endDate: now.add(const Duration(days: 30)),
      sessions: _parseSessionsFromAI(aiResponse),
      metadata: {'ai_generated': true, 'ai_response': aiResponse},
      createdAt: now,
      updatedAt: now,
    );
  }

  factory StudySchedule.generateLocal(
    Map<String, dynamic> userData,
    List<String> subjects,
    int studyHours,
    DateTime startDate,
    DateTime endDate,
  ) {
    final now = DateTime.now();
    final sessions = <StudySession>[];

    // Generate basic schedule
    for (int i = 0; i < (endDate.difference(startDate).inDays); i++) {
      final date = startDate.add(Duration(days: i));
      final subject = subjects[i % subjects.length];

      sessions.add(StudySession(
        id: 'session_${date.millisecondsSinceEpoch}',
        subject: subject,
        startTime: DateTime(date.year, date.month, date.day, 9, 0),
        endTime: DateTime(date.year, date.month, date.day, 9 + studyHours, 0),
        type: 'study',
        priority: 'medium',
        estimatedDuration: studyHours * 60,
        resources: ['${subject}_materials'],
        notes: 'Generated study session for $subject',
      ));
    }

    return StudySchedule(
      id: 'local_schedule_${now.millisecondsSinceEpoch}',
      userId: userData['userId'] ?? 'local_user',
      startDate: startDate,
      endDate: endDate,
      sessions: sessions,
      metadata: {'generated_locally': true},
      createdAt: now,
      updatedAt: now,
    );
  }
  final String id;
  final String userId;
  final DateTime startDate;
  final DateTime endDate;
  final List<StudySession> sessions;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'sessions': sessions.map((s) => s.toMap()).toList(),
      'metadata': metadata,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static List<StudySession> _parseSessionsFromAI(String aiResponse) {
    // Parse AI response to extract study sessions
    // This is a simplified implementation
    final sessions = <StudySession>[];
    final lines = aiResponse.split('\n');

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.contains('Day') || line.contains('Session')) {
        // Parse session information
        final now = DateTime.now();
        sessions.add(StudySession(
          id: 'ai_session_$i',
          subject: 'General',
          startTime: now.add(Duration(hours: i * 2)),
          endTime: now.add(Duration(hours: i * 2 + 1)),
          type: 'study',
          priority: 'medium',
          estimatedDuration: 60,
          resources: ['ai_generated_materials'],
          notes: line,
        ));
      }
    }

    return sessions;
  }
}

/// Individual study session
class StudySession {
  StudySession({
    required this.id,
    required this.subject,
    required this.startTime,
    required this.endTime,
    required this.type,
    required this.priority,
    required this.estimatedDuration,
    required this.resources,
    required this.notes,
    this.completed = false,
    this.completedAt,
  });

  factory StudySession.fromMap(Map<String, dynamic> map) {
    return StudySession(
      id: map['id'] ?? '',
      subject: map['subject'] ?? '',
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: (map['endTime'] as Timestamp).toDate(),
      type: map['type'] ?? 'study',
      priority: map['priority'] ?? 'medium',
      estimatedDuration: map['estimatedDuration'] ?? 60,
      resources: List<String>.from(map['resources'] ?? []),
      notes: map['notes'] ?? '',
      completed: map['completed'] ?? false,
      completedAt: map['completedAt'] != null
          ? (map['completedAt'] as Timestamp).toDate()
          : null,
    );
  }
  final String id;
  final String subject;
  final DateTime startTime;
  final DateTime endTime;
  final String type; // 'study', 'review', 'break', 'assessment'
  final String priority; // 'high', 'medium', 'low'
  final int estimatedDuration; // in minutes
  final List<String> resources;
  final String notes;
  final bool completed;
  final DateTime? completedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'subject': subject,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'type': type,
      'priority': priority,
      'estimatedDuration': estimatedDuration,
      'resources': resources,
      'notes': notes,
      'completed': completed,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    };
  }
}

/// AI-generated learning path
class LearningPath {
  LearningPath({
    required this.id,
    required this.userId,
    required this.subject,
    required this.currentLevel,
    required this.modules,
    required this.metadata,
    required this.createdAt,
    required this.updatedAt,
  });

  factory LearningPath.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LearningPath(
      id: doc.id,
      userId: data['userId'] ?? '',
      subject: data['subject'] ?? '',
      currentLevel: data['currentLevel'] ?? 'beginner',
      modules: (data['modules'] as List<dynamic>)
          .map((m) => LearningModule.fromMap(m))
          .toList(),
      metadata: data['metadata'] ?? {},
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  factory LearningPath.fromAIResponse(
      String aiResponse, String userId, String subject) {
    final now = DateTime.now();
    return LearningPath(
      id: 'path_${now.millisecondsSinceEpoch}',
      userId: userId,
      subject: subject,
      currentLevel: 'intermediate',
      modules: _parseModulesFromAI(aiResponse),
      metadata: {'ai_generated': true, 'ai_response': aiResponse},
      createdAt: now,
      updatedAt: now,
    );
  }

  factory LearningPath.generateLocal(
    PerformanceData performanceData,
    String subject,
    String currentLevel,
  ) {
    final now = DateTime.now();
    final modules = <LearningModule>[];

    // Generate modules based on performance data
    for (int i = 0; i < performanceData.weakAreas.length; i++) {
      final area = performanceData.weakAreas[i];
      modules.add(LearningModule(
        id: 'module_$i',
        title: 'Improve $area',
        description: 'Focus on strengthening $area skills',
        estimatedDuration: 120, // 2 hours
        difficulty: 'medium',
        topics: [area],
        resources: ['${area}_practice', '${area}_theory'],
        prerequisites: i > 0 ? ['module_${i - 1}'] : [],
        completed: false,
      ));
    }

    return LearningPath(
      id: 'local_path_${now.millisecondsSinceEpoch}',
      userId: performanceData.userId,
      subject: subject,
      currentLevel: currentLevel,
      modules: modules,
      metadata: {'generated_locally': true},
      createdAt: now,
      updatedAt: now,
    );
  }
  final String id;
  final String userId;
  final String subject;
  final String currentLevel;
  final List<LearningModule> modules;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'subject': subject,
      'currentLevel': currentLevel,
      'modules': modules.map((m) => m.toMap()).toList(),
      'metadata': metadata,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create LearningPath from a Map (for local/JSON data)
  factory LearningPath.fromMap(Map<String, dynamic> data) {
    return LearningPath(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      subject: data['subject'] ?? data['title'] ?? '',
      currentLevel: data['currentLevel'] ?? data['difficulty'] ?? 'beginner',
      modules: data['modules'] != null
          ? (data['modules'] as List<dynamic>)
              .map((m) => LearningModule.fromMap(m as Map<String, dynamic>))
              .toList()
          : <LearningModule>[],
      metadata: data['metadata'] as Map<String, dynamic>? ?? {},
      createdAt: data['createdAt'] is DateTime
          ? data['createdAt']
          : DateTime.tryParse(data['createdAt']?.toString() ?? '') ??
              DateTime.now(),
      updatedAt: data['updatedAt'] is DateTime
          ? data['updatedAt']
          : DateTime.tryParse(data['updatedAt']?.toString() ?? '') ??
              DateTime.now(),
    );
  }

  /// Get title (alias for subject for backward compatibility)
  String get title => subject;

  static List<LearningModule> _parseModulesFromAI(String aiResponse) {
    final modules = <LearningModule>[];
    final lines = aiResponse.split('\n');

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.contains('Module') || line.contains('Chapter')) {
        modules.add(LearningModule(
          id: 'ai_module_$i',
          title: line,
          description: 'AI-generated module',
          estimatedDuration: 90,
          difficulty: 'medium',
          topics: ['AI Generated Topic'],
          resources: ['ai_materials'],
          prerequisites: [],
          completed: false,
        ));
      }
    }

    return modules;
  }
}

/// Learning module within a path
class LearningModule {
  LearningModule({
    required this.id,
    required this.title,
    required this.description,
    required this.estimatedDuration,
    required this.difficulty,
    required this.topics,
    required this.resources,
    required this.prerequisites,
    this.completed = false,
    this.completedAt,
  });

  factory LearningModule.fromMap(Map<String, dynamic> map) {
    return LearningModule(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      estimatedDuration: map['estimatedDuration'] ?? 60,
      difficulty: map['difficulty'] ?? 'medium',
      topics: List<String>.from(map['topics'] ?? []),
      resources: List<String>.from(map['resources'] ?? []),
      prerequisites: List<String>.from(map['prerequisites'] ?? []),
      completed: map['completed'] ?? false,
      completedAt: map['completedAt'] != null
          ? (map['completedAt'] as Timestamp).toDate()
          : null,
    );
  }
  final String id;
  final String title;
  final String description;
  final int estimatedDuration; // in minutes
  final String difficulty; // 'easy', 'medium', 'hard'
  final List<String> topics;
  final List<String> resources;
  final List<String> prerequisites;
  final bool completed;
  final DateTime? completedAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'estimatedDuration': estimatedDuration,
      'difficulty': difficulty,
      'topics': topics,
      'resources': resources,
      'prerequisites': prerequisites,
      'completed': completed,
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    };
  }
}

/// AI-generated smart notes
class SmartNotes {
  SmartNotes({
    required this.id,
    required this.subject,
    required this.noteType,
    required this.content,
    required this.keyPoints,
    required this.tags,
    required this.metadata,
    required this.createdAt,
  });

  factory SmartNotes.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SmartNotes(
      id: doc.id,
      subject: data['subject'] ?? '',
      noteType: data['noteType'] ?? 'outline',
      content: data['content'] ?? '',
      keyPoints: List<String>.from(data['keyPoints'] ?? []),
      tags: List<String>.from(data['tags'] ?? []),
      metadata: data['metadata'] ?? {},
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  factory SmartNotes.fromAIResponse(String aiResponse, String subject) {
    final now = DateTime.now();
    return SmartNotes(
      id: 'notes_${now.millisecondsSinceEpoch}',
      subject: subject,
      noteType: 'ai_generated',
      content: aiResponse,
      keyPoints: _extractKeyPoints(aiResponse),
      tags: _extractTags(aiResponse, subject),
      metadata: {'ai_generated': true},
      createdAt: now,
    );
  }

  factory SmartNotes.generateLocal(
      String content, String subject, String noteType) {
    final now = DateTime.now();
    return SmartNotes(
      id: 'local_notes_${now.millisecondsSinceEpoch}',
      subject: subject,
      noteType: noteType,
      content: content,
      keyPoints: _extractKeyPoints(content),
      tags: [subject, noteType],
      metadata: {'generated_locally': true},
      createdAt: now,
    );
  }
  final String id;
  final String subject;
  final String noteType;
  final String content;
  final List<String> keyPoints;
  final List<String> tags;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  Map<String, dynamic> toFirestore() {
    return {
      'subject': subject,
      'noteType': noteType,
      'content': content,
      'keyPoints': keyPoints,
      'tags': tags,
      'metadata': metadata,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static List<String> _extractKeyPoints(String content) {
    // Simple key point extraction
    final sentences = content.split('.');
    return sentences
        .take(5)
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  static List<String> _extractTags(String content, String subject) {
    // Simple tag extraction
    final tags = <String>[subject];
    final words = content.toLowerCase().split(' ');
    final commonWords = [
      'the',
      'and',
      'or',
      'but',
      'in',
      'on',
      'at',
      'to',
      'for',
      'of',
      'with',
      'by'
    ];

    for (final word in words) {
      if (word.length > 3 &&
          !commonWords.contains(word) &&
          !tags.contains(word)) {
        tags.add(word);
        if (tags.length >= 10) break;
      }
    }

    return tags;
  }
}

/// Learning style analysis
class LearningStyle {
  LearningStyle({
    required this.dominantStyle,
    required this.confidence,
    required this.scores,
    required this.recommendations,
  });

  factory LearningStyle.fromMap(Map<String, dynamic> map) {
    return LearningStyle(
      dominantStyle: map['dominantStyle'] ?? 'mixed',
      confidence: (map['confidence'] ?? 0.5).toDouble(),
      scores: Map<String, double>.from(map['scores'] ?? {}),
      recommendations:
          List<Map<String, dynamic>>.from(map['recommendations'] ?? []),
    );
  }
  final String
      dominantStyle; // 'visual', 'auditory', 'kinesthetic', 'reading', 'mixed'
  final double confidence; // 0.0 to 1.0
  final Map<String, double> scores;
  final List<Map<String, dynamic>> recommendations;

  Map<String, dynamic> toMap() {
    return {
      'dominantStyle': dominantStyle,
      'confidence': confidence,
      'scores': scores,
      'recommendations': recommendations,
    };
  }
}

/// Study recommendations
class StudyRecommendation {
  StudyRecommendation({
    required this.type,
    required this.title,
    required this.description,
    required this.priority,
    required this.estimatedTime,
    required this.resources,
  });

  factory StudyRecommendation.fromMap(Map<String, dynamic> map) {
    return StudyRecommendation(
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      priority: map['priority'] ?? 'medium',
      estimatedTime: map['estimatedTime'] ?? 30,
      resources: List<String>.from(map['resources'] ?? []),
    );
  }
  final String
      type; // 'focus_area', 'learning_style', 'spaced_repetition', 'practice'
  final String title;
  final String description;
  final String priority; // 'high', 'medium', 'low'
  final int estimatedTime; // in minutes
  final List<String> resources;

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'title': title,
      'description': description,
      'priority': priority,
      'estimatedTime': estimatedTime,
      'resources': resources,
    };
  }
}

/// Performance data for AI analysis
class PerformanceData {
  PerformanceData({
    required this.userId,
    required this.strengths,
    required this.weakAreas,
    required this.averageScore,
    required this.totalStudyTime,
    required this.activities,
    required this.reviewItems,
  });

  factory PerformanceData.fromFirestore(List<Map<String, dynamic>> data) {
    if (data.isEmpty) return PerformanceData.empty();

    final userId = data.first['userId'] ?? '';
    final strengths = <String>[];
    final weakAreas = <String>[];
    double totalScore = 0;
    int totalTime = 0;
    final activities = <Map<String, dynamic>>[];
    final reviewItems = <String>[];

    for (final item in data) {
      // Ensure numeric conversions are type-safe
      final scoreVal = item['score'];
      totalScore += (scoreVal is num) ? scoreVal.toDouble() : 0.0;

      final studyTimeVal = item['studyTime'];
      totalTime += (studyTimeVal is num) ? studyTimeVal.toInt() : 0;
      activities.add(item);

      if ((item['score'] ?? 0) > 80) {
        strengths.add(item['topic'] ?? 'General');
      } else if ((item['score'] ?? 0) < 60) {
        weakAreas.add(item['topic'] ?? 'General');
        reviewItems.add(item['id'] ?? '');
      }
    }

    return PerformanceData(
      userId: userId,
      strengths: strengths.toSet().toList(),
      weakAreas: weakAreas.toSet().toList(),
      averageScore:
          data.isNotEmpty ? (totalScore / data.length).toDouble() : 0.0,
      totalStudyTime: totalTime,
      activities: activities,
      reviewItems: reviewItems,
    );
  }

  factory PerformanceData.empty() {
    return PerformanceData(
      userId: '',
      strengths: [],
      weakAreas: [],
      averageScore: 0,
      totalStudyTime: 0,
      activities: [],
      reviewItems: [],
    );
  }
  final String userId;
  final List<String> strengths;
  final List<String> weakAreas;
  final double averageScore;
  final int totalStudyTime; // in hours
  final List<Map<String, dynamic>> activities;
  final List<String> reviewItems;
}
