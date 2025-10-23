import 'package:cloud_firestore/cloud_firestore.dart';
import 'spaced_repetition.dart';
import 'flashcard_type.dart';

/// Base flashcard model for all flashcard types
class BaseFlashcard {
  final String id;
  final String userId;
  final FlashcardType type;
  final String deckId;
  final String subject;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;
  final SpacedRepetitionData spacedRepData;
  final String? note;
  final bool isFavorite;
  final bool isArchived;
  final int timesStudied;
  final int totalTimeSpentSeconds;

  BaseFlashcard({
    required this.id,
    required this.userId,
    required this.type,
    required this.deckId,
    this.subject = 'General',
    this.tags = const [],
    DateTime? createdAt,
    DateTime? updatedAt,
    SpacedRepetitionData? spacedRepData,
    this.note,
    this.isFavorite = false,
    this.isArchived = false,
    this.timesStudied = 0,
    this.totalTimeSpentSeconds = 0,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now(),
        spacedRepData = spacedRepData ?? SpacedRepetitionData();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type.toString().split('.').last,
      'deckId': deckId,
      'subject': subject,
      'tags': tags,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'spacedRepData': spacedRepData.toMap(),
      'note': note,
      'isFavorite': isFavorite,
      'isArchived': isArchived,
      'timesStudied': timesStudied,
      'totalTimeSpentSeconds': totalTimeSpentSeconds,
    };
  }

  factory BaseFlashcard.fromMap(Map<String, dynamic> map) {
    return BaseFlashcard(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      type: FlashcardType.values.firstWhere(
        (t) => t.toString().split('.').last == map['type'],
        orElse: () => FlashcardType.basic,
      ),
      deckId: map['deckId'] ?? '',
      subject: map['subject'] ?? 'General',
      tags: List<String>.from(map['tags'] ?? []),
      createdAt: DateTime.parse(map['createdAt']),
      updatedAt: DateTime.parse(map['updatedAt']),
      spacedRepData: SpacedRepetitionData.fromMap(map['spacedRepData'] ?? {}),
      note: map['note'],
      isFavorite: map['isFavorite'] ?? false,
      isArchived: map['isArchived'] ?? false,
      timesStudied: map['timesStudied'] ?? 0,
      totalTimeSpentSeconds: map['totalTimeSpentSeconds'] ?? 0,
    );
  }

  BaseFlashcard copyWith({
    String? id,
    String? userId,
    FlashcardType? type,
    String? deckId,
    String? subject,
    List<String>? tags,
    DateTime? createdAt,
    DateTime? updatedAt,
    SpacedRepetitionData? spacedRepData,
    String? note,
    bool? isFavorite,
    bool? isArchived,
    int? timesStudied,
    int? totalTimeSpentSeconds,
  }) {
    return BaseFlashcard(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      deckId: deckId ?? this.deckId,
      subject: subject ?? this.subject,
      tags: tags ?? this.tags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      spacedRepData: spacedRepData ?? this.spacedRepData,
      note: note ?? this.note,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
      timesStudied: timesStudied ?? this.timesStudied,
      totalTimeSpentSeconds:
          totalTimeSpentSeconds ?? this.totalTimeSpentSeconds,
    );
  }
}

/// Traditional front/back flashcard
class BasicFlashcard extends BaseFlashcard {
  final String front;
  final String back;
  final String? frontImage;
  final String? backImage;
  final String? frontAudio;
  final String? backAudio;

  BasicFlashcard({
    required super.id,
    required super.userId,
    required super.deckId,
    required this.front,
    required this.back,
    this.frontImage,
    this.backImage,
    this.frontAudio,
    this.backAudio,
    super.subject,
    super.tags,
    super.createdAt,
    super.updatedAt,
    super.spacedRepData,
    super.note,
    super.isFavorite,
    super.isArchived,
    super.timesStudied,
    super.totalTimeSpentSeconds,
  }) : super(type: FlashcardType.basic);

  @override
  Map<String, dynamic> toMap() {
    final map = super.toMap();
    map.addAll({
      'front': front,
      'back': back,
      'frontImage': frontImage,
      'backImage': backImage,
      'frontAudio': frontAudio,
      'backAudio': backAudio,
    });
    return map;
  }

  factory BasicFlashcard.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final base = BaseFlashcard.fromMap(data);

    return BasicFlashcard(
      id: base.id,
      userId: base.userId,
      deckId: base.deckId,
      front: data['front'] ?? '',
      back: data['back'] ?? '',
      frontImage: data['frontImage'],
      backImage: data['backImage'],
      frontAudio: data['frontAudio'],
      backAudio: data['backAudio'],
      subject: base.subject,
      tags: base.tags,
      createdAt: base.createdAt,
      updatedAt: base.updatedAt,
      spacedRepData: base.spacedRepData,
      note: base.note,
      isFavorite: base.isFavorite,
      isArchived: base.isArchived,
      timesStudied: base.timesStudied,
      totalTimeSpentSeconds: base.totalTimeSpentSeconds,
    );
  }

  Future<void> saveToFirestore() async {
    await FirebaseFirestore.instance
        .collection('flashcards')
        .doc(id)
        .set(toMap());
  }

  Future<void> updateSpacedRep(int quality, int timeSpentSeconds) async {
    spacedRepData.updateOnReview(quality);

    await FirebaseFirestore.instance.collection('flashcards').doc(id).update({
      'spacedRepData': spacedRepData.toMap(),
      'timesStudied': timesStudied + 1,
      'totalTimeSpentSeconds': totalTimeSpentSeconds + timeSpentSeconds,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }
}

/// Cloze deletion flashcard (fill in the blank)
class ClozeFlashcard extends BaseFlashcard {
  final String text;
  final List<ClozeDeletion> deletions;
  final String? image;
  final String? audio;

  ClozeFlashcard({
    required super.id,
    required super.userId,
    required super.deckId,
    required this.text,
    required this.deletions,
    this.image,
    this.audio,
    super.subject,
    super.tags,
    super.createdAt,
    super.updatedAt,
    super.spacedRepData,
    super.note,
    super.isFavorite,
    super.isArchived,
    super.timesStudied,
    super.totalTimeSpentSeconds,
  }) : super(type: FlashcardType.cloze);

  @override
  Map<String, dynamic> toMap() {
    final map = super.toMap();
    map.addAll({
      'text': text,
      'deletions': deletions.map((d) => d.toMap()).toList(),
      'image': image,
      'audio': audio,
    });
    return map;
  }

  factory ClozeFlashcard.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final base = BaseFlashcard.fromMap(data);

    return ClozeFlashcard(
      id: base.id,
      userId: base.userId,
      deckId: base.deckId,
      text: data['text'] ?? '',
      deletions: (data['deletions'] as List<dynamic>?)
              ?.map((d) => ClozeDeletion.fromMap(d))
              .toList() ??
          [],
      image: data['image'],
      audio: data['audio'],
      subject: base.subject,
      tags: base.tags,
      createdAt: base.createdAt,
      updatedAt: base.updatedAt,
      spacedRepData: base.spacedRepData,
      note: base.note,
      isFavorite: base.isFavorite,
      isArchived: base.isArchived,
      timesStudied: base.timesStudied,
      totalTimeSpentSeconds: base.totalTimeSpentSeconds,
    );
  }
}

class ClozeDeletion {
  final int startIndex;
  final int endIndex;
  final String text;
  final String? hint;

  ClozeDeletion({
    required this.startIndex,
    required this.endIndex,
    required this.text,
    this.hint,
  });

  Map<String, dynamic> toMap() {
    return {
      'startIndex': startIndex,
      'endIndex': endIndex,
      'text': text,
      'hint': hint,
    };
  }

  factory ClozeDeletion.fromMap(Map<String, dynamic> map) {
    return ClozeDeletion(
      startIndex: map['startIndex'] ?? 0,
      endIndex: map['endIndex'] ?? 0,
      text: map['text'] ?? '',
      hint: map['hint'],
    );
  }
}

/// Multiple choice flashcard
class MultipleChoiceFlashcard extends BaseFlashcard {
  final String question;
  final List<ChoiceOption> options;
  final int correctIndex;
  final String? questionImage;
  final String? questionAudio;
  final String? explanation;

  MultipleChoiceFlashcard({
    required super.id,
    required super.userId,
    required super.deckId,
    required this.question,
    required this.options,
    required this.correctIndex,
    this.questionImage,
    this.questionAudio,
    this.explanation,
    super.subject,
    super.tags,
    super.createdAt,
    super.updatedAt,
    super.spacedRepData,
    super.note,
    super.isFavorite,
    super.isArchived,
    super.timesStudied,
    super.totalTimeSpentSeconds,
  }) : super(type: FlashcardType.multipleChoice);

  @override
  Map<String, dynamic> toMap() {
    final map = super.toMap();
    map.addAll({
      'question': question,
      'options': options.map((o) => o.toMap()).toList(),
      'correctIndex': correctIndex,
      'questionImage': questionImage,
      'questionAudio': questionAudio,
      'explanation': explanation,
    });
    return map;
  }

  factory MultipleChoiceFlashcard.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final base = BaseFlashcard.fromMap(data);

    return MultipleChoiceFlashcard(
      id: base.id,
      userId: base.userId,
      deckId: base.deckId,
      question: data['question'] ?? '',
      options: (data['options'] as List<dynamic>?)
              ?.map((o) => ChoiceOption.fromMap(o))
              .toList() ??
          [],
      correctIndex: data['correctIndex'] ?? 0,
      questionImage: data['questionImage'],
      questionAudio: data['questionAudio'],
      explanation: data['explanation'],
      subject: base.subject,
      tags: base.tags,
      createdAt: base.createdAt,
      updatedAt: base.updatedAt,
      spacedRepData: base.spacedRepData,
      note: base.note,
      isFavorite: base.isFavorite,
      isArchived: base.isArchived,
      timesStudied: base.timesStudied,
      totalTimeSpentSeconds: base.totalTimeSpentSeconds,
    );
  }
}

class ChoiceOption {
  final String text;
  final String? image;

  ChoiceOption({required this.text, this.image});

  Map<String, dynamic> toMap() {
    return {'text': text, 'image': image};
  }

  factory ChoiceOption.fromMap(Map<String, dynamic> map) {
    return ChoiceOption(
      text: map['text'] ?? '',
      image: map['image'],
    );
  }
}
