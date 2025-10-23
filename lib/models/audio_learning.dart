import 'package:cloud_firestore/cloud_firestore.dart';

/// Audio flashcard model
class AudioFlashcard {

  AudioFlashcard({
    required this.id,
    required this.userId,
    required this.question,
    required this.answer,
    required this.subject,
    this.questionAudioUrl,
    this.answerAudioUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AudioFlashcard.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AudioFlashcard(
      id: doc.id,
      userId: data['userId'] ?? '',
      question: data['question'] ?? '',
      answer: data['answer'] ?? '',
      subject: data['subject'] ?? '',
      questionAudioUrl: data['questionAudioUrl'],
      answerAudioUrl: data['answerAudioUrl'],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String userId;
  final String question;
  final String answer;
  final String subject;
  final String? questionAudioUrl;
  final String? answerAudioUrl;
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'question': question,
      'answer': answer,
      'subject': subject,
      'questionAudioUrl': questionAudioUrl,
      'answerAudioUrl': answerAudioUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

/// Audio note model
class AudioNote {

  AudioNote({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.subject,
    this.audioUrl,
    required this.duration,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AudioNote.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AudioNote(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      subject: data['subject'] ?? '',
      audioUrl: data['audioUrl'],
      duration: data['duration'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      updatedAt: (data['updatedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String userId;
  final String title;
  final String content;
  final String subject;
  final String? audioUrl;
  final int duration; // in seconds
  final DateTime createdAt;
  final DateTime updatedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'content': content,
      'subject': subject,
      'audioUrl': audioUrl,
      'duration': duration,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

/// Podcast recommendation model
class PodcastRecommendation {

  PodcastRecommendation({
    required this.id,
    required this.title,
    required this.description,
    required this.url,
    required this.subjects,
    required this.duration,
    required this.difficulty,
    required this.rating,
    required this.isFree,
    this.imageUrl,
    this.author,
  });

  factory PodcastRecommendation.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PodcastRecommendation(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      url: data['url'] ?? '',
      subjects: List<String>.from(data['subjects'] ?? []),
      duration: data['duration'] ?? 0,
      difficulty: data['difficulty'] ?? 'beginner',
      rating: (data['rating'] ?? 0.0).toDouble(),
      isFree: data['isFree'] ?? true,
      imageUrl: data['imageUrl'],
      author: data['author'],
    );
  }
  final String id;
  final String title;
  final String description;
  final String url;
  final List<String> subjects;
  final int duration; // in seconds
  final String difficulty; // 'beginner', 'intermediate', 'advanced'
  final double rating;
  final bool isFree;
  final String? imageUrl;
  final String? author;

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'url': url,
      'subjects': subjects,
      'duration': duration,
      'difficulty': difficulty,
      'rating': rating,
      'isFree': isFree,
      'imageUrl': imageUrl,
      'author': author,
    };
  }
}

/// Podcast favorite model
class PodcastFavorite {

  PodcastFavorite({
    required this.id,
    required this.userId,
    required this.podcastId,
    required this.title,
    required this.url,
    required this.subject,
    required this.addedAt,
  });

  factory PodcastFavorite.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PodcastFavorite(
      id: doc.id,
      userId: data['userId'] ?? '',
      podcastId: data['podcastId'] ?? '',
      title: data['title'] ?? '',
      url: data['url'] ?? '',
      subject: data['subject'] ?? '',
      addedAt: (data['addedAt'] as Timestamp).toDate(),
    );
  }
  final String id;
  final String userId;
  final String podcastId;
  final String title;
  final String url;
  final String subject;
  final DateTime addedAt;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'podcastId': podcastId,
      'title': title,
      'url': url,
      'subject': subject,
      'addedAt': Timestamp.fromDate(addedAt),
    };
  }
}

/// Audio study session model
class AudioStudySession {

  AudioStudySession({
    required this.id,
    required this.userId,
    required this.subject,
    required this.contentIds,
    required this.sessionType,
    required this.currentIndex,
    required this.isActive,
    required this.startTime,
    this.endTime,
    required this.totalDuration,
    required this.completedItems,
  });

  factory AudioStudySession.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AudioStudySession(
      id: doc.id,
      userId: data['userId'] ?? '',
      subject: data['subject'] ?? '',
      contentIds: List<String>.from(data['contentIds'] ?? []),
      sessionType: data['sessionType'] ?? '',
      currentIndex: data['currentIndex'] ?? 0,
      isActive: data['isActive'] ?? false,
      startTime: (data['startTime'] as Timestamp).toDate(),
      endTime: data['endTime'] != null 
          ? (data['endTime'] as Timestamp).toDate() 
          : null,
      totalDuration: data['totalDuration'] ?? 0,
      completedItems: data['completedItems'] ?? 0,
    );
  }
  final String id;
  final String userId;
  final String subject;
  final List<String> contentIds;
  final String sessionType; // 'flashcards', 'notes', 'podcast'
  final int currentIndex;
  final bool isActive;
  final DateTime startTime;
  final DateTime? endTime;
  final int totalDuration; // in seconds
  final int completedItems;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'contentIds': contentIds,
      'sessionType': sessionType,
      'currentIndex': currentIndex,
      'isActive': isActive,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'totalDuration': totalDuration,
      'completedItems': completedItems,
    };
  }
}

/// Audio learning analytics model
class AudioLearningAnalytics {

  AudioLearningAnalytics({
    required this.totalAudioFlashcards,
    required this.totalAudioNotes,
    required this.totalAudioSessions,
    required this.totalPodcastFavorites,
    required this.totalListeningTime,
    required this.averageSessionDuration,
    required this.mostListenedSubject,
    required this.lastActivity,
  });

  factory AudioLearningAnalytics.empty() {
    return AudioLearningAnalytics(
      totalAudioFlashcards: 0,
      totalAudioNotes: 0,
      totalAudioSessions: 0,
      totalPodcastFavorites: 0,
      totalListeningTime: 0,
      averageSessionDuration: 0.0,
      mostListenedSubject: 'None',
      lastActivity: DateTime.now(),
    );
  }

  factory AudioLearningAnalytics.fromMap(Map<String, dynamic> map) {
    return AudioLearningAnalytics(
      totalAudioFlashcards: map['totalAudioFlashcards'] ?? 0,
      totalAudioNotes: map['totalAudioNotes'] ?? 0,
      totalAudioSessions: map['totalAudioSessions'] ?? 0,
      totalPodcastFavorites: map['totalPodcastFavorites'] ?? 0,
      totalListeningTime: map['totalListeningTime'] ?? 0,
      averageSessionDuration: (map['averageSessionDuration'] ?? 0.0).toDouble(),
      mostListenedSubject: map['mostListenedSubject'] ?? 'None',
      lastActivity: map['lastActivity'] != null 
          ? (map['lastActivity'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
  final int totalAudioFlashcards;
  final int totalAudioNotes;
  final int totalAudioSessions;
  final int totalPodcastFavorites;
  final int totalListeningTime; // in seconds
  final double averageSessionDuration; // in seconds
  final String mostListenedSubject;
  final DateTime lastActivity;

  Map<String, dynamic> toMap() {
    return {
      'totalAudioFlashcards': totalAudioFlashcards,
      'totalAudioNotes': totalAudioNotes,
      'totalAudioSessions': totalAudioSessions,
      'totalPodcastFavorites': totalPodcastFavorites,
      'totalListeningTime': totalListeningTime,
      'averageSessionDuration': averageSessionDuration,
      'mostListenedSubject': mostListenedSubject,
      'lastActivity': Timestamp.fromDate(lastActivity),
    };
  }
}

/// Audio learning progress model
class AudioLearningProgress { // day of week -> minutes listened

  AudioLearningProgress({
    required this.userId,
    required this.subject,
    required this.totalSessions,
    required this.totalListeningTime,
    required this.averageSessionDuration,
    required this.completedFlashcards,
    required this.completedNotes,
    required this.completedPodcasts,
    required this.lastActivity,
    required this.weeklyProgress,
  });

  factory AudioLearningProgress.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AudioLearningProgress(
      userId: data['userId'] ?? '',
      subject: data['subject'] ?? '',
      totalSessions: data['totalSessions'] ?? 0,
      totalListeningTime: data['totalListeningTime'] ?? 0,
      averageSessionDuration: (data['averageSessionDuration'] ?? 0.0).toDouble(),
      completedFlashcards: data['completedFlashcards'] ?? 0,
      completedNotes: data['completedNotes'] ?? 0,
      completedPodcasts: data['completedPodcasts'] ?? 0,
      lastActivity: (data['lastActivity'] as Timestamp).toDate(),
      weeklyProgress: Map<String, int>.from(data['weeklyProgress'] ?? {}),
    );
  }
  final String userId;
  final String subject;
  final int totalSessions;
  final int totalListeningTime; // in seconds
  final double averageSessionDuration; // in seconds
  final int completedFlashcards;
  final int completedNotes;
  final int completedPodcasts;
  final DateTime lastActivity;
  final Map<String, int> weeklyProgress;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'subject': subject,
      'totalSessions': totalSessions,
      'totalListeningTime': totalListeningTime,
      'averageSessionDuration': averageSessionDuration,
      'completedFlashcards': completedFlashcards,
      'completedNotes': completedNotes,
      'completedPodcasts': completedPodcasts,
      'lastActivity': Timestamp.fromDate(lastActivity),
      'weeklyProgress': weeklyProgress,
    };
  }
}

/// Audio learning settings model
class AudioLearningSettings {

  AudioLearningSettings({
    required this.userId,
    required this.speechRate,
    required this.volume,
    required this.pitch,
    required this.language,
    required this.autoPlay,
    required this.repeatMode,
    required this.repeatCount,
    required this.backgroundPlay,
    required this.downloadForOffline,
  });

  factory AudioLearningSettings.defaultSettings(String userId) {
    return AudioLearningSettings(
      userId: userId,
      speechRate: 0.5,
      volume: 1.0,
      pitch: 1.0,
      language: 'en-US',
      autoPlay: false,
      repeatMode: false,
      repeatCount: 1,
      backgroundPlay: true,
      downloadForOffline: false,
    );
  }

  factory AudioLearningSettings.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AudioLearningSettings(
      userId: data['userId'] ?? '',
      speechRate: (data['speechRate'] ?? 0.5).toDouble(),
      volume: (data['volume'] ?? 1.0).toDouble(),
      pitch: (data['pitch'] ?? 1.0).toDouble(),
      language: data['language'] ?? 'en-US',
      autoPlay: data['autoPlay'] ?? false,
      repeatMode: data['repeatMode'] ?? false,
      repeatCount: data['repeatCount'] ?? 1,
      backgroundPlay: data['backgroundPlay'] ?? true,
      downloadForOffline: data['downloadForOffline'] ?? false,
    );
  }
  final String userId;
  final double speechRate;
  final double volume;
  final double pitch;
  final String language;
  final bool autoPlay;
  final bool repeatMode;
  final int repeatCount;
  final bool backgroundPlay;
  final bool downloadForOffline;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'speechRate': speechRate,
      'volume': volume,
      'pitch': pitch,
      'language': language,
      'autoPlay': autoPlay,
      'repeatMode': repeatMode,
      'repeatCount': repeatCount,
      'backgroundPlay': backgroundPlay,
      'downloadForOffline': downloadForOffline,
    };
  }
}
