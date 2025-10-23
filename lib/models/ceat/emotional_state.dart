import 'package:cloud_firestore/cloud_firestore.dart';

/// Types of emotions detected in learners
enum EmotionType {
  confident,
  frustrated,
  tired,
  confused,
  engaged,
  bored,
  overwhelmed,
  anxious,
  excited,
}

/// Levels of cognitive load
enum CognitiveLoad {
  low, // Can handle more complexity
  medium, // Optimal learning zone (Flow state)
  high, // Needs simplification or break
}

/// Recommended actions based on emotional state
enum RecommendedAction {
  continue_, // Keep current pace
  simplify, // Reduce complexity
  encourage, // Provide motivation
  takeBreak, // Suggest rest
  increaseChallenge, // User is bored
  provideHint, // User is stuck
  reviewFundamentals, // Missing prerequisites
  celebrateProgress, // Acknowledge achievement
}

/// Represents the emotional and cognitive state of a learner
class EmotionalState {
  final EmotionType emotion;
  final double confidence; // 0.0-1.0 confidence in detection
  final List<String> indicators; // Specific phrases/patterns detected
  final CognitiveLoad cognitiveLoad;
  final RecommendedAction recommendedAction;
  final DateTime timestamp;
  final String? detectionMethod; // 'text', 'voice', 'performance'

  const EmotionalState({
    required this.emotion,
    required this.confidence,
    this.indicators = const [],
    required this.cognitiveLoad,
    required this.recommendedAction,
    required this.timestamp,
    this.detectionMethod,
  });

  /// Check if emotion is negative (requires intervention)
  bool get isNegative {
    return emotion == EmotionType.frustrated ||
        emotion == EmotionType.confused ||
        emotion == EmotionType.overwhelmed ||
        emotion == EmotionType.anxious ||
        emotion == EmotionType.bored;
  }

  /// Check if cognitive load is high (needs break or simplification)
  bool get needsIntervention {
    return cognitiveLoad == CognitiveLoad.high ||
        (isNegative && confidence > 0.7);
  }

  /// Firebase serialization
  Map<String, dynamic> toMap() {
    return {
      'emotion': emotion.name,
      'confidence': confidence,
      'indicators': indicators,
      'cognitiveLoad': cognitiveLoad.name,
      'recommendedAction': recommendedAction.name,
      'timestamp': Timestamp.fromDate(timestamp),
      'detectionMethod': detectionMethod,
    };
  }

  /// Deserialize from Firestore
  factory EmotionalState.fromMap(Map<String, dynamic> map) {
    return EmotionalState(
      emotion: EmotionType.values.firstWhere(
        (e) => e.name == map['emotion'],
        orElse: () => EmotionType.engaged,
      ),
      confidence: (map['confidence'] as num).toDouble(),
      indicators: List<String>.from(map['indicators'] ?? []),
      cognitiveLoad: CognitiveLoad.values.firstWhere(
        (c) => c.name == map['cognitiveLoad'],
        orElse: () => CognitiveLoad.medium,
      ),
      recommendedAction: RecommendedAction.values.firstWhere(
        (a) => a.name == map['recommendedAction'],
        orElse: () => RecommendedAction.continue_,
      ),
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      detectionMethod: map['detectionMethod'] as String?,
    );
  }

  /// Copy with changes
  EmotionalState copyWith({
    EmotionType? emotion,
    double? confidence,
    List<String>? indicators,
    CognitiveLoad? cognitiveLoad,
    RecommendedAction? recommendedAction,
    DateTime? timestamp,
    String? detectionMethod,
  }) {
    return EmotionalState(
      emotion: emotion ?? this.emotion,
      confidence: confidence ?? this.confidence,
      indicators: indicators ?? this.indicators,
      cognitiveLoad: cognitiveLoad ?? this.cognitiveLoad,
      recommendedAction: recommendedAction ?? this.recommendedAction,
      timestamp: timestamp ?? this.timestamp,
      detectionMethod: detectionMethod ?? this.detectionMethod,
    );
  }

  @override
  String toString() {
    return 'EmotionalState(emotion: ${emotion.name}, load: ${cognitiveLoad.name}, confidence: ${(confidence * 100).toStringAsFixed(0)}%)';
  }
}

/// Audio features extracted for voice emotion detection
class AudioFeatures {
  final double wordsPerMinute;
  final double pitchVariance;
  final double averageVolume;
  final int pauseCount;
  final int hesitationCount;
  final Duration duration;

  const AudioFeatures({
    required this.wordsPerMinute,
    required this.pitchVariance,
    required this.averageVolume,
    required this.pauseCount,
    required this.hesitationCount,
    required this.duration,
  });

  /// Detect if voice shows stress/fatigue
  bool get showsStress {
    return wordsPerMinute > 200 || // Speaking too fast (anxious)
        wordsPerMinute < 100 || // Speaking too slow (tired)
        pitchVariance > 0.8 || // High pitch variation (emotional)
        hesitationCount > 5; // Many hesitations (confused)
  }

  Map<String, dynamic> toMap() {
    return {
      'wordsPerMinute': wordsPerMinute,
      'pitchVariance': pitchVariance,
      'averageVolume': averageVolume,
      'pauseCount': pauseCount,
      'hesitationCount': hesitationCount,
      'duration': duration.inSeconds,
    };
  }
}
