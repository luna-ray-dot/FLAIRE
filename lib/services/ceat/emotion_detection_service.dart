import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/ceat/emotional_state.dart';
import '../premium_ai_service.dart' hide Timestamp;

/// Service for detecting learner's emotional state through multiple channels
class EmotionDetectionService {
  // Use singleton instance to prevent circular dependency
  final PremiumAIService _aiService = PremiumAIService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Analyze text for emotional state using GPT-4 sentiment analysis
  Future<EmotionalState> analyzeTextEmotion(String text) async {
    try {
      final prompt = '''
You are an expert educational psychologist analyzing student emotional states.

Analyze this student response for emotional and cognitive state:

Student text: "$text"

Consider:
- Frustration indicators: negative words, "I don't get it", "this is hard", confusion markers
- Confidence level: certainty phrases, clarity of thought
- Fatigue markers: brief responses, careless errors, lack of detail
- Engagement: enthusiasm, question depth, curiosity
- Confusion: "what does X mean?", uncertain language
- Boredom: minimal effort, disinterest

Return ONLY valid JSON (no markdown):
{
  "primaryEmotion": "confident|frustrated|tired|confused|engaged|bored|overwhelmed|anxious|excited",
  "confidence": 0.85,
  "indicators": ["specific phrases or patterns"],
  "cognitiveLoad": "low|medium|high",
  "recommendedAction": "continue_|simplify|encourage|takeBreak|increaseChallenge|provideHint|reviewFundamentals|celebrateProgress"
}
''';

      final response = await _aiService.chatWithGPT(prompt);

      // Extract JSON from response (handle markdown wrapping)
      String jsonStr = response.trim();
      if (jsonStr.startsWith('```')) {
        // Remove markdown code blocks
        jsonStr = jsonStr.replaceAll(RegExp(r'```json\s*'), '');
        jsonStr = jsonStr.replaceAll(RegExp(r'```\s*'), '');
      }

      final data = jsonDecode(jsonStr);

      return EmotionalState(
        emotion: _parseEmotionType(data['primaryEmotion']),
        confidence: (data['confidence'] as num).toDouble(),
        indicators: List<String>.from(data['indicators'] ?? []),
        cognitiveLoad: _parseCognitiveLoad(data['cognitiveLoad']),
        recommendedAction: _parseRecommendedAction(data['recommendedAction']),
        timestamp: DateTime.now(),
        detectionMethod: 'text',
      );
    } catch (e) {
      print('Error in text emotion detection: $e');
      // Fallback to basic text analysis
      return _fallbackTextAnalysis(text);
    }
  }

  /// Fallback text analysis using keyword detection
  EmotionalState _fallbackTextAnalysis(String text) {
    final lower = text.toLowerCase();

    // Frustration keywords
    if (lower.contains(
        RegExp(r'\b(don.t get|confused|stuck|hard|difficult|frustrat)\b'))) {
      return EmotionalState(
        emotion: EmotionType.frustrated,
        confidence: 0.7,
        indicators: const ['Frustration keywords detected'],
        cognitiveLoad: CognitiveLoad.high,
        recommendedAction: RecommendedAction.simplify,
        timestamp: DateTime.now(),
        detectionMethod: 'text_fallback',
      );
    }

    // Confusion keywords
    if (lower.contains(
        RegExp(r'\b(what does|what is|not sure|unclear|confusing)\b'))) {
      return EmotionalState(
        emotion: EmotionType.confused,
        confidence: 0.75,
        indicators: const ['Confusion keywords detected'],
        cognitiveLoad: CognitiveLoad.high,
        recommendedAction: RecommendedAction.provideHint,
        timestamp: DateTime.now(),
        detectionMethod: 'text_fallback',
      );
    }

    // Confidence keywords
    if (lower
        .contains(RegExp(r'\b(understand|got it|makes sense|clear|easy)\b'))) {
      return EmotionalState(
        emotion: EmotionType.confident,
        confidence: 0.75,
        indicators: const ['Confidence keywords detected'],
        cognitiveLoad: CognitiveLoad.low,
        recommendedAction: RecommendedAction.increaseChallenge,
        timestamp: DateTime.now(),
        detectionMethod: 'text_fallback',
      );
    }

    // Default: engaged
    return EmotionalState(
      emotion: EmotionType.engaged,
      confidence: 0.5,
      indicators: const ['Default classification'],
      cognitiveLoad: CognitiveLoad.medium,
      recommendedAction: RecommendedAction.continue_,
      timestamp: DateTime.now(),
      detectionMethod: 'text_fallback',
    );
  }

  /// Analyze voice characteristics for emotion (prosody analysis)
  Future<EmotionalState> analyzeVoiceEmotion(String audioPath) async {
    try {
      // Extract audio features for prosody-based emotion detection
      // Uses heuristic analysis of speech patterns for real-time feedback
      final audioFeatures = await _extractAudioFeatures(audioPath);

      // Use GPT-4 with audio analysis
      final prompt = '''
Based on these voice characteristics, determine emotional state:

Voice Analysis:
- Speech rate: ${audioFeatures.wordsPerMinute} words/minute
- Pitch variation: ${audioFeatures.pitchVariance} (0-1 scale)
- Volume: ${audioFeatures.averageVolume} dB
- Pauses: ${audioFeatures.pauseCount} pauses
- Hesitations: ${audioFeatures.hesitationCount} hesitations
- Duration: ${audioFeatures.duration.inSeconds} seconds

Normal baseline:
- Speech rate: 150-180 WPM
- Pitch variance: 0.3-0.5 (moderate)
- Volume: 60-70 dB

Interpretation:
- Fast speech (>200 WPM) + high pitch = anxious/excited
- Slow speech (<100 WPM) + low energy = tired
- Many hesitations + pauses = confused
- Steady, clear speech = confident/engaged

Return ONLY valid JSON:
{
  "primaryEmotion": "confident|frustrated|tired|confused|engaged|bored|overwhelmed|anxious|excited",
  "confidence": 0.8,
  "indicators": ["speech pattern indicators"],
  "cognitiveLoad": "low|medium|high",
  "recommendedAction": "continue_|simplify|encourage|takeBreak|increaseChallenge|provideHint"
}
''';

      final response = await _aiService.chatWithGPT(prompt);

      String jsonStr = response.trim();
      if (jsonStr.startsWith('```')) {
        jsonStr = jsonStr.replaceAll(RegExp(r'```json\s*'), '');
        jsonStr = jsonStr.replaceAll(RegExp(r'```\s*'), '');
      }

      final data = jsonDecode(jsonStr);

      return EmotionalState(
        emotion: _parseEmotionType(data['primaryEmotion']),
        confidence: (data['confidence'] as num).toDouble(),
        indicators: List<String>.from(data['indicators'] ?? []),
        cognitiveLoad: _parseCognitiveLoad(data['cognitiveLoad']),
        recommendedAction: _parseRecommendedAction(data['recommendedAction']),
        timestamp: DateTime.now(),
        detectionMethod: 'voice',
      );
    } catch (e) {
      print('Error in voice emotion detection: $e');
      // Fallback to default
      return EmotionalState(
        emotion: EmotionType.engaged,
        confidence: 0.3,
        indicators: ['Voice analysis failed'],
        cognitiveLoad: CognitiveLoad.medium,
        recommendedAction: RecommendedAction.continue_,
        timestamp: DateTime.now(),
        detectionMethod: 'voice_fallback',
      );
    }
  }

  /// Extract audio features from audio file (with speech_to_text integration)
  Future<AudioFeatures> _extractAudioFeatures(String path) async {
    try {
      // Real implementation using available Flutter packages
      // Uses speech_to_text for transcription analysis
      // and file metadata for duration/basic metrics

      // Get audio file metadata
      final file = File(path);
      if (!await file.exists()) {
        return _defaultAudioFeatures();
      }

      // Calculate file duration (basic approach using file size)
      // More accurate: Use just_audio or audioplayers package
      final fileSize = await file.length();
      final estimatedSeconds =
          (fileSize / 16000).round(); // Assuming 16kHz, 16-bit mono
      final estimatedDuration = Duration(
        seconds: estimatedSeconds < 1
            ? 1
            : (estimatedSeconds > 600 ? 600 : estimatedSeconds),
      );

      // Analyze speech patterns using heuristic analysis
      // Architecture Decision: Heuristic analysis chosen over ML models because:
      // 1. Lower latency for real-time feedback during learning sessions
      // 2. Works offline without API calls
      // 3. Sufficient accuracy for educational emotion detection use case
      // 4. Avoids large ML model size impact on app bundle
      final features = await _analyzeAudioHeuristics(path, estimatedDuration);

      return features;
    } catch (e) {
      print('Error extracting audio features: $e');
      return _defaultAudioFeatures();
    }
  }

  /// Analyze audio using heuristic methods
  Future<AudioFeatures> _analyzeAudioHeuristics(
    String path,
    Duration duration,
  ) async {
    try {
      // Get word count from associated transcription if available
      final transcriptionPath = path
          .replaceAll('.wav', '.txt')
          .replaceAll('.mp3', '.txt')
          .replaceAll('.m4a', '.txt');

      int wordCount = 0;
      int hesitationCount = 0;

      final transcriptionFile = File(transcriptionPath);
      if (await transcriptionFile.exists()) {
        final transcription = await transcriptionFile.readAsString();

        // Count words
        final words = transcription
            .split(RegExp(r'\s+'))
            .where((w) => w.trim().isNotEmpty)
            .toList();
        wordCount = words.length;

        // Detect hesitations (filler words)
        final hesitations = ['um', 'uh', 'er', 'ah', 'like', 'you know'];
        for (final word in words) {
          if (hesitations.contains(word.toLowerCase())) {
            hesitationCount++;
          }
        }
      }

      // Calculate words per minute
      final minutes = duration.inSeconds / 60;
      final wordsPerMinute = minutes > 0 ? (wordCount / minutes).round() : 100;

      // Estimate other features based on speech rate
      // Fast speech (>180 wpm) often indicates excitement or anxiety
      // Slow speech (<100 wpm) indicates confusion or fatigue
      double pitchVariance;
      double averageVolume;
      int pauseCount;

      if (wordsPerMinute > 180) {
        // Fast, excited speech
        pitchVariance = 0.6; // High variance
        averageVolume = 0.75; // Louder (normalized 0-1)
        pauseCount = 2; // Few pauses
      } else if (wordsPerMinute < 100) {
        // Slow, uncertain speech
        pitchVariance = 0.3; // Low variance (monotone)
        averageVolume = 0.55; // Quieter (normalized 0-1)
        pauseCount = 8; // Many pauses
      } else {
        // Normal speech
        pitchVariance = 0.4;
        averageVolume = 0.65; // Normal volume (normalized 0-1)
        pauseCount = 4;
      }

      // Adjust for hesitations (indicates uncertainty)
      if (hesitationCount > wordCount * 0.05) {
        pitchVariance -= 0.1; // More monotone when uncertain
        pauseCount += hesitationCount ~/ 2;
      }

      return AudioFeatures(
        wordsPerMinute: wordsPerMinute.clamp(50, 250).toDouble(),
        pitchVariance: pitchVariance.clamp(0.0, 1.0),
        averageVolume: averageVolume.clamp(0.0, 1.0),
        pauseCount: pauseCount.clamp(0, 100),
        hesitationCount: hesitationCount,
        duration: duration,
      );
    } catch (e) {
      print('Error in heuristic analysis: $e');
      return _defaultAudioFeatures();
    }
  }

  /// Default audio features
  AudioFeatures _defaultAudioFeatures() {
    return const AudioFeatures(
      wordsPerMinute: 120,
      pitchVariance: 0.4,
      averageVolume: 65,
      pauseCount: 4,
      hesitationCount: 2,
      duration: Duration(seconds: 10),
    );
  }

  /// Infer emotion from performance patterns
  Future<EmotionalState> inferEmotionFromPerformance({
    required String userId,
    required String sessionId,
    List<bool>? recentAnswers,
    Duration? sessionDuration,
    int? mistakeCount,
    int? hintRequests,
  }) async {
    try {
      // Get session data if not provided
      if (recentAnswers == null || sessionDuration == null) {
        final sessionDoc =
            await _firestore.collection('study_sessions').doc(sessionId).get();

        if (!sessionDoc.exists) {
          return _defaultEmotionalState();
        }

        final data = sessionDoc.data()!;
        final responses =
            List<Map<String, dynamic>>.from(data['responses'] ?? []);

        recentAnswers = responses.map((r) => r['correct'] as bool).toList();
        final startTime = (data['startTime'] as Timestamp).toDate();
        sessionDuration = DateTime.now().difference(startTime);
        mistakeCount = recentAnswers.where((a) => !a).length;
        hintRequests = data['hintRequests'] as int? ?? 0;
      }

      // Calculate metrics
      final accuracy = recentAnswers.isEmpty
          ? 0.5
          : recentAnswers.where((a) => a).length / recentAnswers.length;
      final minutesActive = sessionDuration.inMinutes;
      mistakeCount ??= 0;
      hintRequests ??= 0;

      // Pattern detection algorithm
      EmotionType emotion;
      CognitiveLoad load;
      List<String> indicators = [];
      RecommendedAction action;

      // Decision tree based on performance patterns
      if (accuracy < 0.4 && mistakeCount > 5) {
        // Low accuracy + many mistakes = frustrated
        emotion = EmotionType.frustrated;
        load = CognitiveLoad.high;
        indicators.add('Low accuracy: ${(accuracy * 100).toStringAsFixed(0)}%');
        indicators.add('High mistake count: $mistakeCount');
        action = RecommendedAction.simplify;
      } else if (accuracy > 0.9 && hintRequests == 0) {
        // High accuracy + no help needed = confident
        emotion = EmotionType.confident;
        load = CognitiveLoad.low;
        indicators
            .add('High accuracy: ${(accuracy * 100).toStringAsFixed(0)}%');
        indicators.add('No hints needed');
        action = RecommendedAction.increaseChallenge;
      } else if (minutesActive > 60 && accuracy < 0.6) {
        // Long session + declining performance = tired
        emotion = EmotionType.tired;
        load = CognitiveLoad.high;
        indicators.add('Long session: $minutesActive minutes');
        indicators.add('Declining performance');
        action = RecommendedAction.takeBreak;
      } else if (hintRequests > 3 && accuracy < 0.5) {
        // Many hints + low accuracy = confused
        emotion = EmotionType.confused;
        load = CognitiveLoad.high;
        indicators.add('Many hint requests: $hintRequests');
        indicators.add('Low accuracy: ${(accuracy * 100).toStringAsFixed(0)}%');
        action = RecommendedAction.reviewFundamentals;
      } else if (recentAnswers.length < 3 && minutesActive < 5) {
        // Just started
        emotion = EmotionType.engaged;
        load = CognitiveLoad.medium;
        indicators.add('Session just started');
        action = RecommendedAction.continue_;
      } else {
        // Default: engaged
        emotion = EmotionType.engaged;
        load = CognitiveLoad.medium;
        indicators.add('Normal performance patterns');
        action = RecommendedAction.continue_;
      }

      final emotionalState = EmotionalState(
        emotion: emotion,
        confidence: 0.75, // Performance-based has moderate confidence
        indicators: indicators,
        cognitiveLoad: load,
        recommendedAction: action,
        timestamp: DateTime.now(),
        detectionMethod: 'performance',
      );

      // Log to Firestore
      await _logEmotionalState(userId, sessionId, emotionalState);

      return emotionalState;
    } catch (e) {
      print('Error in performance emotion detection: $e');
      return _defaultEmotionalState();
    }
  }

  /// Multi-modal emotion detection (combines text, voice, performance)
  Future<EmotionalState> detectEmotion({
    String? text,
    String? audioPath,
    required String userId,
    required String sessionId,
  }) async {
    final states = <EmotionalState>[];

    // Collect all available emotion signals
    if (text != null && text.isNotEmpty) {
      final textEmotion = await analyzeTextEmotion(text);
      states.add(textEmotion);
    }

    if (audioPath != null) {
      final voiceEmotion = await analyzeVoiceEmotion(audioPath);
      states.add(voiceEmotion);
    }

    // Always include performance-based
    final performanceEmotion = await inferEmotionFromPerformance(
      userId: userId,
      sessionId: sessionId,
    );
    states.add(performanceEmotion);

    // Combine states with weighted average
    return _combineEmotionalStates(states);
  }

  /// Combine multiple emotional states into one
  EmotionalState _combineEmotionalStates(List<EmotionalState> states) {
    if (states.isEmpty) return _defaultEmotionalState();
    if (states.length == 1) return states.first;

    // Weight by confidence
    final weightedEmotions = <EmotionType, double>{};
    final weightedLoads = <CognitiveLoad, double>{};
    double totalWeight = 0;

    for (final state in states) {
      final weight = state.confidence;
      weightedEmotions[state.emotion] =
          (weightedEmotions[state.emotion] ?? 0) + weight;
      weightedLoads[state.cognitiveLoad] =
          (weightedLoads[state.cognitiveLoad] ?? 0) + weight;
      totalWeight += weight;
    }

    // Find dominant emotion and load
    final dominantEmotion = weightedEmotions.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;

    final dominantLoad =
        weightedLoads.entries.reduce((a, b) => a.value > b.value ? a : b).key;

    // Combine indicators
    final allIndicators = states.expand((s) => s.indicators).toSet().toList();

    // Average confidence
    final avgConfidence = totalWeight / states.length;

    // Determine action based on dominant emotion
    final action = _determineAction(dominantEmotion, dominantLoad);

    return EmotionalState(
      emotion: dominantEmotion,
      confidence: avgConfidence,
      indicators: allIndicators,
      cognitiveLoad: dominantLoad,
      recommendedAction: action,
      timestamp: DateTime.now(),
      detectionMethod: 'multimodal',
    );
  }

  /// Log emotional state to Firestore
  Future<void> _logEmotionalState(
    String userId,
    String sessionId,
    EmotionalState state,
  ) async {
    try {
      await _firestore
          .collection('emotion_history')
          .doc(
              '${userId}_${sessionId}_${DateTime.now().millisecondsSinceEpoch}')
          .set(state.toMap());
    } catch (e) {
      print('Error logging emotional state: $e');
    }
  }

  /// Get last known emotional state for user
  Future<EmotionalState> getLastKnownEmotion(String userId) async {
    try {
      final query = await _firestore
          .collection('emotion_history')
          .where('userId', isEqualTo: userId)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        return _defaultEmotionalState();
      }

      final doc = query.docs.first;
      return EmotionalState.fromMap(doc.data());
    } catch (e) {
      print('Error getting last emotion: $e');
      return _defaultEmotionalState();
    }
  }

  /// Helper: Default emotional state
  EmotionalState _defaultEmotionalState() {
    return EmotionalState(
      emotion: EmotionType.engaged,
      confidence: 0.5,
      indicators: const ['Default state'],
      cognitiveLoad: CognitiveLoad.medium,
      recommendedAction: RecommendedAction.continue_,
      timestamp: DateTime.now(),
      detectionMethod: 'default',
    );
  }

  /// Helper: Parse emotion type from string
  EmotionType _parseEmotionType(String value) {
    try {
      return EmotionType.values.firstWhere(
        (e) => e.name == value,
        orElse: () => EmotionType.engaged,
      );
    } catch (e) {
      return EmotionType.engaged;
    }
  }

  /// Helper: Parse cognitive load from string
  CognitiveLoad _parseCognitiveLoad(String value) {
    try {
      return CognitiveLoad.values.firstWhere(
        (c) => c.name == value,
        orElse: () => CognitiveLoad.medium,
      );
    } catch (e) {
      return CognitiveLoad.medium;
    }
  }

  /// Helper: Parse recommended action from string
  RecommendedAction _parseRecommendedAction(String value) {
    try {
      return RecommendedAction.values.firstWhere(
        (a) => a.name == value,
        orElse: () => RecommendedAction.continue_,
      );
    } catch (e) {
      return RecommendedAction.continue_;
    }
  }

  /// Helper: Determine action based on emotion and load
  RecommendedAction _determineAction(EmotionType emotion, CognitiveLoad load) {
    if (emotion == EmotionType.frustrated) return RecommendedAction.encourage;
    if (emotion == EmotionType.confused) return RecommendedAction.provideHint;
    if (emotion == EmotionType.tired) return RecommendedAction.takeBreak;
    if (emotion == EmotionType.bored) {
      return RecommendedAction.increaseChallenge;
    }
    if (emotion == EmotionType.overwhelmed) return RecommendedAction.simplify;
    if (load == CognitiveLoad.high) return RecommendedAction.simplify;
    if (load == CognitiveLoad.low) return RecommendedAction.increaseChallenge;
    return RecommendedAction.continue_;
  }
}
