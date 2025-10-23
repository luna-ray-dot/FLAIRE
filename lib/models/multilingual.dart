import 'package:cloud_firestore/cloud_firestore.dart';

/// Supported language model
class SupportedLanguage {

  SupportedLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.flag,
    required this.isRTL,
    required this.isAvailable,
  });

  factory SupportedLanguage.fromMap(Map<String, dynamic> map) {
    return SupportedLanguage(
      code: map['code'] ?? '',
      name: map['name'] ?? '',
      nativeName: map['nativeName'] ?? '',
      flag: map['flag'] ?? '',
      isRTL: map['isRTL'] ?? false,
      isAvailable: map['isAvailable'] ?? true,
    );
  }
  final String code;
  final String name;
  final String nativeName;
  final String flag;
  final bool isRTL;
  final bool isAvailable;

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      'nativeName': nativeName,
      'flag': flag,
      'isRTL': isRTL,
      'isAvailable': isAvailable,
    };
  }
}

/// Language learning settings model
class LanguageLearningSettings {

  LanguageLearningSettings({
    required this.isEnabled,
    required this.targetLanguage,
    required this.nativeLanguage,
    required this.learningLevel,
    required this.dailyGoal,
    required this.studyTime,
    required this.enableTranslations,
    required this.showPhonetics,
    required this.enableVoicePractice,
    required this.enableCulturalNotes,
    required this.progressTracking,
    required this.lastUpdated,
  });

  factory LanguageLearningSettings.defaultSettings() {
    return LanguageLearningSettings(
      isEnabled: false,
      targetLanguage: 'en',
      nativeLanguage: 'en',
      learningLevel: 'beginner',
      dailyGoal: 30,
      studyTime: 15,
      enableTranslations: true,
      showPhonetics: false,
      enableVoicePractice: false,
      enableCulturalNotes: true,
      progressTracking: true,
      lastUpdated: DateTime.now(),
    );
  }

  factory LanguageLearningSettings.fromMap(Map<String, dynamic> map) {
    return LanguageLearningSettings(
      isEnabled: map['isEnabled'] ?? false,
      targetLanguage: map['targetLanguage'] ?? 'en',
      nativeLanguage: map['nativeLanguage'] ?? 'en',
      learningLevel: map['learningLevel'] ?? 'beginner',
      dailyGoal: map['dailyGoal'] ?? 30,
      studyTime: map['studyTime'] ?? 15,
      enableTranslations: map['enableTranslations'] ?? true,
      showPhonetics: map['showPhonetics'] ?? false,
      enableVoicePractice: map['enableVoicePractice'] ?? false,
      enableCulturalNotes: map['enableCulturalNotes'] ?? true,
      progressTracking: map['progressTracking'] ?? true,
      lastUpdated: map['lastUpdated'] != null 
          ? (map['lastUpdated'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final bool isEnabled;
  final String targetLanguage;
  final String nativeLanguage;
  final String learningLevel; // 'beginner', 'intermediate', 'advanced'
  final int dailyGoal; // minutes
  final int studyTime; // minutes per session
  final bool enableTranslations;
  final bool showPhonetics;
  final bool enableVoicePractice;
  final bool enableCulturalNotes;
  final bool progressTracking;
  final DateTime lastUpdated;

  Map<String, dynamic> toMap() {
    return {
      'isEnabled': isEnabled,
      'targetLanguage': targetLanguage,
      'nativeLanguage': nativeLanguage,
      'learningLevel': learningLevel,
      'dailyGoal': dailyGoal,
      'studyTime': studyTime,
      'enableTranslations': enableTranslations,
      'showPhonetics': showPhonetics,
      'enableVoicePractice': enableVoicePractice,
      'enableCulturalNotes': enableCulturalNotes,
      'progressTracking': progressTracking,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }

  LanguageLearningSettings copyWith({
    bool? isEnabled,
    String? targetLanguage,
    String? nativeLanguage,
    String? learningLevel,
    int? dailyGoal,
    int? studyTime,
    bool? enableTranslations,
    bool? showPhonetics,
    bool? enableVoicePractice,
    bool? enableCulturalNotes,
    bool? progressTracking,
    DateTime? lastUpdated,
  }) {
    return LanguageLearningSettings(
      isEnabled: isEnabled ?? this.isEnabled,
      targetLanguage: targetLanguage ?? this.targetLanguage,
      nativeLanguage: nativeLanguage ?? this.nativeLanguage,
      learningLevel: learningLevel ?? this.learningLevel,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      studyTime: studyTime ?? this.studyTime,
      enableTranslations: enableTranslations ?? this.enableTranslations,
      showPhonetics: showPhonetics ?? this.showPhonetics,
      enableVoicePractice: enableVoicePractice ?? this.enableVoicePractice,
      enableCulturalNotes: enableCulturalNotes ?? this.enableCulturalNotes,
      progressTracking: progressTracking ?? this.progressTracking,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

/// Language learning progress model
class LanguageLearningProgress {

  LanguageLearningProgress({
    required this.userId,
    required this.targetLanguage,
    required this.nativeLanguage,
    required this.currentLevel,
    required this.totalStudyTime,
    required this.vocabularyLearned,
    required this.grammarLessonsCompleted,
    required this.speakingPracticeTime,
    required this.listeningPracticeTime,
    required this.readingPracticeTime,
    required this.writingPracticeTime,
    required this.streak,
    required this.lastStudyDate,
    required this.achievements,
    required this.weakAreas,
    required this.strongAreas,
    required this.nextGoals,
    required this.progressPercentage,
    required this.estimatedTimeToNextLevel,
    required this.lastUpdated,
  });

  factory LanguageLearningProgress.empty() {
    return LanguageLearningProgress(
      userId: '',
      targetLanguage: 'en',
      nativeLanguage: 'en',
      currentLevel: 'beginner',
      totalStudyTime: 0,
      vocabularyLearned: 0,
      grammarLessonsCompleted: 0,
      speakingPracticeTime: 0,
      listeningPracticeTime: 0,
      readingPracticeTime: 0,
      writingPracticeTime: 0,
      streak: 0,
      lastStudyDate: DateTime.now(),
      achievements: [],
      weakAreas: [],
      strongAreas: [],
      nextGoals: [],
      progressPercentage: 0.0,
      estimatedTimeToNextLevel: 0,
      lastUpdated: DateTime.now(),
    );
  }

  factory LanguageLearningProgress.fromMap(Map<String, dynamic> map) {
    return LanguageLearningProgress(
      userId: map['userId'] ?? '',
      targetLanguage: map['targetLanguage'] ?? 'en',
      nativeLanguage: map['nativeLanguage'] ?? 'en',
      currentLevel: map['currentLevel'] ?? 'beginner',
      totalStudyTime: map['totalStudyTime'] ?? 0,
      vocabularyLearned: map['vocabularyLearned'] ?? 0,
      grammarLessonsCompleted: map['grammarLessonsCompleted'] ?? 0,
      speakingPracticeTime: map['speakingPracticeTime'] ?? 0,
      listeningPracticeTime: map['listeningPracticeTime'] ?? 0,
      readingPracticeTime: map['readingPracticeTime'] ?? 0,
      writingPracticeTime: map['writingPracticeTime'] ?? 0,
      streak: map['streak'] ?? 0,
      lastStudyDate: map['lastStudyDate'] != null 
          ? (map['lastStudyDate'] as Timestamp).toDate() 
          : DateTime.now(),
      achievements: List<String>.from(map['achievements'] ?? []),
      weakAreas: List<String>.from(map['weakAreas'] ?? []),
      strongAreas: List<String>.from(map['strongAreas'] ?? []),
      nextGoals: List<String>.from(map['nextGoals'] ?? []),
      progressPercentage: (map['progressPercentage'] ?? 0.0).toDouble(),
      estimatedTimeToNextLevel: map['estimatedTimeToNextLevel'] ?? 0,
      lastUpdated: map['lastUpdated'] != null 
          ? (map['lastUpdated'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String userId;
  final String targetLanguage;
  final String nativeLanguage;
  final String currentLevel;
  final int totalStudyTime; // minutes
  final int vocabularyLearned;
  final int grammarLessonsCompleted;
  final int speakingPracticeTime; // minutes
  final int listeningPracticeTime; // minutes
  final int readingPracticeTime; // minutes
  final int writingPracticeTime; // minutes
  final int streak; // days
  final DateTime lastStudyDate;
  final List<String> achievements;
  final List<String> weakAreas;
  final List<String> strongAreas;
  final List<String> nextGoals;
  final double progressPercentage;
  final int estimatedTimeToNextLevel; // minutes
  final DateTime lastUpdated;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'targetLanguage': targetLanguage,
      'nativeLanguage': nativeLanguage,
      'currentLevel': currentLevel,
      'totalStudyTime': totalStudyTime,
      'vocabularyLearned': vocabularyLearned,
      'grammarLessonsCompleted': grammarLessonsCompleted,
      'speakingPracticeTime': speakingPracticeTime,
      'listeningPracticeTime': listeningPracticeTime,
      'readingPracticeTime': readingPracticeTime,
      'writingPracticeTime': writingPracticeTime,
      'streak': streak,
      'lastStudyDate': Timestamp.fromDate(lastStudyDate),
      'achievements': achievements,
      'weakAreas': weakAreas,
      'strongAreas': strongAreas,
      'nextGoals': nextGoals,
      'progressPercentage': progressPercentage,
      'estimatedTimeToNextLevel': estimatedTimeToNextLevel,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Vocabulary item model
class VocabularyItem {

  VocabularyItem({
    required this.id,
    required this.word,
    required this.translation,
    required this.pronunciation,
    required this.category,
    required this.difficulty,
    required this.example,
    required this.exampleTranslation,
    this.audioUrl,
    this.imageUrl,
    required this.isLearned,
    this.lastReviewed,
    required this.reviewCount,
    required this.correctCount,
    required this.createdAt,
  });

  factory VocabularyItem.fromMap(Map<String, dynamic> map) {
    return VocabularyItem(
      id: map['id'] ?? '',
      word: map['word'] ?? '',
      translation: map['translation'] ?? '',
      pronunciation: map['pronunciation'] ?? '',
      category: map['category'] ?? '',
      difficulty: map['difficulty'] ?? 'beginner',
      example: map['example'] ?? '',
      exampleTranslation: map['exampleTranslation'] ?? '',
      audioUrl: map['audioUrl'],
      imageUrl: map['imageUrl'],
      isLearned: map['isLearned'] ?? false,
      lastReviewed: map['lastReviewed'] != null 
          ? (map['lastReviewed'] as Timestamp).toDate() 
          : null,
      reviewCount: map['reviewCount'] ?? 0,
      correctCount: map['correctCount'] ?? 0,
      createdAt: map['createdAt'] != null 
          ? (map['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String word;
  final String translation;
  final String pronunciation;
  final String category;
  final String difficulty; // 'beginner', 'intermediate', 'advanced'
  final String example;
  final String exampleTranslation;
  final String? audioUrl;
  final String? imageUrl;
  final bool isLearned;
  final DateTime? lastReviewed;
  final int reviewCount;
  final int correctCount;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'word': word,
      'translation': translation,
      'pronunciation': pronunciation,
      'category': category,
      'difficulty': difficulty,
      'example': example,
      'exampleTranslation': exampleTranslation,
      'audioUrl': audioUrl,
      'imageUrl': imageUrl,
      'isLearned': isLearned,
      'lastReviewed': lastReviewed != null ? Timestamp.fromDate(lastReviewed!) : null,
      'reviewCount': reviewCount,
      'correctCount': correctCount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

/// Grammar lesson model
class GrammarLesson {

  GrammarLesson({
    required this.id,
    required this.title,
    required this.description,
    required this.content,
    required this.examples,
    required this.level,
    required this.category,
    required this.estimatedTime,
    required this.isCompleted,
    required this.score,
    required this.createdAt,
  });

  factory GrammarLesson.fromMap(Map<String, dynamic> map) {
    return GrammarLesson(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      content: map['content'] ?? '',
      examples: List<String>.from(map['examples'] ?? []),
      level: map['level'] ?? 'beginner',
      category: map['category'] ?? '',
      estimatedTime: map['estimatedTime'] ?? 15,
      isCompleted: map['isCompleted'] ?? false,
      score: map['score'] ?? 0,
      createdAt: map['createdAt'] != null 
          ? (map['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String title;
  final String description;
  final String content;
  final List<String> examples;
  final String level; // 'beginner', 'intermediate', 'advanced'
  final String category;
  final int estimatedTime; // minutes
  final bool isCompleted;
  final int score;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'content': content,
      'examples': examples,
      'level': level,
      'category': category,
      'estimatedTime': estimatedTime,
      'isCompleted': isCompleted,
      'score': score,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

/// Cultural note model
class CulturalNote {

  CulturalNote({
    required this.id,
    required this.title,
    required this.content,
    required this.topic,
    required this.country,
    required this.importance,
    required this.isRead,
    required this.createdAt,
  });

  factory CulturalNote.fromMap(Map<String, dynamic> map) {
    return CulturalNote(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      topic: map['topic'] ?? '',
      country: map['country'] ?? '',
      importance: map['importance'] ?? 'medium',
      isRead: map['isRead'] ?? false,
      createdAt: map['createdAt'] != null 
          ? (map['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final String id;
  final String title;
  final String content;
  final String topic;
  final String country;
  final String importance; // 'low', 'medium', 'high'
  final bool isRead;
  final DateTime createdAt;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'topic': topic,
      'country': country,
      'importance': importance,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

/// Language learning recommendation model
class LanguageLearningRecommendation {

  LanguageLearningRecommendation({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.priority,
    required this.estimatedTime,
    required this.resources,
    required this.reasoning,
  });

  factory LanguageLearningRecommendation.fromMap(Map<String, dynamic> map) {
    return LanguageLearningRecommendation(
      id: map['id'] ?? '',
      type: map['type'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      priority: map['priority'] ?? 'medium',
      estimatedTime: map['estimatedTime'] ?? 15,
      resources: List<String>.from(map['resources'] ?? []),
      reasoning: map['reasoning'] ?? '',
    );
  }
  final String id;
  final String type; // 'vocabulary', 'grammar', 'speaking', 'listening', 'reading', 'writing'
  final String title;
  final String description;
  final String priority; // 'low', 'medium', 'high'
  final int estimatedTime; // minutes
  final List<String> resources;
  final String reasoning;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'title': title,
      'description': description,
      'priority': priority,
      'estimatedTime': estimatedTime,
      'resources': resources,
      'reasoning': reasoning,
    };
  }
}

/// Language learning statistics model
class LanguageLearningStats {

  LanguageLearningStats({
    required this.totalStudyTime,
    required this.vocabularyLearned,
    required this.grammarLessonsCompleted,
    required this.speakingPracticeTime,
    required this.listeningPracticeTime,
    required this.readingPracticeTime,
    required this.writingPracticeTime,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalSessions,
    required this.averageSessionTime,
    required this.accuracy,
    required this.fluency,
    required this.confidence,
    required this.lastUpdated,
  });

  factory LanguageLearningStats.empty() {
    return LanguageLearningStats(
      totalStudyTime: 0,
      vocabularyLearned: 0,
      grammarLessonsCompleted: 0,
      speakingPracticeTime: 0,
      listeningPracticeTime: 0,
      readingPracticeTime: 0,
      writingPracticeTime: 0,
      currentStreak: 0,
      longestStreak: 0,
      totalSessions: 0,
      averageSessionTime: 0,
      accuracy: 0.0,
      fluency: 0.0,
      confidence: 0.0,
      lastUpdated: DateTime.now(),
    );
  }

  factory LanguageLearningStats.fromMap(Map<String, dynamic> map) {
    return LanguageLearningStats(
      totalStudyTime: map['totalStudyTime'] ?? 0,
      vocabularyLearned: map['vocabularyLearned'] ?? 0,
      grammarLessonsCompleted: map['grammarLessonsCompleted'] ?? 0,
      speakingPracticeTime: map['speakingPracticeTime'] ?? 0,
      listeningPracticeTime: map['listeningPracticeTime'] ?? 0,
      readingPracticeTime: map['readingPracticeTime'] ?? 0,
      writingPracticeTime: map['writingPracticeTime'] ?? 0,
      currentStreak: map['currentStreak'] ?? 0,
      longestStreak: map['longestStreak'] ?? 0,
      totalSessions: map['totalSessions'] ?? 0,
      averageSessionTime: map['averageSessionTime'] ?? 0,
      accuracy: (map['accuracy'] ?? 0.0).toDouble(),
      fluency: (map['fluency'] ?? 0.0).toDouble(),
      confidence: (map['confidence'] ?? 0.0).toDouble(),
      lastUpdated: map['lastUpdated'] != null 
          ? (map['lastUpdated'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final int totalStudyTime;
  final int vocabularyLearned;
  final int grammarLessonsCompleted;
  final int speakingPracticeTime;
  final int listeningPracticeTime;
  final int readingPracticeTime;
  final int writingPracticeTime;
  final int currentStreak;
  final int longestStreak;
  final int totalSessions;
  final int averageSessionTime;
  final double accuracy;
  final double fluency;
  final double confidence;
  final DateTime lastUpdated;

  Map<String, dynamic> toMap() {
    return {
      'totalStudyTime': totalStudyTime,
      'vocabularyLearned': vocabularyLearned,
      'grammarLessonsCompleted': grammarLessonsCompleted,
      'speakingPracticeTime': speakingPracticeTime,
      'listeningPracticeTime': listeningPracticeTime,
      'readingPracticeTime': readingPracticeTime,
      'writingPracticeTime': writingPracticeTime,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalSessions': totalSessions,
      'averageSessionTime': averageSessionTime,
      'accuracy': accuracy,
      'fluency': fluency,
      'confidence': confidence,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
    };
  }
}

/// Translation request model
class TranslationRequest {

  TranslationRequest({
    required this.id,
    required this.text,
    required this.sourceLanguage,
    required this.targetLanguage,
    this.context,
    this.domain,
    required this.requestedAt,
    this.translatedText,
    this.completedAt,
    this.confidence,
  });

  factory TranslationRequest.fromMap(Map<String, dynamic> map) {
    return TranslationRequest(
      id: map['id'] ?? '',
      text: map['text'] ?? '',
      sourceLanguage: map['sourceLanguage'] ?? '',
      targetLanguage: map['targetLanguage'] ?? '',
      context: map['context'],
      domain: map['domain'],
      requestedAt: map['requestedAt'] != null 
          ? (map['requestedAt'] as Timestamp).toDate() 
          : DateTime.now(),
      translatedText: map['translatedText'],
      completedAt: map['completedAt'] != null 
          ? (map['completedAt'] as Timestamp).toDate() 
          : null,
      confidence: map['confidence']?.toDouble(),
    );
  }
  final String id;
  final String text;
  final String sourceLanguage;
  final String targetLanguage;
  final String? context;
  final String? domain; // 'general', 'academic', 'business', 'technical'
  final DateTime requestedAt;
  final String? translatedText;
  final DateTime? completedAt;
  final double? confidence;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'sourceLanguage': sourceLanguage,
      'targetLanguage': targetLanguage,
      'context': context,
      'domain': domain,
      'requestedAt': Timestamp.fromDate(requestedAt),
      'translatedText': translatedText,
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'confidence': confidence,
    };
  }
}
