import 'package:cloud_firestore/cloud_firestore.dart';

/// Complexity levels for adaptive pedagogy
enum ComplexityLevel {
  fundamental, // Complete beginner
  simple, // Basic understanding
  intermediate, // Standard level
  advanced, // Deep insights
}

/// Teaching tone styles
enum Tone {
  encouraging, // Warm, supportive
  patient, // Calm, understanding
  challenging, // Push to think deeper
  friendly, // Conversational
  collaborative, // Peer-like
  gentle, // Soft, caring
  enthusiastic, // Energetic, exciting
}

/// Teaching approaches
enum Approach {
  analogyBased, // Use metaphors
  storyBased, // Narrative explanation
  stepByStep, // Numbered steps
  problemBased, // Present problem to solve
  socratic, // Guiding questions
  balanced, // Mix of all
  visualBased, // Diagrams and visuals
  exampleHeavy, // Multiple concrete examples
}

/// Frequency of encouragement
enum EncouragementFrequency {
  low, // Minimal encouragement
  medium, // Balanced
  high, // Frequent positive reinforcement
}

/// Adaptive pedagogy style configuration
class PedagogyStyle {
  final ComplexityLevel complexity;
  final Tone tone;
  final Approach approach;
  final int exampleCount;
  final bool visualAids;
  final bool breakDownSteps;
  final EncouragementFrequency encouragementFrequency;
  final bool suggestBreak;
  final bool provideChallenge;
  final bool checkUnderstanding;
  final String? customInstruction; // Additional GPT instructions

  const PedagogyStyle({
    required this.complexity,
    required this.tone,
    required this.approach,
    required this.exampleCount,
    required this.visualAids,
    required this.breakDownSteps,
    required this.encouragementFrequency,
    this.suggestBreak = false,
    this.provideChallenge = false,
    this.checkUnderstanding = false,
    this.customInstruction,
  });

  /// Default balanced style
  factory PedagogyStyle.balanced() {
    return const PedagogyStyle(
      complexity: ComplexityLevel.intermediate,
      tone: Tone.friendly,
      approach: Approach.balanced,
      exampleCount: 2,
      visualAids: true,
      breakDownSteps: false,
      encouragementFrequency: EncouragementFrequency.medium,
    );
  }

  /// Style for frustrated learner
  factory PedagogyStyle.forFrustrated() {
    return const PedagogyStyle(
      complexity: ComplexityLevel.simple,
      tone: Tone.encouraging,
      approach: Approach.analogyBased,
      exampleCount: 3,
      visualAids: true,
      breakDownSteps: true,
      encouragementFrequency: EncouragementFrequency.high,
      checkUnderstanding: true,
    );
  }

  /// Style for confused learner
  factory PedagogyStyle.forConfused() {
    return const PedagogyStyle(
      complexity: ComplexityLevel.fundamental,
      tone: Tone.patient,
      approach: Approach.stepByStep,
      exampleCount: 4,
      visualAids: true,
      breakDownSteps: true,
      encouragementFrequency: EncouragementFrequency.high,
      checkUnderstanding: true,
    );
  }

  /// Style for tired learner
  factory PedagogyStyle.forTired() {
    return const PedagogyStyle(
      complexity: ComplexityLevel.simple,
      tone: Tone.gentle,
      approach: Approach.storyBased,
      exampleCount: 2,
      visualAids: true,
      breakDownSteps: true,
      encouragementFrequency: EncouragementFrequency.medium,
      suggestBreak: true,
    );
  }

  /// Style for bored learner
  factory PedagogyStyle.forBored() {
    return const PedagogyStyle(
      complexity: ComplexityLevel.advanced,
      tone: Tone.challenging,
      approach: Approach.problemBased,
      exampleCount: 1,
      visualAids: false,
      breakDownSteps: false,
      encouragementFrequency: EncouragementFrequency.low,
      provideChallenge: true,
    );
  }

  /// Style for confident learner
  factory PedagogyStyle.forConfident() {
    return const PedagogyStyle(
      complexity: ComplexityLevel.intermediate,
      tone: Tone.collaborative,
      approach: Approach.socratic,
      exampleCount: 2,
      visualAids: false,
      breakDownSteps: false,
      encouragementFrequency: EncouragementFrequency.low,
    );
  }

  /// Firebase serialization
  Map<String, dynamic> toMap() {
    return {
      'complexity': complexity.name,
      'tone': tone.name,
      'approach': approach.name,
      'exampleCount': exampleCount,
      'visualAids': visualAids,
      'breakDownSteps': breakDownSteps,
      'encouragementFrequency': encouragementFrequency.name,
      'suggestBreak': suggestBreak,
      'provideChallenge': provideChallenge,
      'checkUnderstanding': checkUnderstanding,
      'customInstruction': customInstruction,
    };
  }

  /// Deserialize from Firestore
  factory PedagogyStyle.fromMap(Map<String, dynamic> map) {
    return PedagogyStyle(
      complexity: ComplexityLevel.values.firstWhere(
        (c) => c.name == map['complexity'],
        orElse: () => ComplexityLevel.intermediate,
      ),
      tone: Tone.values.firstWhere(
        (t) => t.name == map['tone'],
        orElse: () => Tone.friendly,
      ),
      approach: Approach.values.firstWhere(
        (a) => a.name == map['approach'],
        orElse: () => Approach.balanced,
      ),
      exampleCount: map['exampleCount'] as int,
      visualAids: map['visualAids'] as bool,
      breakDownSteps: map['breakDownSteps'] as bool,
      encouragementFrequency: EncouragementFrequency.values.firstWhere(
        (e) => e.name == map['encouragementFrequency'],
        orElse: () => EncouragementFrequency.medium,
      ),
      suggestBreak: map['suggestBreak'] as bool? ?? false,
      provideChallenge: map['provideChallenge'] as bool? ?? false,
      checkUnderstanding: map['checkUnderstanding'] as bool? ?? false,
      customInstruction: map['customInstruction'] as String?,
    );
  }

  @override
  String toString() {
    return 'PedagogyStyle(${complexity.name}, ${tone.name}, ${approach.name})';
  }
}

/// Adaptive explanation generated for student
class AdaptiveExplanation {
  final String concept;
  final String content;
  final PedagogyStyle style;
  final DateTime timestamp;
  final String? emotionalTrigger; // What emotion triggered this style

  const AdaptiveExplanation({
    required this.concept,
    required this.content,
    required this.style,
    required this.timestamp,
    this.emotionalTrigger,
  });

  Map<String, dynamic> toMap() {
    return {
      'concept': concept,
      'content': content,
      'style': style.toMap(),
      'timestamp': Timestamp.fromDate(timestamp),
      'emotionalTrigger': emotionalTrigger,
    };
  }

  factory AdaptiveExplanation.fromMap(Map<String, dynamic> map) {
    return AdaptiveExplanation(
      concept: map['concept'] as String,
      content: map['content'] as String,
      style: PedagogyStyle.fromMap(map['style']),
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      emotionalTrigger: map['emotionalTrigger'] as String?,
    );
  }
}
