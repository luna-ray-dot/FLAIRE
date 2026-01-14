import 'package:cloud_firestore/cloud_firestore.dart';

/// Podcast generation mode - determines which API/provider to use
enum PodcastGenerationMode {
  /// ElevenLabs + Gemini - Maximum customization, premium quality
  /// - Full voice selection (16+ voices)
  /// - Custom emotions and pacing
  /// - Variable length (2-30+ minutes)
  /// - Higher cost (~$2.64/10min)
  elevenlabs,

  /// Google Podcast API (NotebookLM) - Fast, simple, cost-effective
  /// - Automatic voice synthesis
  /// - Only 2 lengths: SHORT (~4-5 min) or STANDARD (~10 min)
  /// - Focus prompt guidance only
  /// - Lower cost (enterprise pricing)
  googlePodcast,

  /// Google Cloud TTS + Gemini - Budget-friendly alternative
  /// - Studio/WaveNet voices
  /// - Custom SSML control
  /// - Variable length
  /// - Low cost (~$0.24/10min)
  googleCloudTTS;

  String get displayName {
    switch (this) {
      case PodcastGenerationMode.elevenlabs:
        return 'Premium (ElevenLabs)';
      case PodcastGenerationMode.googlePodcast:
        return 'Quick Generate (NotebookLM)';
      case PodcastGenerationMode.googleCloudTTS:
        return 'Standard (Google TTS)';
    }
  }

  String get description {
    switch (this) {
      case PodcastGenerationMode.elevenlabs:
        return 'Ultra-realistic voices with full customization';
      case PodcastGenerationMode.googlePodcast:
        return 'Fast, NotebookLM-style podcasts from your documents';
      case PodcastGenerationMode.googleCloudTTS:
        return 'Good quality voices at lower cost';
    }
  }

  String get icon {
    switch (this) {
      case PodcastGenerationMode.elevenlabs:
        return '⭐';
      case PodcastGenerationMode.googlePodcast:
        return '⚡';
      case PodcastGenerationMode.googleCloudTTS:
        return '💰';
    }
  }

  /// Whether this mode supports custom voice selection
  bool get supportsVoiceSelection {
    switch (this) {
      case PodcastGenerationMode.elevenlabs:
      case PodcastGenerationMode.googleCloudTTS:
        return true;
      case PodcastGenerationMode.googlePodcast:
        return false;
    }
  }

  /// Whether this mode supports variable podcast length
  bool get supportsVariableLength {
    switch (this) {
      case PodcastGenerationMode.elevenlabs:
      case PodcastGenerationMode.googleCloudTTS:
        return true;
      case PodcastGenerationMode.googlePodcast:
        return false; // Only SHORT or STANDARD
    }
  }

  /// Whether this mode supports focus prompt
  bool get supportsFocusPrompt => true; // All modes support focus

  /// Whether this mode generates its own script (vs using Gemini)
  bool get generatesOwnScript {
    switch (this) {
      case PodcastGenerationMode.googlePodcast:
        return true; // Google Podcast API generates script internally
      case PodcastGenerationMode.elevenlabs:
      case PodcastGenerationMode.googleCloudTTS:
        return false; // We generate script with Gemini
    }
  }
}

/// Voice style for podcast generation
enum PodcastVoiceStyle {
  singleNarrator,
  dualConversation,
  panelDiscussion,
  interview;

  String get displayName {
    switch (this) {
      case PodcastVoiceStyle.singleNarrator:
        return 'Single Narrator';
      case PodcastVoiceStyle.dualConversation:
        return 'Two Hosts Conversation';
      case PodcastVoiceStyle.panelDiscussion:
        return 'Panel Discussion (3-4 hosts)';
      case PodcastVoiceStyle.interview:
        return 'Interview Format';
    }
  }

  String get description {
    switch (this) {
      case PodcastVoiceStyle.singleNarrator:
        return 'One voice narrating the content';
      case PodcastVoiceStyle.dualConversation:
        return 'NotebookLM-style conversational podcast';
      case PodcastVoiceStyle.panelDiscussion:
        return 'Multiple hosts discussing together';
      case PodcastVoiceStyle.interview:
        return 'Q&A interview format';
    }
  }
}

/// Speaker role in conversation
enum SpeakerRole {
  host1,
  host2,
  host3,
  host4,
  narrator,
  interviewer,
  expert;

  String get displayName {
    switch (this) {
      case SpeakerRole.host1:
        return 'Primary Host';
      case SpeakerRole.host2:
        return 'Co-Host';
      case SpeakerRole.host3:
        return 'Third Host';
      case SpeakerRole.host4:
        return 'Fourth Host';
      case SpeakerRole.narrator:
        return 'Narrator';
      case SpeakerRole.interviewer:
        return 'Interviewer';
      case SpeakerRole.expert:
        return 'Expert Guest';
    }
  }
}

/// Conversation type for dialogue segments
enum ConversationType {
  question,
  answer,
  agreement,
  disagreement,
  buildup,
  transition,
  analogy,
  summary,
  intro,
  outro;

  String get displayName {
    switch (this) {
      case ConversationType.question:
        return 'Question';
      case ConversationType.answer:
        return 'Answer';
      case ConversationType.agreement:
        return 'Agreement';
      case ConversationType.disagreement:
        return 'Disagreement';
      case ConversationType.buildup:
        return 'Building Up';
      case ConversationType.transition:
        return 'Transition';
      case ConversationType.analogy:
        return 'Analogy/Example';
      case ConversationType.summary:
        return 'Summary';
      case ConversationType.intro:
        return 'Introduction';
      case ConversationType.outro:
        return 'Conclusion';
    }
  }
}

/// Podcast tone/style
enum PodcastTone {
  casual,
  professional,
  educational,
  storytelling,
  debate,
  humorous,
  motivational;

  String get displayName {
    switch (this) {
      case PodcastTone.casual:
        return 'Casual';
      case PodcastTone.professional:
        return 'Professional';
      case PodcastTone.educational:
        return 'Educational';
      case PodcastTone.storytelling:
        return 'Storytelling';
      case PodcastTone.debate:
        return 'Debate';
      case PodcastTone.humorous:
        return 'Humorous';
      case PodcastTone.motivational:
        return 'Motivational';
    }
  }

  String get description {
    switch (this) {
      case PodcastTone.casual:
        return 'Friendly, conversational, relaxed';
      case PodcastTone.professional:
        return 'Formal, business-like, authoritative';
      case PodcastTone.educational:
        return 'Teaching-focused, informative';
      case PodcastTone.storytelling:
        return 'Narrative-driven, engaging';
      case PodcastTone.debate:
        return 'Argumentative, multiple viewpoints';
      case PodcastTone.humorous:
        return 'Light-hearted, entertaining, witty';
      case PodcastTone.motivational:
        return 'Inspiring, energizing, uplifting';
    }
  }
}

/// Pacing style
enum PodcastPacing {
  relaxed,
  moderate,
  energetic;

  String get displayName {
    switch (this) {
      case PodcastPacing.relaxed:
        return 'Relaxed';
      case PodcastPacing.moderate:
        return 'Moderate';
      case PodcastPacing.energetic:
        return 'Energetic';
    }
  }

  double get speakingRate {
    switch (this) {
      case PodcastPacing.relaxed:
        return 0.9;
      case PodcastPacing.moderate:
        return 1.0;
      case PodcastPacing.energetic:
        return 1.1;
    }
  }
}

/// Content depth
enum ContentDepth {
  overview,
  standard,
  comprehensive,
  technical;

  String get displayName {
    switch (this) {
      case ContentDepth.overview:
        return 'Overview';
      case ContentDepth.standard:
        return 'Standard';
      case ContentDepth.comprehensive:
        return 'Comprehensive';
      case ContentDepth.technical:
        return 'Technical';
    }
  }

  String get description {
    switch (this) {
      case ContentDepth.overview:
        return 'High-level concepts only';
      case ContentDepth.standard:
        return 'Balanced detail';
      case ContentDepth.comprehensive:
        return 'Deep dive with examples';
      case ContentDepth.technical:
        return 'Expert-level detail';
    }
  }
}

/// Background music mood
enum MusicMood {
  none,
  calm,
  energetic,
  professional,
  mysterious,
  upbeat,
  ambient;

  String get displayName {
    switch (this) {
      case MusicMood.none:
        return 'No Music';
      case MusicMood.calm:
        return 'Calm & Peaceful';
      case MusicMood.energetic:
        return 'Energetic & Upbeat';
      case MusicMood.professional:
        return 'Professional & Business';
      case MusicMood.mysterious:
        return 'Mysterious & Intriguing';
      case MusicMood.upbeat:
        return 'Upbeat & Fun';
      case MusicMood.ambient:
        return 'Ambient Background';
    }
  }
}

/// Voice profile for TTS
class VoiceProfile {
  final String id;
  final String name;
  final String provider;
  final VoiceGender gender;
  final VoiceAge age;
  final VoiceAccent accent;
  final List<VoiceCharacteristic> characteristics;
  final String? sampleUrl;

  const VoiceProfile({
    required this.id,
    required this.name,
    required this.provider,
    required this.gender,
    required this.age,
    required this.accent,
    required this.characteristics,
    this.sampleUrl,
  });

  factory VoiceProfile.fromJson(Map<String, dynamic> json) {
    return VoiceProfile(
      id: json['id'] as String,
      name: json['name'] as String,
      provider: json['provider'] as String,
      gender: VoiceGender.values.firstWhere(
        (e) => e.name == json['gender'],
        orElse: () => VoiceGender.neutral,
      ),
      age: VoiceAge.values.firstWhere(
        (e) => e.name == json['age'],
        orElse: () => VoiceAge.middleAged,
      ),
      accent: VoiceAccent.values.firstWhere(
        (e) => e.name == json['accent'],
        orElse: () => VoiceAccent.american,
      ),
      characteristics: (json['characteristics'] as List<dynamic>?)
              ?.map((c) => VoiceCharacteristic.values.firstWhere(
                    (e) => e.name == c,
                    orElse: () => VoiceCharacteristic.clear,
                  ))
              .toList() ??
          [],
      sampleUrl: json['sampleUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'provider': provider,
      'gender': gender.name,
      'age': age.name,
      'accent': accent.name,
      'characteristics': characteristics.map((c) => c.name).toList(),
      'sampleUrl': sampleUrl,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VoiceProfile && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

enum VoiceGender { male, female, neutral }

enum VoiceAge { young, middleAged, mature }

enum VoiceAccent { american, british, australian, neutral }

enum VoiceCharacteristic {
  professional,
  friendly,
  energetic,
  calm,
  authoritative,
  warm,
  clear,
  deep
}

/// Podcast chapter for navigation
class PodcastChapter {
  final String title;
  final String summary;
  final int startTime;
  final int endTime;
  final List<String> keywords;
  final String? thumbnailUrl;

  const PodcastChapter({
    required this.title,
    required this.summary,
    required this.startTime,
    required this.endTime,
    required this.keywords,
    this.thumbnailUrl,
  });

  factory PodcastChapter.fromJson(Map<String, dynamic> json) {
    return PodcastChapter(
      title: json['title'] as String,
      summary: json['summary'] as String,
      startTime: json['startTime'] as int,
      endTime: json['endTime'] as int,
      keywords: List<String>.from(json['keywords'] ?? []),
      thumbnailUrl: json['thumbnailUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'summary': summary,
      'startTime': startTime,
      'endTime': endTime,
      'keywords': keywords,
      'thumbnailUrl': thumbnailUrl,
    };
  }

  int get durationSeconds => endTime - startTime;

  String get formattedDuration {
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

/// Document source for multi-document podcasts
class DocumentSource {
  final String id;
  final String name;
  final String url;
  final String type;
  final DateTime uploadedAt;
  final int? pageCount;
  final List<String> extractedTopics;

  const DocumentSource({
    required this.id,
    required this.name,
    required this.url,
    required this.type,
    required this.uploadedAt,
    this.pageCount,
    required this.extractedTopics,
  });

  factory DocumentSource.fromJson(Map<String, dynamic> json) {
    return DocumentSource(
      id: json['id'] as String,
      name: json['name'] as String,
      url: json['url'] as String,
      type: json['type'] as String,
      uploadedAt: (json['uploadedAt'] as Timestamp).toDate(),
      pageCount: json['pageCount'] as int?,
      extractedTopics: List<String>.from(json['extractedTopics'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'type': type,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'pageCount': pageCount,
      'extractedTopics': extractedTopics,
    };
  }
}

/// Show notes for podcast
class ShowNotes {
  final String summary;
  final List<String> keyTakeaways;
  final List<TopicTimestamp> topics;
  final List<String> resources;
  final List<Quote> quotes;
  final List<String> nextSteps;

  const ShowNotes({
    required this.summary,
    required this.keyTakeaways,
    required this.topics,
    required this.resources,
    required this.quotes,
    required this.nextSteps,
  });

  factory ShowNotes.fromJson(Map<String, dynamic> json) {
    return ShowNotes(
      summary: json['summary'] as String? ?? '',
      keyTakeaways: List<String>.from(json['keyTakeaways'] ?? []),
      topics: (json['topics'] as List<dynamic>?)
              ?.map((t) => TopicTimestamp.fromJson(t as Map<String, dynamic>))
              .toList() ??
          [],
      resources: List<String>.from(json['resources'] ?? []),
      quotes: (json['quotes'] as List<dynamic>?)
              ?.map((q) => Quote.fromJson(q as Map<String, dynamic>))
              .toList() ??
          [],
      nextSteps: List<String>.from(json['nextSteps'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'summary': summary,
      'keyTakeaways': keyTakeaways,
      'topics': topics.map((t) => t.toJson()).toList(),
      'resources': resources,
      'quotes': quotes.map((q) => q.toJson()).toList(),
      'nextSteps': nextSteps,
    };
  }
}

class TopicTimestamp {
  final String topic;
  final int timestamp;
  final String description;

  const TopicTimestamp({
    required this.topic,
    required this.timestamp,
    required this.description,
  });

  factory TopicTimestamp.fromJson(Map<String, dynamic> json) {
    return TopicTimestamp(
      topic: json['topic'] as String,
      timestamp: json['timestamp'] as int,
      description: json['description'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'topic': topic,
      'timestamp': timestamp,
      'description': description,
    };
  }
}

class Quote {
  final String text;
  final String speaker;
  final int timestamp;

  const Quote({
    required this.text,
    required this.speaker,
    required this.timestamp,
  });

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      text: json['text'] as String,
      speaker: json['speaker'] as String,
      timestamp: json['timestamp'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'speaker': speaker,
      'timestamp': timestamp,
    };
  }
}

/// Enhanced podcast segment with all metadata
class EnhancedPodcastSegment {
  final String speaker;
  final SpeakerRole role;
  final String text;
  final ConversationType type;
  final String? emotion;
  final int index;
  final String? audioUrl;
  final int startTime;
  final int endTime;

  const EnhancedPodcastSegment({
    required this.speaker,
    required this.role,
    required this.text,
    required this.type,
    this.emotion,
    required this.index,
    this.audioUrl,
    required this.startTime,
    required this.endTime,
  });

  factory EnhancedPodcastSegment.fromJson(Map<String, dynamic> json) {
    return EnhancedPodcastSegment(
      speaker: json['speaker'] as String,
      role: SpeakerRole.values.firstWhere(
        (e) => e.name == json['role'],
        orElse: () => SpeakerRole.host1,
      ),
      text: json['text'] as String,
      type: ConversationType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => ConversationType.answer,
      ),
      emotion: json['emotion'] as String?,
      index: json['index'] as int? ?? 0,
      audioUrl: json['audioUrl'] as String?,
      startTime: json['startTime'] as int? ?? 0,
      endTime: json['endTime'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'speaker': speaker,
      'role': role.name,
      'text': text,
      'type': type.name,
      'emotion': emotion,
      'index': index,
      'audioUrl': audioUrl,
      'startTime': startTime,
      'endTime': endTime,
    };
  }

  int get durationSeconds => endTime - startTime;
}

/// Generation preferences for podcast creation
class PodcastGenerationPreferences {
  /// The generation mode (ElevenLabs, Google Podcast API, or Google Cloud TTS)
  final PodcastGenerationMode generationMode;
  final PodcastVoiceStyle voiceStyle;
  final PodcastTone tone;
  final PodcastPacing pacing;
  final ContentDepth depth;
  final MusicMood musicMood;
  final VoiceProfile? host1Voice;
  final VoiceProfile? host2Voice;
  final bool includeTranscript;
  final bool includeShowNotes;
  final bool includeChapters;
  final List<String> focusTopics;
  final List<String> excludeTopics;

  /// Focus prompt for Google Podcast API (guides content direction)
  final String? focusPrompt;

  /// Google Podcast API length option (only used when generationMode is googlePodcast)
  final GooglePodcastLengthOption googlePodcastLength;

  const PodcastGenerationPreferences({
    this.generationMode = PodcastGenerationMode.elevenlabs,
    this.voiceStyle = PodcastVoiceStyle.dualConversation,
    this.tone = PodcastTone.casual,
    this.pacing = PodcastPacing.moderate,
    this.depth = ContentDepth.standard,
    this.musicMood = MusicMood.none,
    this.host1Voice,
    this.host2Voice,
    this.includeTranscript = true,
    this.includeShowNotes = true,
    this.includeChapters = true,
    this.focusTopics = const [],
    this.excludeTopics = const [],
    this.focusPrompt,
    this.googlePodcastLength = GooglePodcastLengthOption.standard,
  });

  factory PodcastGenerationPreferences.fromJson(Map<String, dynamic> json) {
    return PodcastGenerationPreferences(
      generationMode: PodcastGenerationMode.values.firstWhere(
        (e) => e.name == json['generationMode'],
        orElse: () => PodcastGenerationMode.elevenlabs,
      ),
      voiceStyle: PodcastVoiceStyle.values.firstWhere(
        (e) => e.name == json['voiceStyle'],
        orElse: () => PodcastVoiceStyle.dualConversation,
      ),
      tone: PodcastTone.values.firstWhere(
        (e) => e.name == json['tone'],
        orElse: () => PodcastTone.casual,
      ),
      pacing: PodcastPacing.values.firstWhere(
        (e) => e.name == json['pacing'],
        orElse: () => PodcastPacing.moderate,
      ),
      depth: ContentDepth.values.firstWhere(
        (e) => e.name == json['depth'],
        orElse: () => ContentDepth.standard,
      ),
      musicMood: MusicMood.values.firstWhere(
        (e) => e.name == json['musicMood'],
        orElse: () => MusicMood.none,
      ),
      host1Voice: json['host1Voice'] != null
          ? VoiceProfile.fromJson(json['host1Voice'] as Map<String, dynamic>)
          : null,
      host2Voice: json['host2Voice'] != null
          ? VoiceProfile.fromJson(json['host2Voice'] as Map<String, dynamic>)
          : null,
      includeTranscript: json['includeTranscript'] as bool? ?? true,
      includeShowNotes: json['includeShowNotes'] as bool? ?? true,
      includeChapters: json['includeChapters'] as bool? ?? true,
      focusTopics: List<String>.from(json['focusTopics'] ?? []),
      excludeTopics: List<String>.from(json['excludeTopics'] ?? []),
      focusPrompt: json['focusPrompt'] as String?,
      googlePodcastLength: GooglePodcastLengthOption.values.firstWhere(
        (e) => e.name == json['googlePodcastLength'],
        orElse: () => GooglePodcastLengthOption.standard,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'generationMode': generationMode.name,
      'voiceStyle': voiceStyle.name,
      'tone': tone.name,
      'pacing': pacing.name,
      'depth': depth.name,
      'musicMood': musicMood.name,
      'host1Voice': host1Voice?.toJson(),
      'host2Voice': host2Voice?.toJson(),
      'includeTranscript': includeTranscript,
      'includeShowNotes': includeShowNotes,
      'includeChapters': includeChapters,
      'focusTopics': focusTopics,
      'excludeTopics': excludeTopics,
      'focusPrompt': focusPrompt,
      'googlePodcastLength': googlePodcastLength.name,
    };
  }

  PodcastGenerationPreferences copyWith({
    PodcastGenerationMode? generationMode,
    PodcastVoiceStyle? voiceStyle,
    PodcastTone? tone,
    PodcastPacing? pacing,
    ContentDepth? depth,
    MusicMood? musicMood,
    VoiceProfile? host1Voice,
    VoiceProfile? host2Voice,
    bool? includeTranscript,
    bool? includeShowNotes,
    bool? includeChapters,
    List<String>? focusTopics,
    List<String>? excludeTopics,
    String? focusPrompt,
    GooglePodcastLengthOption? googlePodcastLength,
  }) {
    return PodcastGenerationPreferences(
      generationMode: generationMode ?? this.generationMode,
      voiceStyle: voiceStyle ?? this.voiceStyle,
      tone: tone ?? this.tone,
      pacing: pacing ?? this.pacing,
      depth: depth ?? this.depth,
      musicMood: musicMood ?? this.musicMood,
      host1Voice: host1Voice ?? this.host1Voice,
      host2Voice: host2Voice ?? this.host2Voice,
      includeTranscript: includeTranscript ?? this.includeTranscript,
      includeShowNotes: includeShowNotes ?? this.includeShowNotes,
      includeChapters: includeChapters ?? this.includeChapters,
      focusTopics: focusTopics ?? this.focusTopics,
      excludeTopics: excludeTopics ?? this.excludeTopics,
      focusPrompt: focusPrompt ?? this.focusPrompt,
      googlePodcastLength: googlePodcastLength ?? this.googlePodcastLength,
    );
  }
}

/// Google Podcast API length options
enum GooglePodcastLengthOption {
  /// Short podcast: approximately 4-5 minutes
  short,

  /// Standard podcast: approximately 10 minutes
  standard;

  String get displayName {
    switch (this) {
      case GooglePodcastLengthOption.short:
        return 'Short (~4-5 min)';
      case GooglePodcastLengthOption.standard:
        return 'Standard (~10 min)';
    }
  }

  String get description {
    switch (this) {
      case GooglePodcastLengthOption.short:
        return 'Quick overview, perfect for short content';
      case GooglePodcastLengthOption.standard:
        return 'Full discussion, ideal for comprehensive topics';
    }
  }
}
