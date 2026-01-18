import 'package:cloud_firestore/cloud_firestore.dart';

/// Course model for storing course structure and metadata
class Course {
  Course({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.estimatedHours,
    required this.difficulty,
    required this.chapters,
    required this.learningObjectives,
    required this.prerequisites,
    this.sourceFile,
    required this.createdAt,
    required this.updatedAt,
  }); // Use learning objectives as sequence

  /// Create from Firestore document
  factory Course.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    // DEBUG: Log what we're receiving from Firestore
    print('🔍 DEBUG: Loading course ${doc.id}');
    print('   📖 Title: ${data['title']}');
    print('   📊 Raw chapters data type: ${data['chapters']?.runtimeType}');
    print('   📊 Raw chapters data: ${data['chapters']}');

    final chaptersData = data['chapters'] as List<dynamic>?;
    print('   📈 Chapters list length: ${chaptersData?.length ?? 0}');

    final parsedChapters = chaptersData
            ?.map((c) {
              print(
                  '   🔄 Processing chapter: ${c is Map ? c['title'] : 'INVALID TYPE: ${c.runtimeType}'}');
              try {
                return Chapter.fromMap(c as Map<String, dynamic>);
              } catch (e) {
                print('   ❌ ERROR parsing chapter: $e');
                return null;
              }
            })
            .whereType<Chapter>()
            .toList() ??
        [];

    print('   ✅ Final parsed chapters count: ${parsedChapters.length}');

    return Course(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      estimatedHours: data['estimatedHours'] ?? 0,
      difficulty: data['difficulty'] ?? 'beginner',
      chapters: parsedChapters,
      learningObjectives: List<String>.from(data['learningObjectives'] ?? []),
      prerequisites: List<String>.from(data['prerequisites'] ?? []),
      sourceFile: data['sourceFile'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }

  /// Create from Map
  factory Course.fromMap(Map<String, dynamic> data) {
    print('🔍 DEBUG: Course.fromMap called for course ${data['id']}');
    print('   📖 Title: ${data['title']}');
    print('   📊 Raw chapters data type: ${data['chapters']?.runtimeType}');
    print('   📊 Raw chapters: ${data['chapters']}');

    final chaptersData = data['chapters'] as List<dynamic>?;
    print('   📈 Chapters list length: ${chaptersData?.length ?? 0}');

    final parsedChapters = (data['chapters'] as List<dynamic>?)
            ?.map((c) {
              print(
                  '   🔄 Processing chapter from fromMap: ${c is Map ? c['title'] : 'INVALID TYPE'}');
              try {
                return Chapter.fromMap(c as Map<String, dynamic>);
              } catch (e) {
                print('   ❌ ERROR parsing chapter in fromMap: $e');
                return null;
              }
            })
            .where((c) => c != null)
            .cast<Chapter>()
            .toList() ??
        [];

    print('   ✅ Final parsed chapters in fromMap: ${parsedChapters.length}');

    return Course(
      id: data['id'] ?? '',
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      estimatedHours: data['estimatedHours'] ?? 0,
      difficulty: data['difficulty'] ?? 'beginner',
      chapters: parsedChapters,
      learningObjectives: List<String>.from(data['learningObjectives'] ?? []),
      prerequisites: List<String>.from(data['prerequisites'] ?? []),
      sourceFile: data['sourceFile'],
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is String
              ? DateTime.parse(data['createdAt'])
              : DateTime.now(),
      updatedAt: data['updatedAt'] is Timestamp
          ? (data['updatedAt'] as Timestamp).toDate()
          : data['updatedAt'] is String
              ? DateTime.parse(data['updatedAt'])
              : DateTime.now(),
    );
  }
  final String id;
  final String userId;
  final String title;
  final String description;
  final int estimatedHours;
  final String difficulty;
  final List<Chapter> chapters;
  final List<String> learningObjectives;
  final List<String> prerequisites;
  final String? sourceFile;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Getters for UI compatibility
  String get subjectName => title;
  int get estimatedStudyHours => estimatedHours;
  double get progress =>
      0.0; // Default progress, should be calculated from user's progress
  double get overallProgress => 0.0; // Default overall progress
  int get currentChapter => 0; // Default current chapter
  String get currentChapterTitle =>
      chapters.isNotEmpty ? chapters[0].title : 'No chapters';
  int get currentUnit => 0; // Default current unit
  String get currentUnitTitle => 'No unit'; // Default unit title
  String get currentTopic => 'No topic'; // Default topic
  DateTime? get lastStudiedDate => null; // Default last studied date
  int get topicsCompleted => 0; // Default topics completed

  // Additional getters for course detail screen
  List<String> get sourceDocuments => []; // Default empty list
  int get totalPages => chapters.fold<int>(
      0,
      (total, chapter) =>
          total +
          chapter.units.fold<int>(
              0,
              (unitTotal, unit) =>
                  unitTotal +
                  unit.topics.fold<int>(
                      0,
                      (topicTotal, topic) =>
                          topicTotal +
                          topic
                              .estimatedMinutes))); // Use estimated minutes as pages
  List<String> get learningSequence => learningObjectives;

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'estimatedHours': estimatedHours,
      'difficulty': difficulty,
      'chapters': chapters.map((c) => c.toMap()).toList(),
      'learningObjectives': learningObjectives,
      'prerequisites': prerequisites,
      'sourceFile': sourceFile,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with updated fields
  Course copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    int? estimatedHours,
    String? difficulty,
    List<Chapter>? chapters,
    List<String>? learningObjectives,
    List<String>? prerequisites,
    String? sourceFile,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Course(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      estimatedHours: estimatedHours ?? this.estimatedHours,
      difficulty: difficulty ?? this.difficulty,
      chapters: chapters ?? this.chapters,
      learningObjectives: learningObjectives ?? this.learningObjectives,
      prerequisites: prerequisites ?? this.prerequisites,
      sourceFile: sourceFile ?? this.sourceFile,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Get total topics count
  int get totalTopics {
    return chapters.fold<int>(
        0,
        (total, chapter) =>
            total +
            chapter.units
                .fold<int>(0, (unitSum, unit) => unitSum + unit.topics.length));
  }

  /// Get total estimated minutes
  int get totalEstimatedMinutes {
    return chapters.fold<int>(
        0,
        (total, chapter) =>
            total +
            chapter.units.fold<int>(
                0,
                (unitSum, unit) =>
                    unitSum +
                    unit.topics.fold<int>(
                        0,
                        (topicSum, topic) =>
                            topicSum + topic.estimatedMinutes)));
  }

  @override
  String toString() {
    return 'Course(id: $id, title: $title, difficulty: $difficulty, chapters: ${chapters.length})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Course &&
        other.id == id &&
        other.userId == userId &&
        other.title == title;
  }

  @override
  int get hashCode {
    return id.hashCode ^ userId.hashCode ^ title.hashCode;
  }
}

/// Chapter model
class Chapter {
  Chapter({
    required this.title,
    required this.description,
    required this.estimatedHours,
    required this.units,
  }); // Convert hours to pages (10 pages per hour)

  /// Create from map
  factory Chapter.fromMap(Map<String, dynamic> map) {
    return Chapter(
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      estimatedHours: map['estimatedHours'] ?? 0,
      units: (map['units'] as List<dynamic>?)
              ?.map((u) => Unit.fromMap(u as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
  final String title;
  final String description;
  final int estimatedHours;
  final List<Unit> units;

  // Getters for UI compatibility
  int get chapterNumber => 1; // Default chapter number
  String get chapterTitle => title;
  int get pages => estimatedHours * 10;

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'estimatedHours': estimatedHours,
      'units': units.map((u) => u.toMap()).toList(),
    };
  }

  @override
  String toString() {
    return 'Chapter(title: $title, units: ${units.length})';
  }
}

/// Unit model
class Unit {
  Unit({
    required this.title,
    required this.description,
    required this.topics,
  }); // Use estimated minutes as pages

  /// Create from map
  factory Unit.fromMap(Map<String, dynamic> map) {
    return Unit(
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      topics: (map['topics'] as List<dynamic>?)
              ?.map((t) => Topic.fromMap(t as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
  final String title;
  final String description;
  final List<Topic> topics;

  // Getters for UI compatibility
  int get unitNumber => 1; // Default unit number
  String get unitTitle => title;
  int get pages =>
      topics.fold<int>(0, (total, topic) => total + topic.estimatedMinutes);

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'topics': topics.map((t) => t.toMap()).toList(),
    };
  }

  @override
  String toString() {
    return 'Unit(title: $title, topics: ${topics.length})';
  }
}

/// Topic model
class Topic {
  Topic({
    required this.title,
    required this.description,
    required this.keyPoints,
    required this.estimatedMinutes,
  }); // Default mastery level

  /// Create from map
  factory Topic.fromMap(Map<String, dynamic> map) {
    return Topic(
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      keyPoints: List<String>.from(map['keyPoints'] ?? []),
      estimatedMinutes: map['estimatedMinutes'] ?? 0,
    );
  }
  final String title;
  final String description;
  final List<String> keyPoints;
  final int estimatedMinutes;

  // Getters for UI compatibility
  String get topicId => title; // Use title as topic ID
  bool get isCompleted => false; // Default not completed
  String get topicName => title;
  int get pages => estimatedMinutes; // Use estimated minutes as pages
  int get estimatedStudyTimeMinutes => estimatedMinutes;
  String get difficulty => 'medium'; // Default difficulty
  double get masteryLevel => 0.0;

  /// Convert to map
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'keyPoints': keyPoints,
      'estimatedMinutes': estimatedMinutes,
    };
  }

  @override
  String toString() {
    return 'Topic(title: $title, estimatedMinutes: $estimatedMinutes)';
  }
}
