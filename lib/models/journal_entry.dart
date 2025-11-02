import 'package:hive/hive.dart';

/// Journal entry model for student study diary
@HiveType(typeId: 20)
class JournalEntry extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String userId;

  @HiveField(2)
  String title;

  @HiveField(3)
  String content;

  @HiveField(4)
  DateTime createdAt;

  @HiveField(5)
  DateTime updatedAt;

  @HiveField(6)
  List<String> tags;

  @HiveField(7)
  String mood; // happy, neutral, stressed, motivated, tired

  @HiveField(8)
  bool isPinned;

  @HiveField(9)
  bool isSynced; // For offline support

  @HiveField(10)
  String? subject; // Optional subject association

  @HiveField(11)
  int wordCount;

  JournalEntry({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.tags = const [],
    this.mood = 'neutral',
    this.isPinned = false,
    this.isSynced = false,
    this.subject,
    this.wordCount = 0,
  });

  factory JournalEntry.create({
    required String userId,
    required String title,
    required String content,
    List<String>? tags,
    String? mood,
    String? subject,
  }) {
    final now = DateTime.now();
    final words = content.trim().split(RegExp(r'\s+')).length;

    return JournalEntry(
      id: 'journal_${now.millisecondsSinceEpoch}',
      userId: userId,
      title: title.isEmpty ? 'Untitled Entry' : title,
      content: content,
      createdAt: now,
      updatedAt: now,
      tags: tags ?? [],
      mood: mood ?? 'neutral',
      isSynced: false,
      subject: subject,
      wordCount: words,
    );
  }

  void updateContent({
    String? title,
    String? content,
    List<String>? tags,
    String? mood,
    bool? isPinned,
    String? subject,
  }) {
    if (title != null) this.title = title;
    if (content != null) {
      this.content = content;
      wordCount = content.trim().split(RegExp(r'\s+')).length;
    }
    if (tags != null) this.tags = tags;
    if (mood != null) this.mood = mood;
    if (isPinned != null) this.isPinned = isPinned;
    if (subject != null) this.subject = subject;

    updatedAt = DateTime.now();
    isSynced = false;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'content': content,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'tags': tags,
      'mood': mood,
      'isPinned': isPinned,
      'isSynced': isSynced,
      'subject': subject,
      'wordCount': wordCount,
    };
  }

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    return JournalEntry(
      id: json['id'] as String,
      userId: json['userId'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      tags: List<String>.from(json['tags'] ?? []),
      mood: json['mood'] as String? ?? 'neutral',
      isPinned: json['isPinned'] as bool? ?? false,
      isSynced: json['isSynced'] as bool? ?? false,
      subject: json['subject'] as String?,
      wordCount: json['wordCount'] as int? ?? 0,
    );
  }

  JournalEntry copyWith({
    String? id,
    String? userId,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<String>? tags,
    String? mood,
    bool? isPinned,
    bool? isSynced,
    String? subject,
    int? wordCount,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      tags: tags ?? this.tags,
      mood: mood ?? this.mood,
      isPinned: isPinned ?? this.isPinned,
      isSynced: isSynced ?? this.isSynced,
      subject: subject ?? this.subject,
      wordCount: wordCount ?? this.wordCount,
    );
  }
}
