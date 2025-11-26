import 'package:cloud_firestore/cloud_firestore.dart';
import 'podcast_enhanced.dart';

/// Podcast quality options
enum PodcastQuality {
  standard,
  premium;

  String get displayName {
    switch (this) {
      case PodcastQuality.standard:
        return 'Standard';
      case PodcastQuality.premium:
        return 'Premium';
    }
  }

  String get description {
    switch (this) {
      case PodcastQuality.standard:
        return 'OpenAI TTS - Fast & Affordable';
      case PodcastQuality.premium:
        return 'ElevenLabs - Ultra Realistic';
    }
  }

  String get provider {
    switch (this) {
      case PodcastQuality.standard:
        return 'OpenAI TTS';
      case PodcastQuality.premium:
        return 'ElevenLabs';
    }
  }
}

/// Podcast length options
enum PodcastLength {
  short,
  average,
  long;

  String get displayName {
    switch (this) {
      case PodcastLength.short:
        return 'Short (3-5 min)';
      case PodcastLength.average:
        return 'Average (8-12 min)';
      case PodcastLength.long:
        return 'Long (15-20 min)';
    }
  }

  String get subtitle {
    switch (this) {
      case PodcastLength.short:
        return 'Quick Overview';
      case PodcastLength.average:
        return 'Balanced Depth';
      case PodcastLength.long:
        return 'Comprehensive';
    }
  }

  int get estimatedMinutes {
    switch (this) {
      case PodcastLength.short:
        return 4;
      case PodcastLength.average:
        return 10;
      case PodcastLength.long:
        return 17;
    }
  }
}

/// Podcast generation status
enum PodcastStatus {
  uploading,
  processing,
  generatingScript,
  synthesizingSpeech,
  combiningAudio,
  completed,
  failed;

  String get displayName {
    switch (this) {
      case PodcastStatus.uploading:
        return 'Uploading document...';
      case PodcastStatus.processing:
        return 'Extracting document content...';
      case PodcastStatus.generatingScript:
        return 'Generating podcast script with Claude AI...';
      case PodcastStatus.synthesizingSpeech:
        return 'Converting to speech...';
      case PodcastStatus.combiningAudio:
        return 'Finalizing your podcast...';
      case PodcastStatus.completed:
        return 'Your Podcast is Ready!';
      case PodcastStatus.failed:
        return 'Generation Failed';
    }
  }

  int get progressPercentage {
    switch (this) {
      case PodcastStatus.uploading:
        return 5;
      case PodcastStatus.processing:
        return 15;
      case PodcastStatus.generatingScript:
        return 50;
      case PodcastStatus.synthesizingSpeech:
        return 85;
      case PodcastStatus.combiningAudio:
        return 95;
      case PodcastStatus.completed:
        return 100;
      case PodcastStatus.failed:
        return 0;
    }
  }
}

/// Podcast dialogue segment
class PodcastSegment {
  final String speaker;
  final String text;
  final int index;
  final String? audioUrl;

  const PodcastSegment({
    required this.speaker,
    required this.text,
    required this.index,
    this.audioUrl,
  });

  factory PodcastSegment.fromJson(Map<String, dynamic> json) {
    return PodcastSegment(
      speaker: json['speaker'] as String,
      text: json['text'] as String,
      index: json['index'] as int? ?? 0,
      audioUrl: json['audioUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'speaker': speaker,
      'text': text,
      'index': index,
      'audioUrl': audioUrl,
    };
  }
}

/// Main Podcast model
class Podcast {
  final String id;
  final String userId;
  final String title;
  final String? documentName;
  final PodcastQuality quality;
  final PodcastLength length;
  final PodcastStatus status;
  final int durationSeconds;
  final int segmentCount;
  final String? audioUrl;
  final String? thumbnailUrl;
  final List<PodcastSegment> segments;
  final DateTime createdAt;
  final DateTime? completedAt;
  final double? estimatedCost;
  final String? errorMessage;

  // NEW ENHANCED FIELDS
  final PodcastGenerationPreferences? preferences;
  final List<PodcastChapter>? chapters;
  final ShowNotes? showNotes;
  final List<DocumentSource>? sources;
  final bool hasBackgroundMusic;
  final MusicMood? musicMood;
  final String? transcriptUrl;
  final String? voiceStyle;
  final String? tone;

  const Podcast({
    required this.id,
    required this.userId,
    required this.title,
    this.documentName,
    required this.quality,
    required this.length,
    required this.status,
    this.durationSeconds = 0,
    this.segmentCount = 0,
    this.audioUrl,
    this.thumbnailUrl,
    this.segments = const [],
    required this.createdAt,
    this.completedAt,
    this.estimatedCost,
    this.errorMessage,
    // NEW FIELDS
    this.preferences,
    this.chapters,
    this.showNotes,
    this.sources,
    this.hasBackgroundMusic = false,
    this.musicMood,
    this.transcriptUrl,
    this.voiceStyle,
    this.tone,
  });

  factory Podcast.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Podcast(
      id: doc.id,
      userId: data['userId'] as String,
      title: data['title'] as String,
      documentName: data['documentName'] as String?,
      quality: PodcastQuality.values.firstWhere(
        (e) => e.name == data['quality'],
        orElse: () => PodcastQuality.standard,
      ),
      length: PodcastLength.values.firstWhere(
        (e) => e.name == data['length'],
        orElse: () => PodcastLength.average,
      ),
      status: PodcastStatus.values.firstWhere(
        (e) => e.name == data['status'],
        orElse: () => PodcastStatus.processing,
      ),
      durationSeconds: data['durationSeconds'] as int? ?? 0,
      segmentCount: data['segmentCount'] as int? ?? 0,
      audioUrl: data['audioUrl'] as String?,
      thumbnailUrl: data['thumbnailUrl'] as String?,
      segments: (data['segments'] as List<dynamic>?)
              ?.map((s) => PodcastSegment.fromJson(s as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      completedAt: data['completedAt'] != null
          ? (data['completedAt'] as Timestamp).toDate()
          : null,
      estimatedCost: (data['estimatedCost'] as num?)?.toDouble(),
      errorMessage: data['errorMessage'] as String?,
      // NEW FIELDS
      preferences: data['preferences'] != null
          ? PodcastGenerationPreferences.fromJson(
              data['preferences'] as Map<String, dynamic>)
          : null,
      chapters: (data['chapters'] as List<dynamic>?)
          ?.map((c) => PodcastChapter.fromJson(c as Map<String, dynamic>))
          .toList(),
      showNotes: data['showNotes'] != null
          ? ShowNotes.fromJson(data['showNotes'] as Map<String, dynamic>)
          : null,
      sources: (data['sources'] as List<dynamic>?)
          ?.map((s) => DocumentSource.fromJson(s as Map<String, dynamic>))
          .toList(),
      hasBackgroundMusic: data['hasBackgroundMusic'] as bool? ?? false,
      musicMood: data['musicMood'] != null
          ? MusicMood.values.firstWhere((e) => e.name == data['musicMood'],
              orElse: () => MusicMood.none)
          : null,
      transcriptUrl: data['transcriptUrl'] as String?,
      voiceStyle: data['voiceStyle'] as String?,
      tone: data['tone'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'title': title,
      'documentName': documentName,
      'quality': quality.name,
      'length': length.name,
      'status': status.name,
      'durationSeconds': durationSeconds,
      'segmentCount': segmentCount,
      'audioUrl': audioUrl,
      'thumbnailUrl': thumbnailUrl,
      'segments': segments.map((s) => s.toJson()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'completedAt':
          completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'estimatedCost': estimatedCost,
      'errorMessage': errorMessage,
      // NEW FIELDS
      'preferences': preferences?.toJson(),
      'chapters': chapters?.map((c) => c.toJson()).toList(),
      'showNotes': showNotes?.toJson(),
      'sources': sources?.map((s) => s.toJson()).toList(),
      'hasBackgroundMusic': hasBackgroundMusic,
      'musicMood': musicMood?.name,
      'transcriptUrl': transcriptUrl,
      'voiceStyle': voiceStyle,
      'tone': tone,
    };
  }

  Podcast copyWith({
    String? id,
    String? userId,
    String? title,
    String? documentName,
    PodcastQuality? quality,
    PodcastLength? length,
    PodcastStatus? status,
    int? durationSeconds,
    int? segmentCount,
    String? audioUrl,
    String? thumbnailUrl,
    List<PodcastSegment>? segments,
    DateTime? createdAt,
    DateTime? completedAt,
    double? estimatedCost,
    String? errorMessage,
    // NEW FIELDS
    PodcastGenerationPreferences? preferences,
    List<PodcastChapter>? chapters,
    ShowNotes? showNotes,
    List<DocumentSource>? sources,
    bool? hasBackgroundMusic,
    MusicMood? musicMood,
    String? transcriptUrl,
    String? voiceStyle,
    String? tone,
  }) {
    return Podcast(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      documentName: documentName ?? this.documentName,
      quality: quality ?? this.quality,
      length: length ?? this.length,
      status: status ?? this.status,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      segmentCount: segmentCount ?? this.segmentCount,
      audioUrl: audioUrl ?? this.audioUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      segments: segments ?? this.segments,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      estimatedCost: estimatedCost ?? this.estimatedCost,
      errorMessage: errorMessage ?? this.errorMessage,
      // NEW FIELDS
      preferences: preferences ?? this.preferences,
      chapters: chapters ?? this.chapters,
      showNotes: showNotes ?? this.showNotes,
      sources: sources ?? this.sources,
      hasBackgroundMusic: hasBackgroundMusic ?? this.hasBackgroundMusic,
      musicMood: musicMood ?? this.musicMood,
      transcriptUrl: transcriptUrl ?? this.transcriptUrl,
      voiceStyle: voiceStyle ?? this.voiceStyle,
      tone: tone ?? this.tone,
    );
  }

  bool get isCompleted => status == PodcastStatus.completed;
  bool get isFailed => status == PodcastStatus.failed;
  bool get isProcessing =>
      status != PodcastStatus.completed && status != PodcastStatus.failed;

  String get formattedDuration {
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
